from pathlib import Path
from PIL import Image,ImageOps
root=Path(__file__).parent/'assets'
ui=root/'ui'
# Preserve original JPEGs in source. High-quality WebP is the installed guide format.
for f in (root/'guide'/'fa').glob('H*.jpg'):
    with Image.open(f) as im:
        im.save(f.with_suffix('.webp'),quality=96,method=6)
with Image.open(ui/'home_hero.jpg') as im:
    photo=im.crop((0,0,int(im.width*.29),im.height)).convert('RGB')
    photo=ImageOps.fit(photo,(900,410),Image.Resampling.LANCZOS)
    photo.save(ui/'hero-photo.jpg',quality=95)
for name in ('hero-photo','home-about-photo','about-plant','home-footer','help_hero','settings_hero'):
    f=ui/(name+'.jpg')
    if f.exists():
        with Image.open(f) as im:
            im.save(f.with_suffix('.webp'),quality=95,method=6)
