"""Install pinned Chronos-2 parameters from the local AgrinesRO weights archive."""
import argparse
import hashlib
from pathlib import Path
import shutil
import tempfile
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent / 'vendor' / 'models' / 'chronos-2'
SHA = 'ddcda3c7508bf2528087723e98a20707cc04b7f370ae275a9fd88078ddba4f42'
SIZE = 477930472
CONFIG_SHA = 'ef1143bfdc9c0376d9a056eefca46cb4b1ec3d0ffacd541ff56feb40fb708031'


def digest(path):
    checksum = hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            checksum.update(block)
    return checksum.hexdigest()


def verify(folder):
    weight = folder / 'model.safetensors'
    if weight.stat().st_size != SIZE or digest(weight) != SHA:
        raise ValueError('Chronos-2 model parameters failed integrity verification')
    if digest(folder / 'config.json') != CONFIG_SHA:
        raise ValueError('Chronos-2 configuration failed integrity verification')


def install_archive(archive, destination=ROOT):
    if destination.exists():
        verify(destination)
        return destination
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as tmp:
        stage = Path(tmp) / 'model'
        stage.mkdir()
        with ZipFile(archive) as source:
            for name, limit in [('model.safetensors', SIZE), ('config.json', 65536),
                                ('README.md', 1048576), ('AGRINESRO-PROVENANCE.json', 65536)]:
                info = source.getinfo('chronos-2/' + name)
                if info.file_size > limit:
                    raise ValueError('Unexpected size for ' + name)
                with source.open(info) as reader, (stage / name).open('xb') as writer:
                    shutil.copyfileobj(reader, writer, length=1024 * 1024)
        verify(stage)
        try:
            stage.rename(destination)
        except OSError:
            if not destination.is_dir():
                raise
            verify(destination)
    return destination


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('archive', nargs='?', type=Path)
    args = parser.parse_args()
    if args.archive:
        print(install_archive(args.archive))
    else:
        verify(ROOT)
        print(ROOT)
