"""Воспроизводимая подготовка шрифта и детализированных бесшовных тайлов."""
from pathlib import Path
import random
import math
import shutil
from PIL import Image, ImageDraw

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

# Четыре бесшовных изометрических варианта пола крипты.
def dungeon_floor_tile(variant):
    rng=random.Random(9137+variant*701)
    im=Image.new("RGBA",(64,32),(0,0,0,0))
    d=ImageDraw.Draw(im)
    d.polygon([(31,0),(63,16),(31,31),(0,16)],fill=(19,24,34,255))
    bases=((43,52,62),(45,54,63),(41,48,58),(47,53,59))
    d.polygon([(31,2),(60,16),(31,29),(3,16)],fill=bases[variant]+(255,))
    seams=(
        [(31,2),(31,9),(25,13),(25,18)],
        [(3,16),(12,16),(18,19),(18,24)],
        [(60,16),(49,16),(44,13),(38,14)],
        [(31,29),(31,23),(37,20),(37,16)])
    for index,points in enumerate(seams):
        color=(72,83,88,255) if index%2==variant%2 else (27,34,44,255)
        d.line(points,fill=color,width=1)
    d.line([(1,16),(31,1),(62,16)],fill=(91,104,108,255),width=1)
    d.line([(62,16),(31,30),(1,16)],fill=(12,17,26,255),width=1)
    palette=((64,76,81),(88,100,99),(119,128,115))
    if variant==1: palette=((36,75,57),(54,104,70),(79,118,73))
    elif variant==2: palette=((39,113,119),(54,157,159),(101,195,176))
    elif variant==3: palette=((112,82,44),(169,127,58),(217,178,85))
    for x,y in ((10,15),(18,11),(43,19),(51,14),(31,8),(31,23)):
        if rng.random()<.55:
            color=palette[rng.randrange(len(palette))]+(255,)
            for dx,dy in ((0,0),(1,0),(0,1)):
                xx,yy=x+dx,y+dy
                if abs((xx-31.5)/32)+abs((yy-15.5)/16)<.92:
                    d.point((xx,yy),fill=color)
    if variant==2:
        for point,color in (((31,14),(48,139,143,255)),((32,15),(83,194,181,255)),((31,16),(48,139,143,255))):
            d.point(point,fill=color)
    elif variant==3:
        for point,color in (((31,14),(162,120,55,255)),((32,15),(223,185,95,255)),((31,16),(162,120,55,255))):
            d.point(point,fill=color)
    pixels=im.load()
    for y in range(32):
        for x in range(64):
            if abs((x-31.5)/32)+abs((y-15.5)/16)>.985:
                pixels[x,y]=(0,0,0,0)
    return im

for variant in range(4):
    tile=dungeon_floor_tile(variant)
    tile.save(assets/f"dungeon_floor_{variant}.png")
    if variant==0:
        tile.save(assets/"dungeon_floor.png")

# Отдельная плиточная арена хранителя читается как центр боя и поддерживает телеграфы.
def dungeon_boss_arena():
    w,h=576,288
    im=Image.new("RGBA",(w,h),(0,0,0,0))
    d=ImageDraw.Draw(im)
    diamond=[(w//2,0),(w-1,h//2),(w//2,h-1),(0,h//2)]
    d.polygon(diamond,fill=(12,18,28,255))
    palette=((31,39,49,255),(36,43,52,255),(29,38,47,255),(42,45,51,255))
    for gx in range(-4,5):
        for gy in range(-4,5):
            cx=w//2+(gx-gy)*32
            cy=h//2+(gx+gy)*16
            shade=palette[(gx*3+gy*5)%len(palette)]
            tile=[(cx,cy-16),(cx+32,cy),(cx,cy+16),(cx-32,cy)]
            d.polygon(tile,fill=shade)
            d.line([(cx-30,cy),(cx,cy-15),(cx+30,cy)],fill=(66,72,75,255),width=1)
            d.line([(cx+30,cy),(cx,cy+15),(cx-30,cy)],fill=(17,23,31,255),width=1)
            if (gx+gy)%3==0:
                d.line([(cx-7,cy+2),(cx-2,cy+4),(cx+3,cy+2)],fill=(76,77,68,255),width=1)
    d.line(diamond+[diamond[0]],fill=(95,91,72,255),width=3)
    d.line([(w//2,8),(w-10,h//2),(w//2,h-9),(10,h//2),(w//2,8)],fill=(22,38,43,255),width=2)
    d.ellipse((145,56,431,232),outline=(104,54,31,255),width=9)
    d.ellipse((149,60,427,228),outline=(230,123,40,255),width=3)
    d.ellipse((174,76,402,212),outline=(130,72,37,255),width=2)
    d.ellipse((203,91,373,197),outline=(31,107,109,255),width=5)
    d.ellipse((208,94,368,194),outline=(57,205,181,255),width=2)
    for angle in range(0,360,15):
        rad=math.radians(angle)
        inner=(288+int(math.cos(rad)*91),144+int(math.sin(rad)*55))
        outer=(288+int(math.cos(rad)*130),144+int(math.sin(rad)*79))
        color=(255,176,64,255) if angle%30==0 else (128,83,49,255)
        d.line([inner,outer],fill=color,width=2 if angle%30==0 else 1)
        if angle%30==0:
            px,py=288+int(math.cos(rad)*118),144+int(math.sin(rad)*72)
            d.rectangle((px-2,py-2,px+2,py+2),fill=(255,206,104,255))
    for cx,cy in ((288,39),(485,144),(288,249),(91,144)):
        d.polygon([(cx,cy-10),(cx+6,cy),(cx,cy+10),(cx-6,cy)],fill=(18,79,82,255))
        d.polygon([(cx,cy-6),(cx+3,cy),(cx,cy+6),(cx-3,cy)],fill=(82,229,199,255))
        d.point((cx,cy-2),fill=(214,255,228,255))
    d.ellipse((278,134,298,154),fill=(36,83,76,255),outline=(228,164,67,255),width=2)
    d.rectangle((285,137,291,151),fill=(66,229,191,255))
    im.save(assets/"dungeon_boss_arena.png")

dungeon_boss_arena()

# Текстурированный фон крипты продолжает сцену за пределами проходимых плит.
# Текстурированная бесшовная подложка крипты продолжает сцену под комнатами.
def dungeon_backdrop():
    rng=random.Random(14651)
    w,h=768,1024
    im=Image.new("RGBA",(w,h),(10,15,25,255))
    d=ImageDraw.Draw(im)
    for gy in range(-45,46):
        for gx in range(-45,46):
            cx=w//2+(gx-gy)*32
            cy=h//2+(gx+gy)*16
            if cx < -40 or cx > w+40 or cy < -24 or cy > h+24:
                continue
            base=rng.choice(((17,23,33,255),(19,25,36,255),(21,27,37,255),(16,22,32,255)))
            d.polygon([(cx,cy-16),(cx+32,cy),(cx,cy+16),(cx-32,cy)],fill=base)
            d.line([(cx-31,cy),(cx,cy-15),(cx+31,cy)],fill=(29,37,48,255),width=1)
            d.line([(cx+31,cy),(cx,cy+15),(cx-31,cy)],fill=(11,16,25,255),width=1)
            for _ in range(rng.randint(2,5)):
                px=cx+rng.randint(-21,21)
                py=cy+rng.randint(-9,9)
                if abs(px-cx)/32+abs(py-cy)/16<.72:
                    shade=rng.choice(((24,31,42,255),(27,34,45,255),(13,19,29,255)))
                    d.rectangle((px,py,px+rng.randint(1,3),py+rng.randint(0,1)),fill=shade)
            if rng.random()<.035:
                px=cx+rng.randint(-12,12)
                py=cy+rng.randint(-5,5)
                d.line([(px,py),(px+3,py+2),(px+5,py+1)],fill=(34,48,56,255),width=1)
    im.save(assets/"dungeon_backdrop.png")

dungeon_backdrop()

# Каменные опоры и жаровни дают комнатам вертикальные ориентиры и тёплый свет.
def dungeon_column():
    im=Image.new("RGBA",(48,80),(0,0,0,0))
    d=ImageDraw.Draw(im)
    d.polygon([(8,65),(24,73),(40,65),(24,58)],fill=(10,14,22,255))
    d.polygon([(11,20),(24,13),(37,20),(37,60),(24,67),(11,60)],fill=(35,45,56,255))
    d.polygon([(11,20),(24,27),(24,67),(11,60)],fill=(27,36,48,255))
    d.polygon([(24,27),(37,20),(37,60),(24,67)],fill=(48,59,68,255))
    d.polygon([(7,18),(24,9),(41,18),(24,28)],fill=(72,82,87,255))
    d.line([(7,18),(24,27),(41,18)],fill=(113,121,116,255),width=2)
    d.polygon([(6,14),(24,4),(42,14),(42,20),(24,30),(6,20)],fill=(52,63,72,255))
    d.line([(6,14),(24,4),(42,14)],fill=(115,126,125,255),width=2)
    d.line([(8,20),(24,29),(40,20)],fill=(22,30,40,255),width=2)
    d.line([(12,34),(23,40),(23,47),(12,41)],fill=(17,25,35,255),width=1)
    d.line([(25,39),(36,33)],fill=(21,30,39,255),width=1)
    d.line([(12,52),(23,58)],fill=(20,29,39,255),width=1)
    d.rectangle((21,34,27,52),fill=(25,73,78,255))
    d.polygon([(24,32),(29,38),(24,44),(19,38)],fill=(40,139,146,255))
    d.point((24,38),fill=(104,226,206,255))
    d.line([(24,45),(24,53)],fill=(77,187,175,255),width=2)
    d.rectangle((8,63,40,69),fill=(66,76,81,255))
    d.line([(8,63),(24,70),(40,63)],fill=(111,119,113,255),width=2)
    return im

def dungeon_brazier():
    im=Image.new("RGBA",(40,64),(0,0,0,0))
    glow=Image.new("RGBA",(40,64),(0,0,0,0))
    gd=ImageDraw.Draw(glow)
    gd.ellipse((5,0,35,33),fill=(244,105,31,35))
    gd.ellipse((11,5,29,29),fill=(255,157,55,40))
    im=Image.alpha_composite(im,glow)
    d=ImageDraw.Draw(im)
    d.polygon([(15,23),(25,23),(27,48),(13,48)],fill=(39,48,57,255))
    d.line([(16,27),(16,46)],fill=(93,99,97,255),width=2)
    d.polygon([(8,49),(32,49),(36,57),(4,57)],fill=(46,55,63,255))
    d.line([(4,56),(36,56)],fill=(108,111,102,255),width=2)
    d.polygon([(12,21),(28,21),(32,26),(8,26)],fill=(76,79,75,255))
    d.polygon([(20,3),(24,10),(29,15),(27,23),(20,28),(13,23),(11,17),(16,12)],fill=(191,73,28,255))
    d.polygon([(20,8),(24,14),(25,20),(20,25),(16,21),(16,16)],fill=(248,153,43,255))
    d.polygon([(20,13),(23,18),(21,23),(18,20),(18,17)],fill=(255,225,112,255))
    d.point((16,13),fill=(241,103,35,255))
    d.point((26,16),fill=(245,126,39,255))
    return im

dungeon_column().save(assets/"dungeon_column.png")
dungeon_brazier().save(assets/"dungeon_brazier.png")

print("SR_ASSETS_READY")
