"""Воспроизводимая подготовка шрифта и детализированных бесшовных тайлов."""
from pathlib import Path
import random
import shutil
from PIL import Image

root=Path(__file__).resolve().parents[1]
assets=root/"assets"
font=Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")
shutil.copyfile(font,assets/"interface.ttf")
license_path=Path("/usr/share/doc/fonts-dejavu-core/copyright")
if license_path.exists():
    shutil.copyfile(license_path,assets/"interface-font-LICENSE.txt")

# У всех тайлов общая базовая кромка: она не зависит от случайных деталей.
targets=(
    (54,92,57),    # светлая трава
    (49,89,54),    # затенённая трава
    (43,79,49),    # мох
    (102,86,55),   # тропа
)
detail_palettes=(
    ((37,73,46),(71,111,57),(111,132,64),(151,151,79)),
    ((32,66,45),(64,101,54),(94,119,62),(128,139,75)),
    ((31,65,42),(57,94,49),(84,119,55),(122,145,63)),
    ((74,62,45),(123,103,65),(151,128,79),(83,76,54)),
)
patterns=(
    ((0,0),(1,0),(0,-1),(2,1)),
    ((0,0),(1,0),(0,1),(-1,1)),
    ((0,0),(1,0),(2,0),(1,-1),(0,1)),
    ((0,0),(1,0),(2,0),(0,1),(1,1),(2,1),(3,1)),
)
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
            target=targets[index]
            n=rng.randint(-6,6)*t
            color=tuple(int(a+(b-a)*t+n) for a,b in zip(base,target))
            im.putpixel((x,y),color+(255,))

    # Несколько раздельных пиксельных кластеров дают траве и каменной тропе фактуру,
    # не трогая общую кромку изометрического ромба.
    dark,mid,light,glint=detail_palettes[index]
    pattern=patterns[index]
    for _ in range(19 if index==3 else 15):
        cx=rng.randint(8,55)
        cy=rng.randint(5,26)
        if abs((cx-31.5)/32)+abs((cy-15.5)/16)>.82:
            continue
        shade=rng.choice((dark,mid,mid,light))
        for dx,dy in pattern:
            x,y=cx+dx,cy+dy
            if 0<=x<64 and 0<=y<32:
                d=abs((x-31.5)/32)+abs((y-15.5)/16)
                if d<.90:
                    im.putpixel((x,y),shade+(255,))
        if index==3:
            # Несколько светлых граней отмечают отдельные плиты.
            x,y=cx+1,cy
            if 0<=x<64 and 0<=y<32 and abs((x-31.5)/32)+abs((y-15.5)/16)<.90:
                im.putpixel((x,y),glint+(255,))
        elif index==2 and rng.random()<.48:
            x,y=cx+2,cy-1
            if 0<=x<64 and 0<=y<32 and abs((x-31.5)/32)+abs((y-15.5)/16)<.90:
                im.putpixel((x,y),glint+(255,))
        elif index<2 and rng.random()<.42:
            # Короткие листья с одним ярким кончиком.
            x,y=cx,cy-2
            if 0<=x<64 and 0<=y<32 and abs((x-31.5)/32)+abs((y-15.5)/16)<.90:
                im.putpixel((x,y),glint+(255,))
    im.save(assets/(name+".png"))
print("SR_ASSETS_READY")
