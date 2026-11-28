"""Воспроизводимая подготовка лицензированного шрифта и бесшовных тайлов."""
from pathlib import Path
import shutil
from PIL import Image
import random
root=Path(__file__).resolve().parents[1]
assets=root/"assets"
font=Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
shutil.copyfile(font,assets/"interface.ttf")
license_path=Path("/usr/share/doc/fonts-dejavu-core/copyright")
if license_path.exists():
    shutil.copyfile(license_path,assets/"interface-font-LICENSE.txt")
# Цвет непрерывной границы одинаков у всех типов травы и троп.
for index,name in enumerate(("forest_grass_a","forest_grass_b","forest_moss","forest_path")):
    rng=random.Random(73421+index)
    im=Image.new("RGBA",(64,32))
    for y in range(32):
        for x in range(64):
            d=abs((x-31.5)/32)+abs((y-15.5)/16)
            if d>1.065:
                continue
            t=max(0,min(1,(.94-d)*8))
            base=(46,83,53)
            target=((54,92,57),(49,89,54),(43,79,49),(102,86,55))[index]
            n=rng.randint(-6,6)*t
            color=tuple(int(a+(b-a)*t+n) for a,b in zip(base,target))
            im.putpixel((x,y),color+(255,))
    im.save(assets/(name+".png"))
print("SR_ASSETS_READY")
