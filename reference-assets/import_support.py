"""Stage supplemental files only. No installation, execution, or git push."""
import hashlib,json,sys,zipfile,stat
from pathlib import Path,PurePosixPath
ROOT=Path(__file__).resolve().parent.parent
MANIFEST='reference-assets/SUPPORT-MANIFEST.json'
EXPECTED='4e9e2b5f454c94d81b5585fc3db4324bb5018af75de8212c61e7a3c4c5b011a7'
def sha(b): return hashlib.sha256(b).hexdigest()
def main():
    archive=Path(sys.argv[1]).resolve()
    if sha(archive.read_bytes())!=EXPECTED:
        raise ValueError('Archive SHA256 mismatch')
    with zipfile.ZipFile(archive) as z:
        m=json.loads(z.read(MANIFEST))
        records=m['files']
        if len(records)!=521: raise ValueError('Unexpected file count')
        expected={r['path'] for r in records}|{MANIFEST}
        if set(z.namelist())!=expected or len(z.namelist())!=len(expected):
            raise ValueError('Unexpected or duplicate archive paths')
        pending=[]
        for r in records+[{'path':MANIFEST,'bytes':len(z.read(MANIFEST)),'sha256':sha(z.read(MANIFEST))}]:
            name=r['path']; p=PurePosixPath(name)
            if p.is_absolute() or '..' in p.parts or '\\' in name or (name!=MANIFEST and (len(p.parts)<3 or p.parts[0]!='reference-assets' or p.parts[1] not in ('motor1','motor2','motor3'))):
                raise ValueError('Unsafe destination: '+name)
            data=z.read(name)
            if len(data)!=r['bytes'] or sha(data)!=r['sha256']: raise ValueError('Bad digest '+name)
            dest=ROOT.joinpath(*p.parts)
            if any(x.is_symlink() for x in [dest,*dest.parents] if x==ROOT or ROOT in x.parents):
                raise ValueError('Symlink path '+name)
            if dest.exists():
                if not dest.is_file() or sha(dest.read_bytes())!=sha(data): raise ValueError('Conflicting existing file '+name)
            else: pending.append((dest,data,z.getinfo(name).external_attr>>16))
        for dest,data,mode in pending:
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(data)
            if mode&0o111: dest.chmod(dest.stat().st_mode|0o111)
        print('Validated 521 supplemental files; wrote',len(pending),'including manifest. Review before committing.')
if __name__=='__main__': main()
