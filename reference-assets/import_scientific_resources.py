"""Verify and stage owner-supplied resource bundle; does not install or push."""
import argparse, hashlib, json, stat, zipfile
from pathlib import Path, PurePosixPath
ROOT=Path(__file__).resolve().parent.parent
EXPECTED='bf80aa8c1c73d08f04e76a5f059ce2b065ad7e53dda03af7f6add51e8ed04d61'
MANIFEST='reference-assets/COMPLETE-RESOURCE-MANIFEST.json'
def digest(f):
    h=hashlib.sha256()
    for chunk in iter(lambda:f.read(1024*1024),b''): h.update(chunk)
    return h.hexdigest()
def main():
    p=argparse.ArgumentParser()
    p.add_argument('archive',type=Path)
    p.add_argument('--check-only',action='store_true')
    p.add_argument('--vendor',action='store_true',help='Stage only phase-one GreenLight-Gym2 and Chronos upstream source inside active AgrinesRO science-tools/vendor')
    a=p.parse_args()
    with a.archive.open('rb') as f:
        if digest(f)!=EXPECTED: raise ValueError('Archive SHA256 mismatch')
    with zipfile.ZipFile(a.archive) as z:
        md=z.read(MANIFEST)
        m=json.loads(md)
        records=m['files']
        if m['format']!=1 or len(records)!=5896: raise ValueError('Unexpected manifest')
        names=[r['path'] for r in records]+[MANIFEST]
        if len(set(n.casefold() for n in names))!=len(names) or sorted(z.namelist())!=sorted(names):
            raise ValueError('Unexpected archive paths')
        records=records+[dict(path=MANIFEST,bytes=len(md),sha256=hashlib.sha256(md).hexdigest(),mode=420)]
        pending=[]
        selected=0
        for r in records:
            name=r['path']; q=PurePosixPath(name)
            if q.is_absolute() or '..' in q.parts or chr(92) in name or '.git' in q.parts or len(q.parts)<2 or q.parts[0]!='reference-assets':
                raise ValueError('Unsafe path: '+name)
            if name not in (MANIFEST,'reference-assets/SUPPORT-MANIFEST.json') and (len(q.parts)<3 or q.parts[1] not in ('motor1','motor2','motor3','upstream')):
                raise ValueError('Unexpected destination '+name)
            info=z.getinfo(name)
            if stat.S_ISLNK(info.external_attr>>16) or info.file_size!=r['bytes'] or r['mode'] not in (420,493):
                raise ValueError('Invalid metadata '+name)
            with z.open(info) as f:
                if digest(f)!=r['sha256']: raise ValueError('File SHA256 mismatch '+name)
            if a.vendor:
                # Validate the whole archive, but stage only the approved phase-one sources.
                # Never reintroduce deferred upstream projects or old engine copies into the active tree.
                roots={'GreenLight-Gym2-master':'GreenLight-Gym2',
                       'GreenLight-Gym2':'GreenLight-Gym2',
                       'chronos-forecasting-main':'chronos-forecasting',
                       'chronos-forecasting':'chronos-forecasting'}
                if len(q.parts)<4 or q.parts[1]!='upstream' or q.parts[2] not in roots:
                    continue
                dest=ROOT.joinpath('source','AgrinesRO','science-tools','vendor',roots[q.parts[2]],*q.parts[3:])
            else:
                dest=ROOT.joinpath(*q.parts)
            selected+=1
            for x in [dest,*dest.parents]:
                if x.is_symlink(): raise ValueError('Symlink path '+str(x))
                if x==ROOT: break
            if dest.exists():
                if not dest.is_file(): raise ValueError('Not a file '+name)
                with dest.open('rb') as f:
                    if digest(f)!=r['sha256']: raise ValueError('Existing file conflict '+name)
            else: pending.append((r,dest))
        print('Validated',len(records),'archive files;',selected,'selected;',len(pending),'new files')
        if a.check_only: return
        for r,dest in pending:
            dest.parent.mkdir(parents=True,exist_ok=True)
            with z.open(r['path']) as f,dest.open('xb') as out:
                for chunk in iter(lambda:f.read(1024*1024),b''): out.write(chunk)
            dest.chmod(r['mode'])
        print('Extraction complete. Review before git add; never commit ZIP.')
if __name__=='__main__': main()
