"""Draw Liangshan Marsh in world coordinates. Requires numpy, Pillow, skia-python."""
from pathlib import Path
from math import sin, cos, pi, tau, hypot
from random import Random
import re
import numpy as np
from PIL import Image, ImageFilter
import skia as sk

HERE = Path(__file__).resolve().parent
ARCHIVE = HERE.parents[2] / ".work/legacy-terrain"
CFG = (HERE.parent / "test/terrain_v015.gd").read_text(encoding="utf8")
ROWS = re.findall(r'"([.T~]+)"', CFG)
UNIT = int(re.search(r'CELL_SIZE: int = (\d+)', CFG)[1])
W, H = len(ROWS[0])*UNIT, len(ROWS)*UNIT
SPAWN = (33, 31)
assert (W, H, UNIT) == (4096, 4096, 64) and all(len(row)==64 for row in ROWS)
cells = np.array([list(row) for row in ROWS])
grass = cells == "."
seen = {SPAWN}
queue = [SPAWN]
for x,y in queue:
    for v in ((x-1,y),(x+1,y),(x,y+1),(x,y-1)):
        if grass[v[1],v[0]] and v not in seen:
            seen.add(v)
            queue.append(v)
assert len(seen) == grass.sum() and not grass[[0,-1]].any() and not grass[:,[0,-1]].any()
assert grass[29:34,31:36].all()
print({c: int((cells == c).sum()) for c in ".T~"}, flush=True)
rng = Random(3816)
u, pick, rnd = rng.uniform, rng.choice, rng.random
ss = 2
surface = sk.Surface(W*ss, H*ss)
cv = surface.getCanvas()
cv.scale(ss, ss)


def rgb(h):
    return tuple(bytes.fromhex(h)) if isinstance(h,str) else h


def mix(a,b,t):
    return tuple(round(x*(1-t)+y*t) for x,y in zip(rgb(a),rgb(b)))


def color(h,a=1):
    return sk.Color(*rgb(h), round(255*a))


def paint(h,a=1,w=0):
    p = sk.Paint(AntiAlias=True)
    if isinstance(h,sk.Shader):
        p.setShader(h)
        p.setAlphaf(a)
    else:
        p.setColor(color(h,a))
    if w:
        p.setStyle(sk.Paint.kStroke_Style)
        p.setStrokeWidth(w)
        p.setStrokeCap(sk.Paint.kRound_Cap)
        p.setStrokeJoin(sk.Paint.kRound_Join)
    return p


def grad(x,y,dx,dy,*colors):
    return sk.GradientShader.MakeLinear([(x,y),(x+dx,y+dy)], [color(h) for h in colors])


def oval(x,y,rx,ry,h,a=1,w=0):
    cv.drawOval(sk.Rect.MakeLTRB(x-rx,y-ry,x+rx,y+ry),paint(h,a,w))


def glow(x,y,rx,ry,h,a):
    cv.save()
    cv.translate(x,y)
    cv.scale(rx,ry)
    glow_shader = sk.GradientShader.MakeRadial((0,0),1,[color(h,a),color(h,a*.56),color(h,0)],[0,.55,1])
    oval(0,0,1,1,glow_shader)
    cv.restore()


def path(p,h,a=1,w=0):
    cv.drawPath(p,paint(h,a,w))


def polygon(points,h,a=1,w=0):
    path(sk.Path().addPoly(points,True),h,a,w)


def arc(x,y,m,n,end,b,h,a=1,w=1):
    path(sk.Path().moveTo(x,y).quadTo(m,n,end,b),h,a,w)


def petal(x,y,dx,dy,width,h,a=1,bend=0):
    length = hypot(dx,dy)
    sx,sy = -dy/length,dx/length
    mx,my = x+.58*dx,y+.58*dy
    path(sk.Path().moveTo(x,y).quadTo(mx+sx*(width+bend),my+sy*(width+bend),x+dx,y+dy)
         .quadTo(mx+sx*(bend-width),my+sy*(bend-width),x,y),h,a)


def dfield(mask):
    # Smooth the mask before the distance transform so each shore has a rounded silhouette.
    expanded = mask.repeat(16,0).repeat(16,1)
    inside = np.asarray(Image.fromarray(np.uint8(expanded)*255).filter(ImageFilter.GaussianBlur(6))) >= 128
    edge = (inside != np.roll(inside,1,0)) | (inside != np.roll(inside,1,1))
    # Distances saturate beyond the last water gradient stop.
    radius = 96
    field = np.full((len(edge)+2*radius,len(edge[0])+2*radius),radius,dtype='f')
    axis = np.arange(-radius,radius+1,dtype='f')
    disc = np.hypot(axis[:,None],axis[None,:])
    for y,x in zip(*np.where(edge)):
        patch = field[y:y+len(axis),x:x+len(axis)]
        np.minimum(patch,disc,out=patch)
    sdf = field[radius:-radius,radius:-radius]*np.where(inside,1.,-1.)
    # Keep the subpixel distance until the final sample, especially on the foam lines.
    weights = np.exp(-.5*(np.arange(-12,13)/4.)**2)
    for axis in (0,1):
        padded = np.pad(sdf,((12,12),(0,0)) if axis == 0 else ((0,0),(12,12)), mode="edge")
        sdf = np.apply_along_axis(lambda v: np.convolve(v,weights/weights.sum(),'valid'),axis,padded)
    return np.asarray(Image.fromarray(np.float32(sdf*4)).resize((W,H),Image.Resampling.BICUBIC))


def clip(v):
    return np.clip(v,0,1)


def ground():
    forest, lake = dfield(cells=='T'), dfield(cells=='~')
    image = np.empty((H,W,3),np.uint8)
    wood = np.zeros((H,W),np.float32)
    water = np.zeros_like(wood)
    x = np.arange(W,dtype='f')[None,:] + .5
    s = np.sin
    for top in range(0,H,128):
        y = np.arange(top,top+128,dtype='f')[:,None] + .5
        def sample(field):
            return field[top:top+128]
        d = sample(lake) + 6*s(x/35+y/31) + 4*s(y/21-x/23) + 2*s(y/8+x/10) + .85*s(y/4-x/5)
        f = sample(forest) + 7*s(x/21-y/28) + 3*s(y/11+x/8)
        wood[top:top+128], water[top:top+128] = f,d

        # Broad sweeps of sunlight, then small, wind-combed fields of colour.
        wash = .28*s(x/182+y/155) + .24*s(x/98-y/77) + .17*s(y/113+x/61) + .1*s(x/41-y/24)
        fleck = s(y/15+x/29+2*s(x/54))+s(y/9-x/24)+.6*s(y/6+x/17)+.4*s(x/9-y/4)
        light = clip(.52+wash*.58 + fleck*.038 + .11*(fleck>1.15) - .055*(fleck<-.88))
        light += .15*np.exp(-((x-1550)/400)**2 - ((y-2010)/310)**2)
        canvas = np.empty((128,W,3),np.float32)
        canvas[:] = rgb("76ba78")

        def layer(c,weight):
            weight = clip(weight)[:,:,None]
            canvas[:] += weight*(np.array(rgb(c),dtype='f')-canvas)

        layer('d7e986', light)
        layer('ffef9b', .32*clip((wash+fleck*.04)*1.9-.26))
        layer('419977', .33*clip((d+120)/112))
        layer('176354', .46*clip((f+156)/140))
        layer('164e45', .6*clip((f+60)/67))
        layer('153f3d', clip((f+8)/52))

        # Fine grass-only board seams.
        grid = (x%UNIT<1) | (y%UNIT<1)
        layer("387953", grid*.16)
        layer("fffcc3", (((x-1)%UNIT<1) | ((y-1)%UNIT<1))*.17)
        # Shaded turf edge above a thin exposed sandstone ledge.
        lip = d+8+1.7*s(y/11+x/12)
        layer("74b55b",clip((lip+17)/17)*.65)
        layer("d2e886",lip+2)
        layer("719f4e",lip-.8)
        layer("846741",lip-3.4)
        layer("ebc77d",lip-5.5)
        layer("be995f",lip-9-.9*fleck)
        layer("ffe4a0",d-4)
        layer("fff4bc",d-8)
        layer("b3e8b6",d-11)
        layer("78d9ba",(d-9)/32)
        layer("3dc1b5",(d-32-wash*23-fleck*2)/66)
        layer("229fab",(d-80-wash*36)/100)
        layer("167993",(d-128-wash*45)/222)
        layer("115e77",clip((f+68)/85)*clip(d/14)*.78)
        lane = s(x/87+y/21+.7*s(x/42))+s(y/9-x/99) + .72*s(y/5+x/46)
        layer("a1f5ce",clip((d-12)/60)*clip((lane-1.34)*.23)*.56)
        layer("136984",clip((d-22)/80)*clip((-lane-1.42)*.21)*.5)
        for value,breadth,alpha in [(16,1.4,.85),(25,1.15,.82),(53,1.05,.58),(66,.92,.44)]:
            stripe = d-value-(value/15)*s(y/24+x/11)
            layer("f5ffdd", clip(breadth+.6-abs(stripe))*clip(fleck*.44+wash+.51)*alpha)
        image[top:top+128] = np.uint8(clip(canvas/255)*255+.5)
    # The raster base is sampled smoothly under the supersampled vector details.
    rgba = np.asarray(Image.fromarray(image).convert('RGBA'))
    cv.drawImage(sk.Image.fromarray(rgba,colorType=sk.ColorType.kRGBA_8888_ColorType),0,0,sk.SamplingOptions(sk.FilterMode.kLinear))
    return wood,water


def stone(x,y,r,wet=False):
    h = r*u(.55,1.08)
    oval(x+r*.22,y+h*.4,r*1.19,h*.41,'194645',.32)
    if wet:
        oval(x,y+h*.41,r*1.54,h*.56,'e6ffdd',.75,1)
    dark, mid, light, rim = pick([
        ('506866','859790','b9c1a7','e1dfba'),
        ('526a6b','77918e','a4b4a4','dce0c3'),
        ('47625d','7c9083','a2ad86','d7db9f')])
    def pt(a,b):
        return (x+a*r,y+h*b)
    A,B,C,D,E,F,G,I = pt(-1,.15),pt(-.83,-.55),pt(-.36,-.9),pt(.47,-.84),pt(.93,-.27),pt(.96,.19),pt(.41,.48),pt(-.56,.46)
    J,K,L = pt(u(-.65,-.33),-.22),pt(u(.13,.51),-.16),pt(.14,.36)
    polygon([A,B,C,D,E,F,G,I],dark)
    polygon([A,B,C,D,K,L,I],mid)
    polygon([A,B,C,D,J],light)
    polygon([J,D,pt(.77,-.51),K],mix(mid,light,.6))
    polygon([B,C,D,pt(-.31,-.77)],rim)
    if r > 9:
        polygon([K,pt(.34,-.38),pt(.42,-.49),pt(.33,-.29)],dark,.8)
        for _ in range(5):
            a,b=pt(u(-.68,-.17),u(-.52,.17))
            oval(a,b,u(.6,1.5),.65,rim,.64)


def tuft(x,y,r,colors=('40894e','75ac4e','e1ec79'),a=.94,n=5):
    oval(x,y,r*.68,r*.15,'2e7951',.23*a)
    for i in range(n):
        side = i/(n-1)-.5
        dx,dy = (side*u(.66,1.39)+.12)*r,-r*u(.6,1.17)*(1-abs(side)*.68)
        start = x+side*.55*r
        petal(start,y,dx,dy,u(.1,.24)*r,colors[i%2],a,-dx*.31)
        if i%2:
            petal(start,y,dx,dy,.07*r,colors[2],a,-dx*.38)


def blossoms(x,y,r,h):
    for i in range(5):
        t=i*tau/5+.3
        petal(x,y,r*cos(t),r*.9*sin(t),r*.5,h)
    oval(x-.25,y-.23,r*.34,r*.3,'ffb329')


def meadow():
    # Little groups of grasses and flat, brush-shaped highlights follow the breeze.
    for _ in range(16560):
        x,y = u(0,W),u(0,H)
        if wood[int(y),int(x)] > 0 or water[int(y),int(x)] > -12:
            continue
        r=u(2.2,11)
        h = pick(['5eaa55','f5f895','edf694','6cad50'])
        petal(x,y,r*1.45,u(-2,.5),r*u(.19,.53),h,u(.23,.5),-r*.11)
        if rnd()<.4:
            petal(x-2,y-2,r*.63,-1.4,r*.22,h,.44)
    for _ in range(3400):
        x,y = u(0,W),u(0,H)
        if wood[int(y),int(x)]>8 or water[int(y),int(x)]>-12:
            continue
        scale=u(.6,1.18)
        tuft(x,y,scale*u(5,12),a=u(.5,.97),n=pick([3,3,5]))
        if rnd()<.5:
            tuft(x+10,y+2,scale*5,a=.75,n=3)
    for _ in range(950):
        x,y = u(0,W),u(0,H)
        if wood[int(y),int(x)]>6 or water[int(y),int(x)]>-36 or hypot(x-(SPAWN[0]+.5)*UNIT,y-(SPAWN[1]+.5)*UNIT)<84:
            continue
        if rnd()<.35:
            for _ in range(rng.randint(2,5)):
                stone(x+u(-13,13),y+u(-5,5),u(1.7,5.4))
            continue
        tone = pick(['fffbdf','fffef7','ffdc55','fff29e','fffcda','ffbc94','eae0ff'])
        for _ in range(rng.randint(2,6)):
            ax,ay = x+u(-19,19),y+u(-11,11)
            r=u(1.7,4.6)
            tuft(ax,ay+r*1.45,2*r,a=.91,n=3)
            blossoms(ax,ay,r,tone)
        for _ in range(7):
            oval(x+u(-32,32),y+u(-19,19),u(.68,1.76),1.21,tone,.83)


def pad(x,y,r,bloom):
    oval(x+1,y+3,r,r*.58,'185661',.65)
    oval(x,y+1,r*1.34,r*.69,'efffcc',.6,.86)
    angle = u(-140,120)
    p = sk.Path().moveTo(x,y).arcTo(sk.Rect.MakeLTRB(x-r,y-r*.58,x+r,y+r*.58),angle,334,False).close()
    path(p,'236b58',1,2.1)
    path(p,grad(x-r*.73,y-r*.49,r,1.25*r,pick(['c5e96b','a2e17d','9be397']),'52ad6d','389677'))
    for t in range(15,330,47):
        arc(x,y,x+.42*r*cos((angle+t)*pi/180),y+.2*r*sin((angle+t)*pi/180),x+.76*r*cos((angle+t)*pi/180),y+.43*r*sin((angle+t)*pi/180),'dcff95',.47,.72)
    arc(x-r*.83,y-r*.29,x-r*.46,y-r*.65,x+.03*r,y-r*.53,'edffac',.88,1.25)
    if bloom:
        oval(x,y,r*.59,r*.24,'267359',.6)
        for i in range(3):
            for j in [-2,2,-1,1,0]:
                a = j*.64
                height = (.99-.23*i)*r
                tip = height*sin(a),-height*cos(a)-.12*r
                petal(x,y,*tip,.39*height,grad(x,y,*tip,['dd5383','f77d98','ffb087'][i],'fff8ee'))
        oval(x,y-.25*r,r*.155,r*.11,'ffe66f')


def lake_life():
    for _ in range(7900):
        x,y = u(2200,W),u(750,3500)
        d = water[int(y),int(x)]
        if d<14:
            continue
        r = u(6,32) if d>42 else u(3,12)
        tint=pick(['afffdc','d1ffde','f6ffdc','1e8497'])
        petal(x-r,y,r*1.9,-1,u(.8,2.9),tint,u(.27,.68),u(-3,3))
        if rnd()<.33:
            petal(x+r*.26,y+4,r*.96,-.6,1.22,'f6ffdf',.78)
        if rnd()<.107:
            r=u(2,6)
            glow(x,y,3*r,2*r,'fffcd3',.36)
            polygon([(x,y-r),(x+.22*r,y-.21*r),(x+1.4*r,y),(x+.21*r,y+.21*r),(x,y+r),(x-.22*r,y+.21*r),(x-1.4*r,y),(x-.21*r,y-.21*r)],'fffde0')
    points = [(x,y) for x,y in [(rng.randrange(2240,W-128),rng.randrange(860,3420)) for _ in range(3200)]
              if 62<water[y,x]<158 and wood[y,x]<-80]
    groups = [(2760,1804),(2550,2119),(2820,2292)]
    for x,y in points:
        if all(hypot(x-a,(y-b)*1.3)>263 for a,b in groups):
            groups.append((x,y))
    for cluster,(x,y) in enumerate(groups):
        if water[y,x]<55:
            continue
        pads = [(x,y,u(13,20),cluster%3 != 2)]
        for _ in range(18):
            ax,ay = rng.randrange(x-61,x+62),rng.randrange(y-33,y+34)
            r=u(5,14)
            if water[ay,ax]>34 and all(hypot(ax-a,(ay-b)*1.55)>r+c*.87 for a,b,c,_ in pads):
                pads.append((ax,ay,r,False))
        for args in sorted(pads,key=lambda p:p[1]):
            pad(*args)

        if cluster%3 == 1:
            arc(x+21,y+3,x+20,y-6,x+24,y-22,'478657',1,1.65)
            petal(x+24,y-16,-1,-15,8,grad(x+24,y-16,-1,-15,'f9968d','fff1e9','eb7386'))
            petal(x+24,y-15,4,-11,4,'fc92a4')
            petal(x+24,y-15,-5,-10,3,'ffbfd3')
            oval(x+21,y+3,8,2,'fff9c9',.7,.8)
    coords = np.argwhere((abs(water-4)<1.4)&(wood<3))
    for _ in range(390):
        y,x=map(int,pick(coords))
        stone(x,y+u(-3,4),u(1.7,5.1),False)
    rng.seed(1912)
    for _ in range(126):
        y,x=map(int,pick(coords))
        k = u(.5,1.25)
        if rnd()<.59:
            for i in range(4):
                stone(x+u(-13,13),y+4*i,k*u(5,16),True)
        else:
            for i in range(rng.randint(3,6)):
                a,b = x+u(-17,17),y+u(-10,9)
                oval(a,b,13,3,'f2ffec',.76,.78)
                tuft(a,b,u(19,37)*k,('257758','58a343','cee96d'),n=8)
                if rnd()<.53:
                    h = u(32,49)*k
                    arc(a,b,a+1,b-h*.68,a+7,b-h,'6c7836',.95,1.5)
                    arc(a+5,b-h*.84,a+6,b-h*.94,a+8,b-h,'ad5d2b',1,3.65)
                    arc(a+4,b-h*.85,a+5,b-h*.94,a+7,b-h,'f6c260',1,1.24)


PALETTES = [
    ('123f42','196153','278360','5ba749','aace51','e1eb7c'),
    ('113f40','185f58','278667','45ae77','89d571','d1ec86'),
    ('103b41','125257','1c7663','369869','6dbd68','badd73'),
    ('174840','2e7050','539747','83b943','ccd952','f5f098'),
    ('143e40','216351','388650','60ae57','9ace55','e3eb84'),
    ('103e46','104f53','16675f','23866b','52af72','97d26e'),
]


def lobe(x,y,r,hh,n,rot):
    # A scalloped outline built from quadratic arcs of unequal lengths.
    angles = [(i+u(-.24,.24))*tau/n+rot for i in range(n)]
    pts = [(x+r*cos(t)*u(.72,.95),y+hh*sin(t)*u(.78,1)) for t in angles]
    p = sk.Path().moveTo(*pts[0])
    for i in range(n):
        t = (angles[i]+angles[(i+1)%n]+(tau if i==n-1 else 0))/2
        p.quadTo(x+r*cos(t)*u(1.14,1.37),y+hh*sin(t)*u(1.18,1.47),*pts[(i+1)%n])
    return p.close()


def puff(x,y,r,pal,level):
    c0,c1,c2,c3 = pal[level:level+4]
    hh = r*u(.66,.84)
    base = lobe(x,y,r,hh,rng.randint(8,12),u(0,pi))
    path(base,c0,.62,r*.094)
    path(base,grad(x-r*.16,y-hh*.41,.48*r,1.5*hh,c2,c1,c0))
    cap = lobe(x-.08*r,y-.22*hh,r*.9,hh*.77,rng.randint(7,10),u(0,pi))
    path(cap,grad(x-r*.35,y-hh,r*.58,hh*1.28,c3,c2,mix(c1,c2,.46)))
    # Bright leaves catch light on the upper left. Dark pairs break the lower silhouette.
    for i in range(8):
        t=u(2.94,5.28) if i<5 else u(.36,2.71)
        dist=u(.3,.89)
        a,b=x+cos(t)*r*dist,y+sin(t)*hh*dist
        scale=u(.11,.25)*r
        tint = c3 if i<5 else c1
        petal(a,b,-scale,-scale*.59,.53*scale,tint,.81)
        petal(a,b,scale*.87,-scale*.94,.41*scale,tint,.85)
    for _ in range(3):
        t=u(3.22,5.5)
        oval(x+r*cos(t)*.81,y+hh*sin(t)*.89,r*u(.061,.154),r*.059,c3,.88)


def tree(x,y,r,pal,pine):
    # Root flare and several open forks visible under the crown.
    root = y+.85*r
    trunk = x+u(-.18,.18)*r
    oval(x+2,root,r*.56,r*.126,'133d39',.51)
    for k in [-.64,.71,-.26,.22]:
        arc(x,root-3,trunk,root-.38*r,x+r*k,root-.89*r,'254438',1,r*.089)
        arc(x-1,root-3,trunk-2,root-.37*r,x+r*k,root-.89*r,'976444',1,r*.042)
    polygon([(x-.3*r,root+r*.084),(x-r*.11,root-.2*r),(trunk-r*.075,y-.45*r),
             (trunk+r*.088,y-.45*r),(x+.126*r,root-r*.16),(x+.24*r,root+r*.053),
             (x+.078*r,root),(x-.045*r,root+.13*r),(x-r*.076,root)],'493f32')
    polygon([(x-.21*r,root),(x-.1*r,root-.2*r),(trunk-r*.064,y-.21*r),(x+.024*r,root-.17*r)],'99673d')
    if pine:
        for k in range(3):
            yy = y-.42*k*r+.12*r
            for side in [-1,1]:
                puff(x+side*(.44-.11*k)*r,yy+u(-.13,.13)*r,r*(.55-k*.095),pal,k//2)
            puff(x+u(-.16,.16)*r,yy-.17*r,r*(.56-k*.13),pal,1)
        puff(x,y-r*1.17,r*.37,pal,2)
        return
    oval(x+r*.04,y-r*.21,r*.84,r*.81,pal[0])
    phase = u(.11,.53)
    for i in range(7):
        t=phase+tau*i/7
        ax,ay=x+r*cos(t)*.64,y-r*.17+r*.55*sin(t)
        puff(ax,ay,r*u(.35,.51),pal,0 if sin(t)+cos(t)>.21 else 1)
    for i in range(4):
        t=phase+tau*i/4
        puff(x+r*cos(t)*.37,y+r*.31*sin(t)-r*.27,r*u(.42,.56),pal,1 if sin(t)+cos(t)>-.11 else 2)
    puff(x-r*.13,y-r*.47,r*.47,pal,2)


def forest():
    # Jittered, overlapping crowns and shadows are independent of the cell boundaries.
    rng.seed(245)
    trees=[]
    for j,y in enumerate(range(-30,H+80,65)):
        for x in range(-60+34*(j%2),W+80,74):
            a,b=x+rng.randrange(-18,19),y+rng.randrange(-16,17)
            f=wood[min(H-1,max(0,b)),min(W-1,max(0,a))]
            if f<23:
                continue
            r=min(u(43,68),float(f)+16)
            choice = pick([0,1,1,2,2,2,4,5,5] if f>83 else [0,1,2,3,4])
            pine = rnd()<.205
            trees.append((a,b,r,PALETTES[5 if pine else choice],pine))
    for a,b,r,_,_ in trees:
        glow(a+r*.46,b+r*.73,r*1.73,r*1.11,'124d45',.59)
        path(lobe(a+r*.48,b+r*.6,r,r*.7,12,.36),'174c46',.2)
    edge = np.argwhere((wood>-21)&(wood<34)&(water<-23))
    features=[]
    for _ in range(570):
        y,x=map(int,pick(edge))
        r = u(7,16)
        if rnd()<.38:
            stone(x,y,r)
        else:
            tuft(x,y,r*1.12,('1f7451','65b24e','cae666'),n=7)
    for _ in range(490):
        y,x=map(int,pick(edge))
        if wood[y,x]>-6:
            features.append((x,y,u(11,26),pick(PALETTES),None))
    for x,y,r,palette,pine in sorted(trees+features,key=lambda t:t[1]+.8*t[2]):
        if pine is None:
            glow(x+5,y+7,r*1.33,r*.77,'134b3c',.46)
            puff(x,y,r,palette,pick([0,1]))
        else:
            tree(x,y,r,palette,pine)


def export():
    bitmap = surface.makeImageSnapshot().toarray(colorType=sk.ColorType.kRGBA_8888_ColorType)
    full = Image.fromarray(bitmap).convert('RGB').resize((W,H), Image.Resampling.LANCZOS)
    camera = ((SPAWN[0]+.5)*UNIT,(SPAWN[1]+.5)*UNIT)
    preview = full.crop(tuple(round(i) for i in (camera[0]-640,camera[1]-360,camera[0]+640,camera[1]+360)))
    preview.save(HERE/'terrain_spawn.png')
    full.resize((1024,1024),Image.Resampling.LANCZOS).save(HERE/'terrain_overview.png')
    ARCHIVE.mkdir(parents=True, exist_ok=True)
    for i,key in enumerate(['nw','ne','sw','se']):
        x,y = (i%2)*W//2,(i//2)*H//2
        page = full.crop((x,y,x+W//2,y+H//2))
        page.save(ARCHIVE/f'{key}.png')


if __name__ == '__main__':
    wood,water = ground()
    for mask,field in [(cells=="~",water),(cells=="T",wood)]:
        centers = field[32::64,32::64]
        print("minimum center margin",round(float(centers[mask].min()),1),round(-float(centers[~mask].max()),1),flush=True)
    meadow()
    lake_life()
    forest()
    export()

