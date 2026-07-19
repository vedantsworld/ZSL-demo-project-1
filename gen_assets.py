#!/usr/bin/env python3
# Generates all pixel-art PNG sprites and WAV sounds for "Last of the Pack".
# Pure standard library only (zlib, struct, wave, math). No external deps.
import zlib, struct, wave, math, os, random

ROOT = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(ROOT, "assets")
os.makedirs(ASSETS, exist_ok=True)

# ----------------------------------------------------------------------------
# PNG writer + tiny pixel canvas
# ----------------------------------------------------------------------------
def write_png(path, w, h, grid):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = grid[y][x]
            raw += bytes((r, g, b, a))
    def chunk(typ, data):
        return (struct.pack(">I", len(data)) + typ + data +
                struct.pack(">I", zlib.crc32(typ + data) & 0xffffffff))
    sig = b"\x89PNG\r\n\x1a\n"
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    with open(path, "wb") as f:
        f.write(sig + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b""))

class C:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]
    def px(self, x, y, col):
        x = int(round(x)); y = int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h and col is not None:
            self.g[y][x] = col
    def rect(self, x0, y0, x1, y1, col):
        if x1 < x0: x0, x1 = x1, x0
        if y1 < y0: y0, y1 = y1, y0
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.px(x, y, col)
    def ell(self, cx, cy, rx, ry, col):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                dx = (x - cx) / max(rx, 0.001); dy = (y - cy) / max(ry, 0.001)
                if dx * dx + dy * dy <= 1.0:
                    self.px(x, y, col)
    def save(self, name):
        write_png(os.path.join(ASSETS, name), self.w, self.h, self.g)

# ----------------------------------------------------------------------------
# Palettes (limited, NES-desert vibe)
# ----------------------------------------------------------------------------
def col(r, g, b, a=255): return (r, g, b, a)
DOG = dict(body=col(190,120,55), belly=col(235,210,160), patch=col(55,38,25),
           ear=col(70,48,30), nose=col(25,20,18), eye=col(20,18,16),
           tip=col(240,238,230), paw=col(35,28,22), white=col(235,225,205))
PUP = dict(body=col(215,160,95), belly=col(245,228,190), patch=col(90,64,40),
           ear=col(120,85,55), nose=col(35,28,24), eye=col(20,18,16),
           tip=col(245,242,235), paw=col(70,55,42), white=col(245,235,215))
WOLF = dict(body=col(120,120,128), belly=col(175,175,182), patch=col(60,60,66),
            ear=col(80,80,86), nose=col(20,20,22), eye=col(180,30,30),
            tip=col(230,230,235), paw=col(40,40,44), white=col(200,200,205))
LION = dict(body=col(205,165,95), belly=col(232,208,155), patch=col(178,138,72),
            ear=col(150,110,60), nose=col(45,32,26), eye=col(150,40,20),
            tip=col(120,85,45), paw=col(150,110,60), white=col(235,215,170),
            mane=col(120,78,38), crest=col(150,110,60))
HYENA = dict(body=col(150,135,110), belly=col(190,178,155), patch=col(70,60,50),
             ear=col(112,98,80), nose=col(30,28,25), eye=col(160,60,25),
             tip=col(90,80,65), paw=col(80,70,58), white=col(200,190,170),
             mane=col(90,78,60), crest=col(78,68,54))
GAZELLE = dict(body=col(205,165,105), belly=col(245,240,230), stripe=col(70,52,36),
               horn=col(58,50,45), nose=col(35,28,24), eye=col(20,18,16),
               hoof=col(45,38,32))
IMPALA = dict(body=col(172,108,58), belly=col(240,230,215), stripe=col(72,46,30),
              horn=col(48,40,36), nose=col(32,26,22), eye=col(20,18,16),
              hoof=col(40,34,30))

# ----------------------------------------------------------------------------
# Canine (dog / pup / wolf) — facing right, head at right
# ----------------------------------------------------------------------------
def draw_canine(pal, leg_phase=0, big_ears=False, mane=False, crest=False):
    c = C(36, 28)
    body, belly, patch = pal["body"], pal["belly"], pal["patch"]
    # tail (sweeps up-left) with white tip
    tail = [(7,15),(6,14),(5,13),(4,12),(3,11),(3,10),(2,9)]
    for i,(x,y) in enumerate(tail):
        cc = pal["tip"] if i >= len(tail)-2 else body
        c.px(x,y,cc); c.px(x,y+1,cc)
    # body
    c.ell(16,16,9,5,body)
    c.ell(16,19,7,2,belly)
    if crest:                       # hyena: dark ridge / sloped shoulders
        c.rect(11,11,23,12,pal["crest"])
        c.ell(21,13,4,3,pal["crest"])
    # neck to head
    c.rect(23,11,27,17,body)
    if mane:                        # lion: shaggy mane ring + tail tuft
        c.ell(27,11,6,6,pal["mane"])
        c.ell(2,9,2,2,pal["mane"])
    # head
    c.ell(28,11,4,4,body)
    c.rect(31,11,34,14,body)          # snout
    c.px(34,12,pal["nose"]); c.px(34,13,pal["nose"]); c.px(33,13,pal["nose"])
    # ears (big rounded)
    er = 3 if big_ears else 2
    c.ell(26,5 if big_ears else 6, 2, er, pal["ear"])
    c.ell(29,5 if big_ears else 6, 2, er, pal["ear"])
    c.px(26,6,body); c.px(29,6,body)  # inner ear hint
    # eye
    c.px(29,9,pal["eye"]); c.px(30,9,pal["eye"])
    # mottled patches
    for (x,y,rx,ry) in [(11,14,2,2),(18,17,2,1),(21,13,2,2),(14,13,1,1)]:
        c.ell(x,y,rx,ry,patch)
    c.ell(15,18,2,1,pal["white"])     # white flank spot
    # legs (two visible), animated by phase
    if leg_phase == 0:
        c.rect(23,19,24,25,body); c.px(23,25,pal["paw"]); c.px(24,25,pal["paw"])
        c.rect(9,19,10,25,body);  c.px(9,25,pal["paw"]);  c.px(10,25,pal["paw"])
        c.rect(19,19,20,24,pal["patch"])   # far leg lifted
        c.rect(13,19,14,24,pal["patch"])
    else:
        c.rect(21,19,22,25,body); c.px(21,25,pal["paw"]); c.px(22,25,pal["paw"])
        c.rect(11,19,12,25,body); c.px(11,25,pal["paw"]); c.px(12,25,pal["paw"])
        c.rect(24,19,25,23,pal["patch"])
        c.rect(8,19,9,23,pal["patch"])
    return c

def draw_canine_jump(pal, big_ears=False):
    c = C(36, 28)
    body = pal["body"]
    c.ell(16,15,9,5,body); c.ell(16,17,7,2,pal["belly"])
    c.rect(23,10,27,15,body); c.ell(28,10,4,4,body)
    c.rect(31,10,34,13,body); c.px(34,11,pal["nose"]); c.px(34,12,pal["nose"])
    er = 3 if big_ears else 2
    c.ell(26,4 if big_ears else 5,2,er,pal["ear"]); c.ell(29,4 if big_ears else 5,2,er,pal["ear"])
    c.px(29,8,pal["eye"]); c.px(30,8,pal["eye"])
    for (x,y,rx,ry) in [(11,13,2,2),(18,16,2,1),(21,12,2,2)]:
        c.ell(x,y,rx,ry,pal["patch"])
    # legs tucked
    c.rect(22,19,24,21,body); c.rect(10,19,12,21,body)
    for i,(x,y) in enumerate([(7,14),(6,13),(5,12),(4,11)]):
        cc = pal["tip"] if i>=2 else body
        c.px(x,y,cc); c.px(x,y+1,cc)
    return c

# ----------------------------------------------------------------------------
# Antelopes (gazelle / impala) — facing right, long legs, horns
# ----------------------------------------------------------------------------
def draw_antelope(pal, leg_phase=0, horn_len=5, curved=False):
    c = C(36, 32)
    body, belly = pal["body"], pal["belly"]
    # tail
    c.rect(7,14,8,17,body)
    # body
    c.ell(16,15,8,4,body)
    c.ell(16,17,6,2,belly)
    c.rect(9,17,22,17,pal["stripe"])      # flank stripe
    # neck (slanted up to the right)
    for t in range(0,8):
        c.rect(22+t*0.45, 14-t, 24+t*0.45, 15-t, body)
    # head + snout
    c.ell(27,6,3,2,body)
    c.rect(29,6,32,7,body)
    c.px(32,7,pal["nose"])
    c.px(28,5,pal["eye"])
    # ear
    c.ell(25,4,1,2,body)
    # horns (two, swept back; impala's curve)
    for i in range(horn_len):
        bend = int(i*i*0.18) if curved else int(i*0.3)
        c.px(27-bend, 3-i, pal["horn"])
        c.px(25-bend, 3-i, pal["horn"])
    # long thin legs
    if leg_phase == 0:
        c.rect(22,18,23,29,body); c.rect(22,29,23,30,pal["hoof"])
        c.rect(10,18,11,29,body); c.rect(10,29,11,30,pal["hoof"])
        c.rect(19,18,20,28,pal["stripe"])
        c.rect(13,18,14,28,pal["stripe"])
    else:
        c.rect(20,18,21,29,body); c.rect(20,29,21,30,pal["hoof"])
        c.rect(12,18,13,29,body); c.rect(12,29,13,30,pal["hoof"])
        c.rect(23,18,24,27,pal["stripe"])
        c.rect(9,18,10,27,pal["stripe"])
    return c

# ----------------------------------------------------------------------------
# Bushfire wall + poacher's snare
# ----------------------------------------------------------------------------
def draw_fire(frame=0):
    c = C(20, 36)
    r=col(200,50,30); o=col(240,140,40); y=col(255,225,120); dk=col(120,25,15)
    off = 0 if frame == 0 else 1
    c.ell(10,30,9,6,r)
    c.ell(10,32,8,4,dk)
    c.ell(9+off,23,6,8,r)
    c.ell(10-off,20,4,7,o)
    c.ell(10,17+off,2,5,y)
    c.ell(6+off,26,3,5,o)
    c.ell(14-off,25,3,5,o)
    c.ell(10,10+off*2,2,3,o)
    c.px(10,6+off,y)
    return c

def draw_trap():
    c = C(16, 10)
    wire=col(170,170,180); dark=col(90,90,100); peg=col(110,80,50)
    for a in range(0, 360, 8):
        x = 7 + math.cos(math.radians(a)) * 6
        y = 6 + math.sin(math.radians(a)) * 3
        c.px(x, y, wire)
    c.rect(13,2,14,7,peg)
    c.rect(9,3,12,3,dark)
    return c

# ----------------------------------------------------------------------------
# Rat / prey
# ----------------------------------------------------------------------------
def draw_rat(leg_phase=0):
    c = C(20, 12)
    gray=col(120,118,120); dark=col(72,70,74); pink=col(205,140,140); eye=col(15,15,15)
    # tail
    for i,(x,y) in enumerate([(2,8),(1,7),(0,6)]): c.px(x,y,pink)
    c.ell(9,7,6,3,gray)              # body
    c.ell(15,6,3,3,gray)            # head
    c.px(18,6,pink); c.px(18,7,pink) # nose
    c.ell(13,3,2,2,dark)            # ear
    c.px(16,5,eye)
    c.ell(8,8,3,1,dark)            # back shade
    if leg_phase==0:
        c.px(6,10,dark); c.px(13,10,dark)
    else:
        c.px(8,10,dark); c.px(11,10,dark)
    return c

# ----------------------------------------------------------------------------
# Human hunter with rifle (facing left toward player)
# ----------------------------------------------------------------------------
def draw_human(pose=0):
    c = C(20, 30)
    skin=col(214,170,128); shirt=col(96,110,84); pants=col(74,70,80)
    boot=col(45,40,38); hat=col(120,100,70); gun=col(44,44,50); eye=col(20,20,20)
    # hat
    c.rect(6,1,13,2,hat); c.rect(7,3,12,4,hat)
    c.ell(9,7,3,3,skin)           # head
    c.px(7,7,eye)                 # eye (facing left)
    c.rect(7,10,12,20,shirt)      # torso
    c.rect(7,20,9,27,pants); c.rect(10,20,12,27,pants) # legs
    c.rect(7,27,9,28,boot); c.rect(10,27,12,28,boot)
    # arms holding rifle pointing left
    c.rect(4,12,8,13,skin)        # front arm forward
    c.rect(11,12,13,17,shirt)     # back arm
    # rifle
    c.rect(0,12,9,13,gun)         # barrel to the left
    c.rect(8,11,11,15,gun)        # stock
    if pose==1:                   # muzzle flash
        c.px(0,11,col(255,240,160)); c.rect(-1,12,0,13,col(255,220,90))
        c.px(1,12,col(255,255,200))
    return c

# ----------------------------------------------------------------------------
# Props
# ----------------------------------------------------------------------------
def draw_cactus():
    c=C(16,26); g=col(70,120,66); gd=col(50,92,50); fl=col(210,120,150)
    c.rect(6,4,9,25,g); c.rect(6,4,7,25,gd)
    c.rect(2,10,5,11,g); c.rect(2,7,3,11,g)      # left arm
    c.rect(10,13,13,14,g); c.rect(12,9,13,14,g)  # right arm
    c.px(7,3,fl); c.px(8,3,fl)
    for y in range(6,24,3): c.px(8,y,gd)
    return c

def draw_rock():
    c=C(16,10); r=col(150,132,108); rd=col(112,96,78); rl=col(180,164,140)
    c.ell(8,7,7,3,r); c.ell(8,6,6,2,rl); c.ell(9,8,5,2,rd)
    return c

def draw_bush():
    c=C(14,8); g=col(150,140,90); gd=col(120,112,70)
    c.ell(4,6,3,2,g); c.ell(9,6,4,2,g); c.ell(6,5,2,2,gd)
    return c

def draw_meat():
    c=C(10,8); m=col(170,60,55); md=col(120,36,34); b=col(230,225,210)
    c.ell(5,4,4,3,m); c.ell(4,3,2,2,col(200,90,84)); c.rect(8,3,9,5,b)
    return c

def draw_carcass():
    c=C(22,10); r=col(150,100,60); rd=col(90,60,36); b=col(210,205,190)
    c.ell(10,7,9,3,r); c.ell(10,7,8,2,rd)
    for x in range(4,17,2): c.px(x,5,b)   # ribs
    return c

def draw_heart(full=True):
    c=C(9,8)
    r=col(210,50,50) if full else col(70,40,40)
    hi=col(240,120,120) if full else col(90,55,55)
    pts=["..xx.xx..",".xxxxxxx.","xxxxxxxxx","xxxxxxxxx",".xxxxxxx.","..xxxxx..","...xxx...","....x...."]
    for y,row in enumerate(pts):
        for x,ch in enumerate(row):
            if ch=='x': c.px(x,y,r)
    c.px(2,1,hi); c.px(3,1,hi)
    return c

def draw_bullet():
    c=C(6,3); y=col(255,225,120); o=col(220,150,40)
    c.rect(0,1,4,1,y); c.px(5,1,o); c.px(0,0,o); c.px(0,2,o)
    return c

def draw_sun():
    c=C(28,28); y=col(255,236,170); yo=col(255,210,120)
    c.ell(14,14,10,10,yo); c.ell(14,14,8,8,y)
    return c

def draw_bird():
    c=C(12,6); k=col(40,36,40)
    for x,y in [(0,2),(1,1),(2,0),(3,1),(4,2),(6,2),(7,1),(8,0),(9,1),(10,2)]:
        c.px(x,y,k)
    return c

def draw_title_dog():
    # bigger hero portrait for the title screen
    c=draw_canine(DOG,0,True)
    return c

# ----------------------------------------------------------------------------
# Generate all sprites
# ----------------------------------------------------------------------------
def gen_sprites():
    draw_canine(PUP,0,True).save("dog_pup_0.png")
    draw_canine(PUP,1,True).save("dog_pup_1.png")
    draw_canine_jump(PUP,True).save("dog_pup_jump.png")
    draw_canine(DOG,0,False).save("dog_adult_0.png")
    draw_canine(DOG,1,False).save("dog_adult_1.png")
    draw_canine_jump(DOG,False).save("dog_adult_jump.png")
    draw_canine(WOLF,0,False).save("wolf_0.png")
    draw_canine(WOLF,1,False).save("wolf_1.png")
    draw_canine(LION,0,False,True,False).save("lion_0.png")
    draw_canine(LION,1,False,True,False).save("lion_1.png")
    draw_canine(HYENA,0,True,False,True).save("hyena_0.png")
    draw_canine(HYENA,1,True,False,True).save("hyena_1.png")
    draw_antelope(GAZELLE,0,5,False).save("gazelle_0.png")
    draw_antelope(GAZELLE,1,5,False).save("gazelle_1.png")
    draw_antelope(IMPALA,0,7,True).save("impala_0.png")
    draw_antelope(IMPALA,1,7,True).save("impala_1.png")
    draw_fire(0).save("fire_0.png"); draw_fire(1).save("fire_1.png")
    draw_trap().save("trap.png")
    # friendly pack members (tinted dogs)
    for i,tint in enumerate([(0,0,0),(20,-10,0),(-15,10,10)]):
        pal=dict(DOG)
        r,g,b,a=DOG["body"]; pal["body"]=col(max(0,min(255,r+tint[0])),max(0,min(255,g+tint[1])),max(0,min(255,b+tint[2])))
        draw_canine(pal,i%2,False).save("packdog_%d.png"%i)
    draw_rat(0).save("rat_0.png"); draw_rat(1).save("rat_1.png")
    draw_human(0).save("human_0.png"); draw_human(1).save("human_shoot.png")
    draw_cactus().save("cactus.png"); draw_rock().save("rock.png")
    draw_bush().save("bush.png"); draw_meat().save("meat.png")
    draw_carcass().save("carcass.png")
    draw_heart(True).save("heart_full.png"); draw_heart(False).save("heart_empty.png")
    draw_bullet().save("bullet.png"); draw_sun().save("sun.png")
    draw_bird().save("bird.png")
    print("sprites done")

# ----------------------------------------------------------------------------
# Sound synthesis (16-bit PCM WAV, mono)
# ----------------------------------------------------------------------------
SR = 22050
def save_wav(name, samples):
    path=os.path.join(ASSETS,name)
    with wave.open(path,"w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        frames=bytearray()
        for s in samples:
            v=int(max(-1.0,min(1.0,s))*32000)
            frames+=struct.pack("<h",v)
        w.writeframes(bytes(frames))

def env(i,n,a=0.01,d=0.2):
    t=i/SR; total=n/SR
    if t<a: return t/a
    return max(0.0,1.0-(t-a)/max(d,0.001))

def gunshot():
    n=int(SR*0.35); out=[]
    for i in range(n):
        e=math.exp(-i/(SR*0.06))
        noise=(random.random()*2-1)
        thump=math.sin(2*math.pi*70*i/SR)*math.exp(-i/(SR*0.05))
        out.append((noise*0.8+thump*0.6)*e)
    return out

def bite():
    n=int(SR*0.12); out=[]
    for i in range(n):
        e=math.exp(-i/(SR*0.03))
        f=600-i/n*400
        out.append((math.sin(2*math.pi*f*i/SR)*0.5+(random.random()*2-1)*0.4)*e)
    return out

def eat():
    out=[]
    for f in (300,220):
        n=int(SR*0.08)
        for i in range(n):
            e=math.exp(-i/(SR*0.03))
            out.append(math.sin(2*math.pi*f*i/SR)*0.5*e)
    return out

def yelp():
    n=int(SR*0.35); out=[]
    for i in range(n):
        t=i/n
        f=500+math.sin(t*math.pi)*500     # rise then fall
        e=math.sin(t*math.pi)*math.exp(-((t-0.5)**2)*4)
        out.append(math.sin(2*math.pi*f*i/SR)*0.5*e)
    return out

def death():
    n=int(SR*0.9); out=[]
    for i in range(n):
        t=i/n; f=400-t*320
        e=(1-t)
        out.append((math.sin(2*math.pi*f*i/SR)*0.4+math.sin(2*math.pi*f*0.5*i/SR)*0.2)*e)
    return out

def win():
    out=[]
    for f in (330,440,550,660,880):
        n=int(SR*0.16)
        for i in range(n):
            e=math.exp(-i/(SR*0.12))
            out.append((math.sin(2*math.pi*f*i/SR)*0.4+math.sin(2*math.pi*f*2*i/SR)*0.1)*e)
    return out

def wind():
    n=int(SR*3.0); out=[]; prev=0.0
    for i in range(n):
        white=random.random()*2-1
        prev=prev*0.96+white*0.04       # low-pass -> wind
        amp=0.28+0.14*math.sin(2*math.pi*i/n)  # slow swell, loops
        out.append(prev*amp*3.0)
    return out

def heartbeat():
    out=[]
    for delay,f in ((0,60),(0.18,55)):
        n=int(SR*0.12)
        for i in range(n):
            e=math.exp(-i/(SR*0.05))
            out.append(math.sin(2*math.pi*f*i/SR)*0.7*e)
        for _ in range(int(SR*0.05)): out.append(0.0)
    return out

def step():
    n=int(SR*0.05); out=[]
    for i in range(n):
        e=math.exp(-i/(SR*0.02))
        out.append((random.random()*2-1)*0.25*e)
    return out

def growl():
    n=int(SR*0.5); out=[]
    for i in range(n):
        f=90+math.sin(i/SR*40)*20
        e=min(1.0,i/(SR*0.05))*max(0.0,1-i/n)
        out.append((math.sin(2*math.pi*f*i/SR)*0.5+(random.random()*2-1)*0.15)*e)
    return out

def blip():
    n=int(SR*0.08); out=[]
    for i in range(n):
        e=math.exp(-i/(SR*0.04))
        out.append(math.sin(2*math.pi*880*i/SR)*0.35*e)
    return out

def gen_sounds():
    random.seed(7)
    save_wav("gunshot.wav",gunshot())
    save_wav("bite.wav",bite())
    save_wav("eat.wav",eat())
    save_wav("yelp.wav",yelp())
    save_wav("death.wav",death())
    save_wav("win.wav",win())
    save_wav("wind.wav",wind())
    save_wav("heartbeat.wav",heartbeat())
    save_wav("step.wav",step())
    save_wav("growl.wav",growl())
    save_wav("blip.wav",blip())
    print("sounds done")

if __name__=="__main__":
    random.seed(3)
    gen_sprites()
    gen_sounds()
    print("ALL ASSETS GENERATED in", ASSETS)
