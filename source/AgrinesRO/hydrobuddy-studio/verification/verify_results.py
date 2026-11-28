from decimal import Decimal
from pathlib import Path
import sys

def read_cases(path):
    cases = {}
    for row in Path(path).read_text().splitlines():
        if row.startswith('CASE '):
            name = row[5:]
            cases[name] = []
        else:
            cases[name].append(row)
    return cases

def amount(rows, salt):
    return Decimal(next(r.split('|')[2] for r in rows if r.startswith(f'SALT {salt}|')))

def nutrient(rows, element):
    return Decimal(next(r.split('|')[1] for r in rows if r.startswith(f'NUTRIENT {element}|')))

original, fixed = [read_cases(path) for path in sys.argv[1:]]
assert len(original) == 10 and len(fixed) == 12
changed = [name for name in original if original[name] != fixed[name]]
assert changed == ['stock-fixed-notifications-off'], changed

for suffix, expected in (('', 500), ('12.5x-', 625)):
    with_messages = fixed[f'stock-fixed-{suffix}notifications-on']
    without_messages = fixed[f'stock-fixed-{suffix}notifications-off']
    assert with_messages == without_messages
    assert amount(with_messages, 'B - KNO3 test') == expected
    assert nutrient(with_messages, 'K') == Decimal('248.9')

fixed_weights = fixed['fixed-mass-100L']
expected_nitrate = (Decimal('50') * Decimal('0.13') +
                    Decimal('100') * Decimal('0.155') * Decimal('0.9')) * 10
expected_potassium = (Decimal('50') * Decimal('0.383') +
                      Decimal('20') * Decimal('0.287')) * 10
assert nutrient(fixed_weights, 'N (NO3-)') == expected_nitrate
assert nutrient(fixed_weights, 'K') == expected_potassium
assert nutrient(fixed['fixed-mass-200L-plus-water'], 'K') == expected_potassium / 2 + 30
print('9 unchanged baseline scenarios; 1 corrected baseline; 2 passing fractional-factor scenarios.')
