"""Pass one calibrated sensor stream to the real isolated Chronos runtimes.

No resampling, imputation, invented data, hardware control or surrogate model.
Temperature and RH are separate univariate forecasts, not a joint VPD forecast.
"""
import json
from pathlib import Path
import tempfile
from datetime import timezone

from climate_core.climate_monitor import analyze_climate_timeseries, _reading, _stamp
from chronos_runner import run_external

SERIES = {'temperature': ('air_temp_c','degC'),
          'relative_humidity': ('rh_percent','percent')}


def forecast_sensor(*, climate, zone_id, sensor_id, series, prediction_length, backend='Chronos-2'):
    if backend not in ('Chronos-2','Chronos-T5'):
        raise ValueError('Explicit supported Chronos backend required')
    if series not in SERIES:
        raise ValueError('Select temperature or relative_humidity')
    if type(prediction_length) is not int or not 1 <= prediction_length <= 64:
        raise ValueError('Forecast horizon must be 1..64 intervals')
    if not isinstance(climate,dict) or 'evaluated_at' not in climate:
        raise ValueError('Explicit evaluation timestamp required')
    if not all(isinstance(s,str) and s.strip()==s and s for s in (zone_id,sensor_id)):
        raise ValueError('Explicit sensor and zone identifiers required')
    observed = analyze_climate_timeseries(climate)
    stream = next((s for s in observed['streams'] if s['zone_id']==zone_id and s['sensor_id']==sensor_id),None)
    if stream is None:
        raise ValueError('Requested sensor stream not found')
    if stream['calibration_status']!='user_documented_not_independently_verified':
        raise ValueError('Sensor calibration documentation required')
    if stream['timeliness_status']!='current_within_declared_age':
        raise ValueError('Stale or unevaluated sensor data')
    field,unit=SERIES[series]
    rows=[]
    for i,raw in enumerate(climate['observations']):
        row=_reading(raw,i)
        if row['zone_id']==zone_id and row['sensor_id']==sensor_id:
            if field not in row:
                raise ValueError('Selected sensor has missing measurements; no imputation')
            rows.append(row)
    rows.sort(key=lambda r:r['_timestamp'])
    if not 16<=len(rows)<=5000:
        raise ValueError('Require 16..5000 observations of the same sensor')
    stamps=[r['_timestamp'].astimezone(timezone.utc) for r in rows]
    cal=_stamp(climate['sensor_provenance'][zone_id+'/'+sensor_id]['calibrated_at'])
    if cal>stamps[0]:
        raise ValueError('Calibration postdates part of the history')
    if stamps[-1]>_stamp(climate['evaluated_at']):
        raise ValueError('History extends beyond evaluation timestamp')
    step=stamps[1]-stamps[0]
    if step.total_seconds()<=0 or any(b-a!=step for a,b in zip(stamps[:-1],stamps[1:])):
        raise ValueError('Sensor history must have a regular sampling interval; no silent gap filling')
    if step.total_seconds()>60*float(climate.get('max_gap_minutes',30)):
        raise ValueError('Sampling exceeds declared allowable sensor gap')
    request={'series':series,'unit':unit,'prediction_length':prediction_length,'backend':backend,
        'history':[{'timestamp':t.isoformat(),'value':r[field]} for t,r in zip(stamps,rows)]}
    with tempfile.TemporaryDirectory(prefix='agrinesro-climate-') as tmp:
        p=Path(tmp)/'observations.json'
        p.write_text(json.dumps(request,allow_nan=False),encoding='utf-8')
        result=run_external(p)
    if (result.get('backend')!=backend or result.get('series')!=series or result.get('unit')!=unit
            or result.get('field_use_approved') is not False
            or len(result.get('predictions',[]))!=prediction_length):
        raise RuntimeError('Unexpected Chronos result contract')
    return {'status':'sensor_forecast_executed_requires_validation','zone_id':zone_id,
        'sensor_id':sensor_id,'calibration_reference':stream['calibration_reference'],
        'history_count':len(rows),'history_start_utc':stamps[0].isoformat(),
        'history_end_utc':stamps[-1].isoformat(),'evaluated_at':climate['evaluated_at'],
        'observed_climate':stream,'forecast':result,'field_use_approved':False,
        'automatic_actuator_commands':[],
        'scope':'Independent univariate forecast; no joint VPD probability or physical energy prediction'}


def evaluate_holdout(*, climate, zone_id, sensor_id, series, prediction_length, backend='Chronos-2'):
    """Score actual future samples withheld from a timestamp-aligned forecast."""
    if series not in SERIES or type(prediction_length) is not int or not 1 <= prediction_length <= 64:
        raise ValueError('Invalid holdout series or horizon')
    observed = analyze_climate_timeseries(climate)
    stream = next((item for item in observed['streams'] if
                   (item['zone_id'], item['sensor_id']) == (zone_id, sensor_id)), None)
    if stream is None:
        raise ValueError('Sensor history missing')
    observations = [item for item in climate['observations']
                    if (item['zone_id'], item['sensor_id']) == (zone_id, sensor_id)]
    observations.sort(key=lambda item: _stamp(item['timestamp']))
    prefix, future = observations[:-prediction_length], observations[-prediction_length:]
    if len(prefix) < 16 or _stamp(future[-1]['timestamp']) > _stamp(climate['evaluated_at']):
        raise ValueError('Insufficient observed holdout')
    training = {**climate, 'observations': prefix, 'evaluated_at': prefix[-1]['timestamp']}
    result = forecast_sensor(climate=training, zone_id=zone_id, sensor_id=sensor_id,
                             series=series, prediction_length=prediction_length, backend=backend)
    model = result['forecast']
    comparisons = []
    for index, (actual, predicted) in enumerate(zip(future, model['predictions'], strict=True)):
        if _stamp(actual['timestamp']) != _stamp(predicted['timestamp_utc']):
            raise ValueError('Withheld observation does not match forecast timestamp')
        value = _reading(actual, index)[SERIES[series][0]]
        comparisons.append({**predicted, 'observed': value, 'error': predicted['p50'] - value,
                            'within_p10_p90': predicted['p10'] <= value <= predicted['p90']})
    return {'status': 'holdout_scored', 'backend': backend, 'zone_id': zone_id,
            'sensor_id': sensor_id, 'unit': model['unit'], 'training_end': training['evaluated_at'],
            'training_count': len(prefix), 'holdout_count': len(comparisons),
            'mean_absolute_error': sum(abs(row['error']) for row in comparisons) / prediction_length,
            'mean_signed_error': sum(row['error'] for row in comparisons) / prediction_length,
            'interval_coverage': sum(row['within_p10_p90'] for row in comparisons) / prediction_length,
            'observations': comparisons, 'model_weights_sha256': model['model_weights_sha256'],
            'field_use_approved': False, 'automatic_actuator_commands': []}
