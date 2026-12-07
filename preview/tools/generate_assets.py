from pathlib import Path
from PIL import Image, ImageDraw
import random

OUT = Path(__file__).resolve().parents[1] / "public" / "farm-assets"
OUT.mkdir(parents=True, exist_ok=True)
random.seed(21)

# Original, small-palette pixel art made specifically for this prototype.
# Transparent backgrounds keep each prop usable as a billboard or sprite.
def farmer():
    im = Image.new("RGBA", (64, 96), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    # shadow, boots, trousers, tunic, arms, face, scarf, hair/head-wrap, hoe
    d.ellipse((13, 87, 51, 94), fill=(28, 31, 25, 85))
    d.rectangle((19, 72, 29, 87), fill="#55402d"); d.rectangle((34, 72, 44, 87), fill="#55402d")
    d.rectangle((17, 84, 30, 89), fill="#3a3328"); d.rectangle((33, 84, 47, 89), fill="#3a3328")
    d.polygon([(19, 47), (44, 47), (46, 75), (34, 77), (31, 61), (28, 77), (16, 74)], fill="#536a45")
    d.polygon([(17, 31), (46, 31), (51, 58), (43, 63), (39, 50), (37, 69), (24, 69), (23, 50), (18, 62), (12, 57)], fill="#d9bd83")
    d.rectangle((22, 35, 42, 43), fill="#b55e43"); d.polygon([(23, 41), (42, 41), (37, 50), (27, 49)], fill="#b55e43")
    d.rectangle((13, 39, 19, 54), fill="#744834"); d.rectangle((45, 39, 51, 53), fill="#744834")
    d.ellipse((21, 9, 44, 36), fill="#8a5039"); d.rectangle((24, 21, 41, 33), fill="#a46548")
    d.rectangle((23, 20, 26, 25), fill="#35291f"); d.rectangle((39, 20, 42, 25), fill="#35291f")
    d.rectangle((29, 29, 37, 31), fill="#57362a")
    d.polygon([(18, 17), (22, 6), (42, 5), (49, 15), (45, 20), (39, 13), (27, 14), (21, 21)], fill="#384d42")
    d.rectangle((23, 11, 45, 15), fill="#607653"); d.rectangle((18, 17, 24, 22), fill="#607653")
    # woven satchel
    d.rectangle((42, 45, 53, 62), fill="#956643"); d.rectangle((44, 48, 51, 58), fill="#c2965d")
    for y in range(50, 58, 3): d.line((44, y, 51, y), fill="#755138", width=1)
    # tiny hoe carried in hand
    d.line((50, 48, 57, 72), fill="#694932", width=3); d.line((53, 47, 61, 45), fill="#aaa071", width=3)
    im.resize((128, 192), Image.Resampling.NEAREST).save(OUT / "farmer.png")

def crop(stage, name, colors):
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    soil = (92, 63, 39, 255); d.ellipse((9, 51, 55, 62), fill=(27, 33, 25, 75)); d.rectangle((13, 48, 51, 55), fill=soil)
    green, light, fruit = colors
    if stage == 0:
        d.rectangle((31, 43, 34, 51), fill=green); d.polygon([(32, 45), (19, 37), (22, 32), (33, 42)], fill=light); d.polygon([(33, 44), (45, 37), (42, 32), (32, 42)], fill=green)
    elif stage == 1:
        d.rectangle((30, 33, 34, 53), fill=green); d.polygon([(32, 42), (18, 33), (20, 27), (33, 39)], fill=light); d.polygon([(32, 46), (46, 35), (43, 29), (32, 40)], fill=green); d.polygon([(32, 36), (24, 27), (28, 22), (33, 33)], fill=light)
    else:
        d.rectangle((30, 24, 34, 53), fill=green)
        for pts,col in [([(32,43),(14,33),(17,27),(33,38)],light), ([(32,47),(49,34),(45,28),(31,41)],green), ([(32,36),(20,22),(25,17),(34,32)],green), ([(33,33),(41,18),(47,22),(36,37)],light), ([(32,28),(29,13),(35,10),(36,30)],fruit)]: d.polygon(pts, fill=col)
        d.ellipse((29, 7, 37, 16), fill=fruit); d.ellipse((23, 16, 30, 24), fill=fruit); d.ellipse((37, 18, 44, 26), fill=fruit)
    im.resize((128,128), Image.Resampling.NEAREST).save(OUT / name)

def tree():
    im=Image.new('RGBA',(96,128),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.ellipse((15,115,82,126),fill=(20,28,20,85)); d.polygon([(43,110),(37,75),(43,48),(53,49),(58,79),(55,112)],fill='#745037'); d.rectangle((41,71,56,77),fill='#8c6341')
    for x,y,r,c in [(20,45,25,'#405b42'),(48,33,34,'#4e7049'),(74,49,26,'#3d6041'),(33,63,24,'#5c794b'),(67,67,22,'#56754b')]:
        d.ellipse((x-r,y-r,x+r,y+r),fill=c); d.rectangle((x-r//2,y-r//3,x+r//2,y+r//3),fill=c)
    for x,y in [(26,43),(60,32),(75,54),(42,58)]: d.ellipse((x,y,x+6,y+7),fill='#d1a64f')
    im.resize((192,256),Image.Resampling.NEAREST).save(OUT/'baobab.png')

def tile(name, base, variations):
    im=Image.new('RGB',(64,64),base); p=im.load()
    palette=[tuple(bytes.fromhex(color.lstrip('#'))) for color in variations]
    for _ in range(120):
        x=random.randrange(64);y=random.randrange(64);c=random.choice(palette);p[x,y]=c
    im.save(OUT/name)

farmer(); crop(0,'millet_seedling.png',('#45683e','#71a24e','#d5af51')); crop(1,'millet_growing.png',('#45683e','#71a24e','#d5af51')); crop(2,'millet_ripe.png',('#45683e','#71a24e','#d5af51')); tree()
tile('grass.png','#637e4e',['#678452','#597449','#6c8551','#607949','#718651'])
tile('tilled.png','#79543c',['#805d42','#6a4b36','#8b6244','#704b35','#99704d'])
tile('watered.png','#544638',['#4a4c39','#5d503c','#624d37','#6a583e','#514435'])
print('generated', len(list(OUT.glob('*.png'))), 'original pixel-art assets in', OUT)
