"""Independent GreenLight-Gym2 research runtime. No physical actuator control."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import venv

ROOT = Path(__file__).resolve().parent
ENV = ROOT / '.greenlight-venv'
ARCHIVE_SHA256 = '48dce82c113b72756eaaeb750d7ea53f30ea2e261de48c8f53ca2a0bed45a96a'

def interpreter():
    return ENV / ('Scripts/python.exe' if sys.platform == 'win32' else 'bin/python')

def install(archive):
    archive = Path(archive).resolve()
    if hashlib.sha256(archive.read_bytes()).hexdigest() != ARCHIVE_SHA256:
        raise ValueError('Archive does not match the inspected GreenLight-Gym2 source')
    if sys.version_info[:2] not in ((3, 11), (3, 12)):
        raise RuntimeError('Use Python 3.11 or 3.12 for this isolated environment')
    venv.EnvBuilder(with_pip=True).create(ENV)
    subprocess.run([str(interpreter()), '-m', 'pip', 'install', str(archive)], check=True)
    subprocess.run([str(interpreter()), str(__file__), '--smoke'], check=True)

def simulate(data):
    import gymnasium as gym
    import gl_gym
    import numpy as np
    from importlib.metadata import version
    if version('gl-gym') != '0.3.2':
        raise RuntimeError('Unexpected GreenLight-Gym2 version')
    if data.get('crop') != 'tomato':
        raise ValueError('Upstream tomato model only; pepper requires independent calibration')
    actions = data['actions']
    if not isinstance(actions, list) or not 1 <= len(actions) <= 2880:
        raise ValueError('Provide 1..2880 explicit 15-minute control vectors')
    kwargs = {}
    if 'weather_data_dir' in data:
        kwargs['weather_data_dir'] = str(Path(data['weather_data_dir']).resolve())
    if 'weather_scenario' in data:
        kwargs['weather_scenario_sampler_kwargs'] = data['weather_scenario']
    shared = data.get('shared_forcing')
    provenance = None
    if shared is not None:
        import re
        from gl_gym.environments.utils import computeisDay
        if not isinstance(shared,dict) or shared.get('columns') != ['radiation_W_m2','air_C','vapor_Pa','co2_mg_m3','wind_m_s','sky_C','soil_C','daily_rad_MJ_m2']:
            raise ValueError('Unexpected shared weather column contract')
        if shared.get('step_seconds') != 300 or type(shared.get('first_day')) is not int or not 1<=shared['first_day']<=363:
            raise ValueError('Unexpected shared weather time contract')
        if not all(isinstance(shared.get(k),str) and re.fullmatch('[0-9a-f]{64}',shared[k]) for k in ('epw_sha256','converted_csv_sha256')):
            raise ValueError('Shared weather provenance missing')
        forcing=np.asarray(shared['rows'],dtype=float)
        if forcing.shape != (433,8) or not np.isfinite(forcing).all():
            raise ValueError('Expected 433 finite five-minute samples')
        if len(actions)!=96 or 'weather_scenario' in data or 'weather_data_dir' in data:
            raise ValueError('Shared forcing requires 96 explicit 15-minute actions and no competing weather source')
        # Exact 15-minute nodes of the Plus weather matrix, no second interpolation.
        nodes=forcing[::3]
        day, smooth=computeisDay(nodes[:,0],900)
        matrix=np.column_stack((nodes,day,smooth))
        class SharedRepository:
            def load(self, *, location, growth_year, start_day, season_length, pred_horizon, dt, nd):
                if (start_day,season_length,pred_horizon,dt,nd)!=(shared['first_day']-1,1,.5,900,10):
                    raise RuntimeError('Upstream requested incompatible shared weather interval')
                return matrix.copy()
        kwargs.update(weather_repository=SharedRepository(), season_length=1,
                      weather_scenario_sampler_kwargs={'location':'shared_EPW','growth_year':2001,'start_day':shared['first_day']-1})
        provenance={k:shared[k] for k in ('epw_sha256','converted_csv_sha256','first_day','first_matlab_datenum')}
        provenance.update({'step_seconds':900,'samples':len(matrix),'source':'Plus converted weather; 15-minute exact nodes',
                           'forcing_sha256':hashlib.sha256(json.dumps(shared['rows'],separators=(',',':'),allow_nan=False).encode()).hexdigest(),
                           'reference_year_is_model_clock_only':True})
    env = gym.make('gl_gym/GreenLightTomato-v0', **kwargs)
    def clean(obs):
        result = {}
        for key, value in obs.items():
            a = np.asarray(value)
            if not np.isfinite(a).all():
                raise ArithmeticError('Nonfinite model observation: ' + key)
            result[key] = a.tolist()
        return result
    try:
        obs, _ = env.reset(seed=0)
        initial = clean(obs)
        steps = []
        for i, action in enumerate(actions):
            if not isinstance(action, list) or any(type(x) not in (int, float) for x in action):
                raise ValueError('Each action must contain numeric increments')
            u = np.asarray(action, dtype=np.float32)
            if not np.isfinite(u).all() or not env.action_space.contains(u):
                raise ValueError('Action outside upstream normalized space [-1,1]')
            obs, reward, terminated, truncated, _ = env.step(u)
            if not np.isfinite(reward):
                raise ArithmeticError('Nonfinite reward')
            steps.append({'elapsed_seconds': (i+1)*900, 'observations': clean(obs),
                          'terminated': bool(terminated), 'truncated': bool(truncated)})
            if terminated or truncated:
                break
        return {'backend':'GreenLight-Gym2 0.3.2', 'crop':'tomato',
                'weather_source':({'location':'shared_EPW','start_day':shared['first_day'],'epw_sha256':shared['epw_sha256']} if provenance else data.get('weather_scenario', {'location':'Amsterdam','growth_year':2010,'start_day':59})),
                'initial':initial,'steps':steps,'completed_steps':len(steps),
                'field_use_approved':False,'automatic_actuator_control':False,
                'rootzone_coupling':False, **({'shared_weather':provenance} if provenance else {}),
                'scope':'upstream research simulation, not a calibrated site or pepper forecast'}
    finally:
        env.close()

def run_external(filename):
    if not interpreter().is_file():
        raise RuntimeError('GreenLight runtime not installed; run greenlight_runner.py --install with the verified ZIP')
    output = subprocess.run([str(interpreter()), str(__file__), '--simulate', str(Path(filename).resolve())],
                            capture_output=True, text=True, encoding='utf-8', timeout=900)
    if output.returncode:
        raise RuntimeError(output.stderr[-4000:])
    return json.loads(output.stdout)

def main():
    p = argparse.ArgumentParser()
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument('--install')
    g.add_argument('--simulate')
    g.add_argument('--smoke', action='store_true')
    args = p.parse_args()
    if args.install:
        install(args.install)
    else:
        request = {'crop':'tomato','actions':[[0.0]*6]*4} if args.smoke else json.loads(Path(args.simulate).read_text(encoding='utf-8-sig'))
        result = simulate(request)
        if args.smoke and result['completed_steps'] != 4:
            raise RuntimeError('Smoke simulation stopped early')
        print(json.dumps(result, allow_nan=False))

if __name__ == '__main__':
    main()
