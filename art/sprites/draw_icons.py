import math, random, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT = "/tmp/toc/art/out"; os.makedirs(OUT, exist_ok=True)
SS = 4  # supersampling
random.seed(7)

def canvas(w, h):
    im = Image.new("RGBA", (w*SS, h*SS), (0,0,0,0)); return im, ImageDraw.Draw(im)
def fin(im, w, h): return im.resize((w, h), Image.LANCZOS)
def P(pts): return [(x*SS, y*SS) for x, y in pts]
def poly(d, pts, fill, outline=(20,18,16,255), width=1.2):
    d.polygon(P(pts), fill=fill)
    if outline: d.line(P(pts+[pts[0]]), fill=outline, width=max(1,int(width*SS)), joint="curve")
def ell(d, box, fill, outline=(20,18,16,255), width=1.2):
    x0,y0,x1,y1 = box; d.ellipse([x0*SS,y0*SS,x1*SS,y1*SS], fill=fill, outline=outline, width=max(1,int(width*SS)) if outline else 0)
def rect(d, box, fill, outline=(20,18,16,255), width=1.2):
    x0,y0,x1,y1 = box; poly(d, [(x0,y0),(x1,y0),(x1,y1),(x0,y1)], fill, outline, width)
def shade(c, f): return tuple(max(0,min(255,int(v*f))) for v in c[:3]) + (c[3] if len(c)>3 else 255,)

COAL=(38,36,40,255); WASH=(52,62,84,255); BRICK=(132,70,50,255); STONE=(150,140,124,255)
IRON=(92,96,100,255); WOOD=(120,86,52,255); MINIO=(217,71,43,255); WATER=(47,127,176,255)

def lump(d, cx, cy, r, base, seed, gloss=True):
    rnd = random.Random(seed); pts=[]
    for i in range(7):
        a = i/7*2*math.pi + rnd.uniform(-.25,.25); rr = r*rnd.uniform(.75,1.05)
        pts.append((cx+math.cos(a)*rr, cy+math.sin(a)*rr*0.85))
    poly(d, pts, base, (10,10,12,255), 1.0)
    # facets
    top = [p for p in pts if p[1] < cy]
    if len(top) >= 2: poly(d, [(cx,cy-r*0.1)]+top[:3], shade(base,1.45), None)
    if gloss: ell(d, (cx-r*0.45, cy-r*0.55, cx-r*0.1, cy-r*0.3), (210,225,245,200), None)

def shadow(im, offset=(3,3), blur=2.5, alpha=110):
    a = im.split()[3]
    sh = Image.new("RGBA", im.size, (0,0,0,0)); sh.putalpha(a.point(lambda v: alpha if v>0 else 0))
    sh = sh.filter(ImageFilter.GaussianBlur(blur*SS))
    base = Image.new("RGBA", im.size, (0,0,0,0)); base.paste(sh, (offset[0]*SS, offset[1]*SS), sh)
    base.alpha_composite(im); return base

# ---------------- icons 64 ----------------
def icon_washed_coal():
    im, d = canvas(64,64)
    for (x,y,r,s) in [(22,40,14,1),(42,42,13,2),(32,26,13,3),(48,24,9,4)]:
        lump(d,x,y,r,WASH,s)
    for (x,y) in [(14,22),(54,40),(26,54)]:
        ell(d,(x-2,y-3,x+2,y+3),(120,190,235,230),(30,80,120,255),0.6)
    return fin(shadow(im,(2,2),1.5),64,64)

def icon_washery(size=64, s=1.0):
    im, d = canvas(size,size); k=size/64
    def S(pts): return [(x*k,y*k) for x,y in pts]
    poly(d,S([(6,40),(58,40),(58,58),(6,58)]),BRICK)
    for y in (45,50,55): d.line(P(S([(6,y),(58,y)])),fill=(90,45,32,255),width=int(SS*k))
    poly(d,S([(10,22),(46,22),(50,40),(6,40)]),IRON)        # jig tank
    poly(d,S([(12,26),(44,26),(46,34),(10,34)]),WATER,(20,60,90,255))
    for x in (16,24,32,40): d.line(P(S([(x,27),(x+1,33)])),fill=(150,200,235,255),width=int(SS*k))
    poly(d,S([(48,10),(55,10),(55,40),(48,40)]),(70,70,72,255))                 # chimney
    poly(d,S([(47,8),(56,8),(56,11),(47,11)]),MINIO)
    poly(d,S([(4,40),(60,40),(60,43),(4,43)]),MINIO)
    lump(d,20*k,50*k,5*k,COAL,9,False); lump(d,30*k,51*k,4*k,WASH,8)
    return fin(shadow(im,(2,2),1.5),size,size)

def icon_kiln(size=64):
    im, d = canvas(size,size); k=size/64
    def S(pts): return [(x*k,y*k) for x,y in pts]
    poly(d,S([(12,58),(52,58),(44,18),(20,18)]),STONE)
    for y in (26,34,42,50):
        w = (y-18)/40*8
        d.line(P(S([(20-w,y),(44+w,y)])),fill=shade(STONE,.75),width=int(SS*k))
    poly(d,S([(24,10),(40,10),(40,18),(24,18)]),shade(STONE,.9))
    poly(d,S([(26,58),(38,58),(38,46),(32,41),(26,46)]),(40,20,12,255))
    poly(d,S([(28,58),(36,58),(36,48),(32,45),(28,48)]),(255,150,40,255),None)
    ell(d,(30*k,51*k,34*k,56*k),(255,230,140,255),None)
    ell(d,(18*k,2*k,34*k,10*k),(200,200,200,120),None)
    return fin(shadow(im,(2,2),1.5),size,size)

def icon_tub(size=64):
    im, d = canvas(size,size); k=size/64
    def S(pts): return [(x*k,y*k) for x,y in pts]
    for x in (18,46): ell(d,(x*k-6*k,44*k,x*k+6*k,56*k),(50,50,52,255)); ell(d,((x-2)*k,48*k,(x+2)*k,52*k),(140,140,140,255),None)
    poly(d,S([(6,24),(58,24),(52,48),(12,48)]),IRON)
    poly(d,S([(6,24),(58,24),(57,28),(7,28)]),shade(IRON,1.3))
    for x in (20,32,44): d.line(P(S([(x,28),(x-1,47)])),fill=shade(IRON,.7),width=int(SS*k))
    for (x,y,r,s) in [(20,22,8,11),(32,18,9,12),(44,22,8,13)]: lump(d,x*k,y*k,r*k,(120,112,100,255),s,False)
    d.line(P(S([(58,26),(64,22)])),fill=(150,130,90,255),width=int(2*SS*k))
    return fin(shadow(im,(2,2),1.5),size,size)

def icon_shaft():
    im, d = canvas(64,64)
    ell(d,(8,38,56,60),(30,40,48,255))
    ell(d,(12,41,52,57),WATER,(20,60,90,255))
    for x in (20,30,40): d.arc([ (x-4)*SS,47*SS,(x+4)*SS,51*SS],200,340,fill=(160,210,240,255),width=SS)
    for a,b in [((14,48),(28,6)),((50,48),(36,6))]: d.line(P([a,b]),fill=(60,58,56,255),width=3*SS)
    d.line(P([(28,6),(36,6)]),fill=(60,58,56,255),width=3*SS)
    ell(d,(26,2,38,14),None,MINIO,1.6); d.line(P([(32,8),(32,40)]),fill=(170,160,140,255),width=SS)
    d.line(P([(18,30),(46,30)]),fill=(60,58,56,255),width=2*SS)
    return fin(shadow(im,(2,2),1.5),64,64)

def icon_archive():
    im, d = canvas(64,64)
    poly(d,[(8,26),(56,26),(56,58),(8,58)],WOOD)
    for y in (36,46): d.line(P([(8,y),(56,y)]),fill=shade(WOOD,.65),width=SS)
    poly(d,[(4,20),(60,20),(56,26),(8,26)],shade(WOOD,1.25))
    poly(d,[(16,8),(44,6),(46,24),(18,26)],(235,225,200,255),(90,80,60,255),1)
    for y in (12,16,20): d.line(P([(21,y),(41,y-1)]),fill=(110,100,85,255),width=SS)
    rect(d,(26,38,38,44),MINIO,(60,20,10,255),1)
    return fin(shadow(im,(2,2),1.5),64,64)

def tech(icon_fn_img, extra=None):
    im = Image.new("RGBA",(256,256),(0,0,0,0))
    big = icon_fn_img.resize((220,220), Image.LANCZOS)
    im.alpha_composite(big,(18,18)); return im

def tech_brick():
    im, d = canvas(256,256)
    for row in range(4):
        for col in range(4-row):
            x = 40 + col*46 + row*23; y = 190 - row*34
            poly(d,[(x,y),(x+44,y),(x+44,y+30),(x,y+30)],BRICK)
            poly(d,[(x,y),(x+44,y),(x+50,y-6),(x+6,y-6)],shade(BRICK,1.3))
    ell(d,(150,30,230,110),None,MINIO,6)
    d.text((168*SS,48*SS),"+",fill=MINIO)
    return fin(shadow(im,(6,6),4),256,256)

icons = {
  "washed-coal": icon_washed_coal(), "coal-washery": icon_washery(), "lime-kiln": icon_kiln(),
  "incline-tub": icon_tub(), "flooded-shaft": icon_shaft(), "archive-box": icon_archive(),
}
for k,v in icons.items(): v.save(f"{OUT}/icon-{k}.png")
tw = tech(icon_washery(128)); tw.save(f"{OUT}/tech-coal-washing.png")
tb = tech_brick(); tb.save(f"{OUT}/tech-company-brickwork.png")

# ---------------- entity: washery hr (3x3 tiles, 64 px/tile) ----------------
def entity_washery():
    W,H = 224, 288
    im, d = canvas(W,H)
    ox, oy = 16, 80   # footprint top-left at (16,80) -> 192x192 footprint
    # ground slab
    poly(d,[(ox,oy+40),(ox+192,oy+40),(ox+192,oy+192),(ox,oy+192)],(88,82,74,255))
    # brick building, front face
    poly(d,[(ox+10,oy+70),(ox+182,oy+70),(ox+182,oy+186),(ox+10,oy+186)],BRICK)
    for y in range(oy+80, oy+186, 10):
        d.line(P([(ox+10,y),(ox+182,y)]),fill=(96,50,36,255),width=SS)
        for x in range(ox+10 + (0 if (y//10)%2 else 10), ox+182, 20):
            d.line(P([(x,y),(x,y+10)]),fill=(96,50,36,255),width=SS)
    # windows
    for x in (ox+28, ox+74, ox+120):
        poly(d,[(x,oy+100),(x+30,oy+100),(x+30,oy+140),(x,oy+140)],(28,30,34,255))
        d.arc([x*SS,(oy+86)*SS,(x+30)*SS,(oy+114)*SS],180,360,fill=(60,40,30,255),width=3*SS)
        d.line(P([(x+15,oy+100),(x+15,oy+140)]),fill=(70,60,50,255),width=SS)
    # door
    poly(d,[(ox+156,oy+130),(ox+176,oy+130),(ox+176,oy+186),(ox+156,oy+186)],WOOD)
    # roof
    poly(d,[(ox+2,oy+70),(ox+190,oy+70),(ox+176,oy+30),(ox+16,oy+30)],(64,68,72,255))
    for x in range(ox+24, ox+176, 12): d.line(P([(x,oy+31),(x-6,oy+69)]),fill=(52,55,58,255),width=SS)
    poly(d,[(ox+2,oy+70),(ox+190,oy+70),(ox+190,oy+76),(ox+2,oy+76)],MINIO)
    # jig tank on roof with water
    poly(d,[(ox+40,oy+8),(ox+130,oy+8),(ox+136,oy+44),(ox+34,oy+44)],IRON)
    poly(d,[(ox+44,oy+12),(ox+126,oy+12),(ox+128,oy+24),(ox+42,oy+24)],WATER,(20,60,90,255))
    for x in range(ox+50, ox+124, 12): d.arc([x*SS,(oy+15)*SS,(x+8)*SS,(oy+20)*SS],200,340,fill=(170,215,245,255),width=SS)
    # chimney
    poly(d,[(ox+150,oy-70),(ox+168,oy-70),(ox+170,oy+40),(ox+148,oy+40)],(84,80,78,255))
    for y in range(oy-60, oy+40, 14): d.line(P([(ox+149,y),(ox+169,y)]),fill=(66,62,60,255),width=SS)
    poly(d,[(ox+146,oy-76),(ox+172,oy-76),(ox+172,oy-68),(ox+146,oy-68)],MINIO)
    # coal heap & washed coal at front
    for i,(x,y) in enumerate([(ox+24,oy+176),(ox+36,oy+180),(ox+30,oy+168)]): lump(d,x,y,9,COAL,20+i,False)
    for i,(x,y) in enumerate([(ox+132,oy+178),(ox+144,oy+176)]): lump(d,x,y,8,WASH,30+i)
    im = shadow(im,(10,6),5,120)
    return fin(im,W,H), (ox, oy)

def entity_kiln():
    W,H = 160, 200
    im, d = canvas(W,H); ox, oy = 16, 64   # 2x2 footprint 128x128
    poly(d,[(ox+8,oy+124),(ox+120,oy+124),(ox+98,oy+10),(ox+30,oy+10)],STONE)
    for y in range(oy+20, oy+124, 12):
        t=(y-oy-10)/114; x0=ox+30-22*t; x1=ox+98+22*t
        d.line(P([(x0,y),(x1,y)]),fill=shade(STONE,.75),width=SS)
    poly(d,[(ox+40,oy-30),(ox+88,oy-30),(ox+92,oy+10),(ox+36,oy+10)],shade(STONE,.85))
    poly(d,[(ox+38,oy-36),(ox+90,oy-36),(ox+90,oy-30),(ox+38,oy-30)],MINIO)
    poly(d,[(ox+50,oy+124),(ox+78,oy+124),(ox+78,oy+96),(ox+64,oy+84),(ox+50,oy+96)],(36,18,10,255))
    poly(d,[(ox+54,oy+124),(ox+74,oy+124),(ox+74,oy+100),(ox+64,oy+90),(ox+54,oy+100)],(255,140,40,255),None)
    ell(d,(ox+58,oy+108,ox+70,oy+122),(255,225,130,255),None)
    im = shadow(im,(8,5),4,120)
    return fin(im,W,H)

ew,_ = entity_washery(); ew.save(f"{OUT}/hr-coal-washery.png")
ek = entity_kiln(); ek.save(f"{OUT}/hr-lime-kiln.png")

# ---------------- preview sheet ----------------
sheet = Image.new("RGBA",(1180,560),(22,25,28,255))
sd = ImageDraw.Draw(sheet)
try: font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",15); big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",22)
except: font = big = None
sd.rectangle([0,0,1180,4],fill=MINIO)
sd.text((24,18),"The Old Company · sprites del acto I (v1, dibujados por código)",fill=(233,236,239),font=big)
x=24
for k,v in icons.items():
    sheet.alpha_composite(v.resize((128,128),Image.NEAREST if False else Image.LANCZOS),(x,70)); sd.text((x,204),k,fill=(185,193,201),font=font)
    sheet.alpha_composite(v,(x+32,232)); x+=150
# tile grid under entities
def grid(x0,y0,n):
    for i in range(n+1):
        sd.line([(x0+i*64,y0),(x0+i*64,y0+n*64)],fill=(60,66,72)); sd.line([(x0,y0+i*64),(x0+n*64,y0+i*64)],fill=(60,66,72))
sheet.alpha_composite(tw.resize((160,160),Image.LANCZOS),(24,330)); sd.text((24,494),"tech: coal washing",fill=(185,193,201),font=font)
sheet.alpha_composite(tb.resize((160,160),Image.LANCZOS),(200,330)); sd.text((200,494),"tech: company brickwork",fill=(185,193,201),font=font)
grid(460,350,3); sheet.alpha_composite(ew,(460-16,350-80)); sd.text((460,550-20),"coal washery (3×3)",fill=(185,193,201),font=font)
grid(800,414,2); sheet.alpha_composite(ek,(800-16,414-64)); sd.text((800,550-20),"lime kiln (2×2)",fill=(185,193,201),font=font)
sheet.save(f"{OUT}/hoja-sprites-acto1.png")
print("done")
