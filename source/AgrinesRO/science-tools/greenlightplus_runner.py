"""Real GreenLightPlus research simulation; no trained agent or actuator output."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import subprocess
import sys
import tempfile
import venv

ROOT = Path(__file__).resolve().parent
ENV = ROOT / '.greenlightplus-venv'
ARCHIVE_SHA = 'cdec013eea1e1e3669ee87cef46ff3652ecb90b558321728310c656cec162297'
# Official PyPI 2.5 release wheel; the owner GitHub ZIP lacks greenhouse_geometry.
WHEEL_SHA = '4e2c3474cce7a6289f1b2dbe250b477e4ffd46ac9e14c3ed786ee41f459e091b'

def interpreter():
    return ENV / ('Scripts/python.exe' if sys.platform == 'win32' else 'bin/python')

def install(archive):
    archive = Path(archive).resolve()
    checksum = hashlib.sha256(archive.read_bytes()).hexdigest()
    if checksum == ARCHIVE_SHA:
        raise ValueError('Owner source ZIP is incomplete: core/greenhouse_geometry.py missing. Supply official GreenLightPlus-2.5-py3-none-any.whl.')
    if checksum != WHEEL_SHA or archive.name != 'GreenLightPlus-2.5-py3-none-any.whl':
        raise ValueError('Expected the verified official PyPI GreenLightPlus 2.5 release wheel')
    if sys.version_info[:2] != (3, 10):
        raise RuntimeError('Use Python 3.10 for GreenLightPlus: OpenStudio 3.6.1 Windows wheels stop at CPython 3.10')
    venv.EnvBuilder(with_pip=True).create(ENV)
    subprocess.run([str(interpreter()), '-m', 'pip', 'install', str(archive), 'matplotlib==3.10.9'], check=True)
    subprocess.run([str(interpreter()), '-m', 'pip', 'check'], check=True)
    subprocess.run([str(interpreter()), '-c', 'from GreenLightPlus import GreenLightModel, calculate_energy_consumption'], check=True)

def simulate(request):
    import numpy as np
    from importlib.metadata import version
    from GreenLightPlus import GreenLightModel, calculate_energy_consumption
    if version('GreenLightPlus') != '2.5':
        raise RuntimeError('Expected GreenLightPlus 2.5')
    export = request.get('export_forcing', False)
    if type(export) is not bool or set(request)-{'export_forcing'} != {'crop','epw_path','first_day','days','mature','parameters'}:
        raise ValueError('Explicit crop, EPW weather, first_day, days, mature and parameters required')
    if request['crop'] != 'tomato':
        raise ValueError('Upstream research tomato model; pepper not calibrated')
    epw = Path(request['epw_path']).resolve()
    if not epw.is_file() or epw.suffix.lower() != '.epw':
        raise ValueError('Existing EPW weather file required')
    day, days = request['first_day'], request['days']
    if type(day) is not int or type(days) is not int or not 1 <= day <= 365 or not 1 <= days <= 10 or day+days-1 > 365:
        raise ValueError('Use a 1..10 day scenario inside one year')
    if type(request['mature']) is not bool:
        raise ValueError('Explicit maturity flag required')
    if export and (days != 1 or day > 363):
        raise ValueError('Shared forcing currently supports one day and no year wrap')
    params = request['parameters']
    if not isinstance(params, dict) or not params or any(not isinstance(k,str) or type(v) not in (int,float) or not math.isfinite(v) for k,v in params.items()):
        raise ValueError('Explicit finite numeric greenhouse parameters required')
    required = {'psi','aFlr','aCov','hAir','hGh','aRoof','hVent','cDgh','lPipe','phiExtCo2','pBoil','co2SpDay','tSpNight','tSpDay','rhMax','ventHeatPband','ventRhPband','thScrRhPband','lampsOn','lampsOff','lampsOffSun','lampRadSumLimit'}
    if set(params) != required:
        raise ValueError('Complete documented upstream greenhouse parameter set required')
    if min(params[k] for k in ('aFlr','aCov','hAir','hGh','hVent','cDgh')) <= 0 or not 0 < params['rhMax'] <= 100 or min(params[k] for k in ('pBoil','aRoof','lPipe','phiExtCo2')) < 0:
        raise ValueError('Invalid greenhouse parameters')
    # The pinned wheel calls obsolete names in its EPW converter.
    from importlib import import_module
    converter = import_module('GreenLightPlus.service_functions.convert_epw2csv')
    converter.rh2vaporDens = converter.relative_humidity_to_vapor_density
    converter.co2ppm2dens = converter.co2_ppm_to_density
    converter.vaporDens2pres = converter.vapor_density_to_pressure
    from contextlib import redirect_stdout
    with tempfile.TemporaryDirectory(prefix='agrinesro-weather-') as work, redirect_stdout(sys.stderr):
        # The upstream shared cache keys on basename alone. Convert a private snapshot.
        weather = Path(work) / 'weather.epw'
        weather.write_bytes(epw.read_bytes())
        weather_sha = hashlib.sha256(weather.read_bytes()).hexdigest()
        csv_path = converter.convert_epw2csv(str(weather), time_step=5, out_folder=work)
        forcing = None
        if export:
            # Read the exact converted CSV and the installed upstream season cutter.
            # 1.5 days includes Gym's 12-hour prediction lookahead.
            from GreenLightPlus.service_functions.cut_energy_plus_data import cut_energy_plus_data_csv
            data = np.asarray(cut_energy_plus_data_csv(day, 1.5, csv_path), dtype=float)
            if data.ndim != 2 or data.shape[0] != 433 or data.shape[1] < 9:
                raise RuntimeError('Unexpected upstream shared weather shape')
            sample = data[:, :9]
            if not np.isfinite(sample).all() or not np.allclose(np.diff(sample[:,0])*86400,300,atol=.05,rtol=0):
                raise ArithmeticError('Invalid shared five-minute forcing')
            temp, density = sample[:,2], sample[:,3]
            vp = converter.vapor_density_to_pressure(temp,density)
            sat = converter.vapor_density_to_pressure(temp,converter.relative_humidity_to_vapor_density(temp,100))
            if np.any(sample[:,1]<-1e-8) or np.any(density<0) or np.any(sample[:,4:6]<0) or np.any(vp>sat*1.01):
                raise ArithmeticError('Unphysical upstream converted weather; no silent repair')
            # Gym disturbance order, plus exact upstream source and timestamp provenance.
            matrix = np.column_stack((sample[:,1],temp,vp,sample[:,4]*1e6,
                                      sample[:,5],sample[:,6],sample[:,7],sample[:,8]))
            forcing = {'epw_sha256':weather_sha,'converted_csv_sha256':hashlib.sha256(Path(csv_path).read_bytes()).hexdigest(),
                       'first_day':day,'step_seconds':300,'first_matlab_datenum':float(sample[0,0]),
                       'columns':['radiation_W_m2','air_C','vapor_Pa','co2_mg_m3','wind_m_s','sky_C','soil_C','daily_rad_MJ_m2'],
                       'rows':matrix.tolist(),'scope':'exact Plus converted research forcing; not measured site data'}
        model = GreenLightModel(first_day=day, isMature=request['mature'], csv_path=csv_path)
        state = model.run_model(gl_params={'p':params}, season_length=days, season_interval=days, step=0)
    if not isinstance(state, dict) or not state:
        raise ArithmeticError('No simulation state returned')
    result = {
        'harvest_fresh_kg_m2_assumed_dmc_006': float(1e-6*calculate_energy_consumption(state,'mcFruitHar')/.06),
        'lighting_mj_m2': float(1e-6*calculate_energy_consumption(state,'qLampIn','qIntLampIn')),
        'heating_mj_m2': float(1e-6*calculate_energy_consumption(state,'hBoilPipe','hBoilGroPipe')),
    }
    if any(not np.isfinite(v) or v < 0 for v in result.values()):
        raise ArithmeticError('Invalid numerical output')
    return {'backend':'GreenLightPlus 2.5','crop':'tomato','days':days,'weather_sha256':weather_sha,
            'results':result,'field_use_approved':False,'automatic_actuator_control':False,
            'energyplus_coupled':False,'trained_agent':False, **({'shared_forcing':forcing} if export else {})}

def run_external(filename):
    if not interpreter().is_file():
        raise RuntimeError('GreenLightPlus runtime not installed')
    result = subprocess.run([str(interpreter()),str(__file__),'--simulate',str(Path(filename).resolve())],
                            capture_output=True,text=True,encoding='utf-8',timeout=900,check=True)
    return json.loads(result.stdout)

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--install')
    group.add_argument('--simulate')
    args = parser.parse_args()
    if args.install:
        install(args.install)
    else:
        print(json.dumps(simulate(json.loads(Path(args.simulate).read_text(encoding='utf-8-sig'))),allow_nan=False))
