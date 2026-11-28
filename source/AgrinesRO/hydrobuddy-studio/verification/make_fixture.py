from pathlib import Path
import struct
import sys

source = Path(sys.argv[1]).read_bytes()
_, header_size, record_size = struct.unpack_from('<IHH', source, 4)
fields = []
for offset in range(68, header_size - 1, 48):
    descriptor = source[offset:offset+48]
    name = descriptor[:32].split(b'\0')[0].decode('ascii')
    fields.append((name, chr(descriptor[32]), descriptor[33], descriptor[34]))
assert 1 + sum(size for _, _, size, _ in fields) == record_size

salts = [
    ('KNO3 test', 'B', {'N (NO3-)':13,'K':38.3}, 1, 50, 2),
    ('MKP test', 'B', {'P':22.7,'K':28.7}, 1, 20, 4),
    ('Mg sulfate test', 'B', {'MG':10,'S':13}, 1, 30, 1),
    ('Ca nitrate test', 'A', {'N (NO3-)':15.5,'CA':19}, 0.9, 100, 2),
]
for output in sys.argv[2:]:
    path = Path(output)
    for mode in ('fixed','targets','stock-fixed'):
        header = bytearray(source[:header_size])
        struct.pack_into('<I',header,4,len(salts))
        result = bytearray(header)
        for name,tank,analysis,purity,weight,cost in salts:
            values = {**analysis,'PURITY':purity,'WEIGHT':weight if mode == 'fixed' else (200 if mode == 'stock-fixed' and name == 'KNO3 test' else 0),'COST':cost,
                      'NAME':name,'FORMULA':name,'CONCTYPE':tank}
            result.extend(b' ')
            for field,kind,size,decimals in fields:
                if kind == 'C':
                    encoded = str(values.get(field,'')).ljust(size)
                elif kind == 'N':
                    encoded = format(values.get(field,0),f'{size}.{decimals}f')
                else:
                    raise ValueError(f'Unhandled field type {kind}')
                assert len(encoded) == size
                result.extend(encoded.encode('ascii'))
        path.joinpath(f'test-{mode}.dbf').write_bytes(result + bytes([26]))

real_source = Path(sys.argv[1]).with_name('substances_win.dbf').read_bytes()
count, start, length = struct.unpack_from('<IHH',real_source,4)
selected = {
    'Potassium Nitrate', 'Calcium Nitrate (ag grade)', 'Magnesium Sulfate (Heptahydrate)',
    'Potassium Monobasic Phosphate', 'Boric Acid', 'Iron DTPA', 'Mn EDTA',
    'Zinc Sulfate (Monohydrate)', 'Copper Sulfate (pentahydrate)', 'Ammonium Sulfate',
    'Sodium Molybdate (Dihydrate)', 'Potassium Sulfate',
}
source_fields = {}
position = 1
for offset in range(68, start-1, 48):
    descriptor = real_source[offset:offset+48]
    name = descriptor[:32].split(b'\0')[0].decode('ascii')
    size = descriptor[33]
    source_fields[name] = (position, position+size)
    position += size
assert position == length

records = []
for i in range(count):
    record = real_source[start+i*length:start+(i+1)*length]
    name = record[1:81].decode('cp850').strip()
    if record[0] == 32 and name in selected:
        columns = {name: record[lo:hi] for name,(lo,hi) in source_fields.items()}
        columns['WEIGHT'] = format(0,'18.8f').encode('ascii')
        records.append(b' ' + b''.join(columns[name] for name,_,_,_ in fields))
assert len(records) == len(selected) and all(len(record) == record_size for record in records)
header = bytearray(source[:header_size])
struct.pack_into('<I',header,4,len(records))
for output in sys.argv[2:]:
    Path(output,'test-bank.dbf').write_bytes(header + b''.join(records) + bytes([26]))
