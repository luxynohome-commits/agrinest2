"""Local Chronos-2 and independent Chronos T5 forecasting; no synthetic fallback or physical control."""
import argparse
import hashlib
import json
import math
from datetime import datetime, timezone
from pathlib import Path
import subprocess
import sys
import venv

LEGACY_MODEL_ID = 'amazon/chronos-t5-small'
LEGACY_REVISION = '23077cc3c87b218edf0e965dfd2bc0dacb843358'
LEGACY_SHA = '9c8b6fde5300f72b01c173153bf9288fa0a200614275bf0585071ad71a6a3d43'

ROOT = Path(__file__).resolve().parent
ENV = ROOT / '.chronos-venv'
SHA = '4805e2a1509fb9239ac0965a585448fbdd1c7e52a184eecacfde417dbd153502'

def legacy_directory():
    return ROOT / 'vendor' / 'models' / 'chronos-t5-small'

def verify_legacy(folder):
    from fetch_chronos_weights import digest
    folder = Path(folder)
    if digest(folder / 'model.safetensors') != LEGACY_SHA:
        raise ValueError('Chronos T5 official model SHA256 mismatch')
    config = json.loads((folder / 'config.json').read_text(encoding='utf-8'))
    c = config.get('chronos_config', {})
    if (config.get('model_type') != 't5' or config.get('architectures') != ['T5ForConditionalGeneration']
            or config.get('d_model') != 512 or c.get('context_length') != 512
            or c.get('prediction_length') != 64 or c.get('n_tokens') != 4096
            or c.get('tokenizer_class') != 'MeanScaleUniformBins'):
        raise ValueError('Unexpected Chronos T5 model configuration')

def download_legacy():
    from huggingface_hub import snapshot_download
    import tempfile
    target = legacy_directory()
    if target.exists():
        verify_legacy(target)
        return target
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        stage = Path(tmp) / 'model'
        snapshot_download(repo_id=LEGACY_MODEL_ID, revision=LEGACY_REVISION,
                          allow_patterns=['config.json','model.safetensors','README.md','generation_config.json'],
                          local_dir=str(stage))
        verify_legacy(stage)
        stage.rename(target)
    return target

def interpreter():
    return ENV / ('Scripts/python.exe' if sys.platform == 'win32' else 'bin/python')

def install(archive, wheelhouse=None):
    archive = Path(archive).resolve()
    if hashlib.sha256(archive.read_bytes()).hexdigest() != SHA:
        raise ValueError('Chronos source archive mismatch')
    if wheelhouse is None:
        wheelhouse = ROOT / 'wheelhouse'
    if not Path(wheelhouse).is_dir():
        raise ValueError('Provide the local dependency directory with --wheelhouse')
    venv.EnvBuilder(with_pip=True).create(ENV)
    subprocess.run([str(interpreter()), '-m', 'pip', 'install', '--no-index', '--find-links', str(Path(wheelhouse).resolve()), str(archive)], check=True)
    subprocess.run([str(interpreter()), '-c', 'from chronos import Chronos2Pipeline, ChronosPipeline'], check=True)

def forecast(data):
    import pandas as pd
    from chronos import Chronos2Pipeline, ChronosPipeline
    from fetch_chronos_weights import ROOT as default_model, verify
    if not isinstance(data, dict) or set(data)-{'history','prediction_length','series','unit','model_directory','backend'}:
        raise ValueError('Unexpected forecast request fields')
    backend = data.get('backend', 'Chronos-2')
    if backend not in ('Chronos-2', 'Chronos-T5'):
        raise ValueError('Select Chronos-2 or Chronos-T5 explicitly')
    model = Path(data.get('model_directory', default_model if backend == 'Chronos-2' else legacy_directory())).resolve()
    if backend == 'Chronos-2':
        verify(model)
    else:
        verify_legacy(model)
    history = data['history']
    horizon = data['prediction_length']
    if type(horizon) is not int or not 1 <= horizon <= 64:
        raise ValueError('Prediction length must be 1..64')
    if not isinstance(history, list) or not 16 <= len(history) <= 8192:
        raise ValueError('Provide 16..8192 regularly spaced measured observations')
    series = data['series']
    unit = data['unit']
    allowed = {'temperature':'degC','relative_humidity':'percent','energy_per_interval':'kWh','power':'kW'}
    if allowed.get(series) != unit or series not in allowed:
        raise ValueError('Explicit supported series and units required')
    for row in history:
        if not isinstance(row,dict) or set(row)!={'timestamp','value'}:
            raise ValueError('Each measurement requires timestamp and value only')
        if not isinstance(row['timestamp'],str):
            raise ValueError('Explicit ISO timestamp with timezone required')
        dt = datetime.fromisoformat(row['timestamp'].replace('Z','+00:00'))
        if dt.utcoffset() is None:
            raise ValueError('Timestamp timezone missing')
        x = row['value']
        if type(x) not in (int,float) or not math.isfinite(x):
            raise ValueError('Nonfinite measurement')
        if series == 'relative_humidity' and not 0 <= x <= 100:
            raise ValueError('Invalid relative humidity')
        if series in ('energy_per_interval','power') and x < 0:
            raise ValueError('Negative consumption')
    stamps = pd.to_datetime([row['timestamp'] for row in history], utc=True)
    step = stamps[1] - stamps[0]
    if step.total_seconds() <= 0 or any(b-a != step for a,b in zip(stamps[:-1],stamps[1:])):
        raise ValueError('Measurements must be ordered with equal sampling intervals')
    frame = pd.DataFrame({'id':series,'timestamp':stamps.tz_convert(None),
                          'target':[r['value'] for r in history]})
    if backend == 'Chronos-2':
        pipeline = Chronos2Pipeline.from_pretrained(str(model), device_map='cpu', local_files_only=True)
        result = pipeline.predict_df(frame, prediction_length=horizon,
            quantile_levels=[0.1,0.5,0.9], id_column='id', timestamp_column='timestamp', target='target')
    else:
        import torch
        torch.manual_seed(0)
        pipeline = ChronosPipeline.from_pretrained(str(model), device_map='cpu',
                                                     local_files_only=True, use_safetensors=True)
        with torch.inference_mode():
            samples = pipeline.predict(torch.tensor(frame['target'].tolist(), dtype=torch.float32),
                                       prediction_length=horizon, num_samples=20)
        if tuple(samples.shape) != (1, 20, horizon) or not torch.isfinite(samples).all():
            raise ArithmeticError('Unexpected legacy Chronos sample output')
        quantiles = torch.quantile(samples[0].float(), torch.tensor([.1,.5,.9]), dim=0).cpu().tolist()
        result = pd.DataFrame({'timestamp':[stamps[-1].tz_convert(None) + i*step for i in range(1,horizon+1)],
                               '0.1':quantiles[0],'0.5':quantiles[1],'0.9':quantiles[2]})
    if len(result) != horizon:
        raise RuntimeError('Unexpected forecast length')
    rows = []
    for i, (_, r) in enumerate(result.iterrows(), 1):
        expected = stamps[-1].tz_convert(None) + i*step
        if pd.Timestamp(r['timestamp']) != expected:
            raise ArithmeticError('Forecast timestamp does not match expected interval')
        lo, median, hi = (float(r[k]) for k in ('0.1','0.5','0.9'))
        if not all(map(math.isfinite,(lo,median,hi))) or not lo <= median <= hi:
            raise ArithmeticError('Invalid forecast quantiles')
        rows.append({'timestamp_utc':r['timestamp'].isoformat()+'Z','p10':lo,'p50':median,'p90':hi})
    # Do not clamp or hide model outputs outside a physical measurement domain.
    outside = [r['timestamp_utc'] for r in rows if (
        series == 'relative_humidity' and (r['p10'] < 0 or r['p90'] > 100)
        or series in ('energy_per_interval','power') and r['p10'] < 0)]
    return {'backend':backend,'series':series,'unit':unit,
            'model_directory':str(model),'interval_seconds':step.total_seconds(),
            'predictions':rows,'physical_range_warning_timestamps':outside,
            'last_observation_utc':stamps[-1].isoformat(),
            'model_weights_sha256': 'ddcda3c7508bf2528087723e98a20707cc04b7f370ae275a9fd88078ddba4f42' if backend == 'Chronos-2' else LEGACY_SHA,
            'field_use_approved':False,'physical_energy_model':False}

def run_external(filename):
    if not interpreter().is_file():
        raise RuntimeError('Install verified Chronos source and local model weights first')
    p = subprocess.run([str(interpreter()),str(__file__),'--forecast',str(Path(filename).resolve())],
                       capture_output=True,text=True,encoding='utf-8',timeout=900)
    if p.returncode:
        raise RuntimeError(p.stderr[-4000:])
    return json.loads(p.stdout)

if __name__ == '__main__':
    p = argparse.ArgumentParser()
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument('--install')
    g.add_argument('--forecast')
    g.add_argument('--download-legacy', action='store_true')
    p.add_argument('--wheelhouse', type=Path)
    p.add_argument('--weights', type=Path)
    a = p.parse_args()
    if a.install:
        if a.weights:
            from fetch_chronos_weights import install_archive
            install_archive(a.weights)
        install(a.install, a.wheelhouse)
    elif a.download_legacy:
        print(download_legacy())
    else:
        print(json.dumps(forecast(json.loads(Path(a.forecast).read_text(encoding='utf-8-sig'))),allow_nan=False))
