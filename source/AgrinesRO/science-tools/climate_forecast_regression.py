"""Run an actual Chronos-2 inference through the sensor bridge.

All temperatures and dates here are synthetic regression input, not farm data.
No mock or fallback; a missing runtime fails the positive test.
"""
import copy
from datetime import datetime, timedelta, timezone
from pathlib import Path
import sys

sys.path.insert(0,str(Path(__file__).resolve().parent/'engines'))
from climate_forecast_bridge import evaluate_holdout, forecast_sensor


def verify(backend='Chronos-2'):
    start=datetime(2024,1,1,tzinfo=timezone.utc)
    climate={'crop':'bell_pepper','evaluated_at':(start+timedelta(minutes=15*23)).isoformat(),
        'max_gap_minutes':15,
        'sensor_provenance':{'test-zone/test-sensor':{
            'calibrated_at':(start-timedelta(days=1)).isoformat(),
            'calibration_reference':'synthetic software regression'}},
        'observations':[dict(timestamp=(start+timedelta(minutes=15*i)).isoformat(),
            zone_id='test-zone',sensor_id='test-sensor',
            air_temp_c=22+(i%6)*0.5,rh_percent=70) for i in range(24)]}
    args=dict(climate=climate,zone_id='test-zone',sensor_id='test-sensor',
              series='temperature',prediction_length=2,backend=backend)
    for kind in ('gap','timezone','stale','uncalibrated'):
        bad=copy.deepcopy(args)
        sample=bad['climate']
        if kind=='gap': del sample['observations'][5]
        elif kind=='timezone': sample['observations'][5]['timestamp']='2024-01-01T01:15:00'
        elif kind=='stale': sample['evaluated_at']=(start+timedelta(days=1)).isoformat()
        else: sample['sensor_provenance']={}
        try:
            forecast_sensor(**bad)
        except ValueError:
            pass
        else:
            raise AssertionError('Invalid history accepted: '+kind)
    report=forecast_sensor(**args)
    assert report['status']=='sensor_forecast_executed_requires_validation'
    assert report['history_count']==24
    assert report['field_use_approved'] is False
    assert report['forecast']['interval_seconds']==900
    assert len(report['forecast']['predictions'])==2
    assert report['forecast']['backend']==backend
    assert report['forecast']['model_weights_sha256']==({'Chronos-2':'ddcda3c7508bf2528087723e98a20707cc04b7f370ae275a9fd88078ddba4f42','Chronos-T5':'9c8b6fde5300f72b01c173153bf9288fa0a200614275bf0585071ad71a6a3d43'}[backend])
    score = evaluate_holdout(**args)
    assert score['training_count'] == 22 and score['holdout_count'] == 2
    assert score['training_end'] == climate['observations'][21]['timestamp']
    assert score['observations'][0]['observed'] == climate['observations'][22]['air_temp_c']
    assert score['mean_absolute_error'] >= 0 and 0 <= score['interval_coverage'] <= 1
    print('Actual '+backend+' sensor workflow passed; synthetic software fixture only')


if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument('--backend',choices=['Chronos-2','Chronos-T5'],default='Chronos-2')
    verify(p.parse_args().backend)
