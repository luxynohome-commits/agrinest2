"""Verify and stage owner-supplied resource bundle; does not install or push."""
import argparse, hashlib, json, stat, zipfile
from pathlib import Path, PurePosixPath
ROOT=Path(__file__).resolve().parent.parent
EXPECTED='152b93ccc54f9bc0cc6ccf4a73f8dc515ec09eb2ef6e88f89cf2bcf4c1c0463d'
MANIFEST='reference-assets/COMPLETE-RESOURCE-MANIFEST.json'
def digest(f):
    h=hashlib.sha256()
    for chunk in iter(lambda:f.read(1024*1024),b''): h.update(chunk)
    return h.hexdigest()
def main():
    p=argparse.ArgumentParser()
    p.add_argument('archive',type=Path)
    p.add_argument('--check-only',action='store_true')
    a=p.parse_args()
    with a.archive.open('rb') as f:
        if digest(f)!=EXPECTED: raise ValueError('Archive SHA256 mismatch')
    with zipfile.ZipFile(a.archive) as z:
        md=z.read(MANIFEST)
        m=json.loads(md)
        records=m['files']
        if m['format']!=1 or len(records)!=5013: raise ValueError('Unexpected manifest')
        names=[r['path'] for r in records]+[MANIFEST]
        if len(set(n.casefold() for n in names))!=len(names) or sorted(z.namelist())!=sorted(names):
            raise ValueError('Unexpected archive paths')
        records=records+[dict(path=MANIFEST,bytes=len(md),sha256=hashlib.sha256(md).hexdigest(),mode=420)]
        pending=[]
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
            dest=ROOT.joinpath(*q.parts)
            for x in [dest,*dest.parents]:
                if x.is_symlink(): raise ValueError('Symlink path '+str(x))
                if x==ROOT: break
            if dest.exists():
                if not dest.is_file(): raise ValueError('Not a file '+name)
                with dest.open('rb') as f:
                    if digest(f)!=r['sha256']: raise ValueError('Existing file conflict '+name)
            else: pending.append((r,dest))
        print('Validated',len(records),'files;',len(pending),'new files')
        if a.check_only: return
        for r,dest in pending:
            dest.parent.mkdir(parents=True,exist_ok=True)
            with z.open(r['path']) as f,dest.open('xb') as out:
                for chunk in iter(lambda:f.read(1024*1024),b''): out.write(chunk)
            dest.chmod(r['mode'])
        print('Extraction complete. Review before git add; never commit ZIP.')
if __name__=='__main__': main()
