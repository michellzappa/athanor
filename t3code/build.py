#!/usr/bin/env python3
"""Draws the Athanor theme for T3 Code: athanor.json, the shades, and the ink themes.

Standard library only. Run it from anywhere; it writes next to itself.
The glyphs are drawn here, not by the app's geometry core in Shared/.
"""
import base64,json,os,math,zlib,struct,urllib.parse
HERE=os.path.dirname(os.path.abspath(__file__))
N=56; K=N/100; HW=3.2*K/2
DRAW,HOLD,FADE,REST,FPS=56,90,8,6,4
# One theme for each ink: id, name, line, centre dot, canvas, accent.
# These are dark only and follow Shared/Core/Palette.swift, with the canvas lifted so
# the tint shows in the sidebar. The first is in collection/ only: athanor.json is a shade.
INKS=[
 ('athanor','Athanor','#d9b566','#fff2cf',None,None),
 ('athanor-bone','Athanor Bone','#eee9de','#fffcf4','#141416','#eee9de'),
 ('athanor-gold-leaf','Athanor Gold Leaf','#e2be7a','#ffe2a0','#19150f','#e2be7a'),
 ('athanor-verdigris','Athanor Verdigris','#9ed8cd','#d6f5e8','#0e1919','#9ed8cd'),
 ('athanor-indigo','Athanor Indigo','#b2c2f0','#e2e8ff','#12141f','#b2c2f0'),
 ('athanor-ember','Athanor Ember','#e8a884','#ffd6b2','#1c1210','#e8a884'),
]
rgb=lambda h:tuple(int(h[i:i+2],16) for i in (1,3,5))
def pt(a,r): return (50+r*math.cos(math.radians(a)), 50+r*math.sin(math.radians(a)))
def circle(c,r,a=-90): return [(c[0]+r*math.cos(math.radians(a+i*3)), c[1]+r*math.sin(math.radians(a+i*3))) for i in range(121)]
def poly(*p): return list(p)+[p[0]]
C=(50,50)
def seed():
    return [circle(C,23)]+[circle(pt(a,23),23,a+180) for a in range(-90,270,60)]+[circle(C,46)]
def heptagram():
    return [circle(C,46), poly(*[pt(-90+i*3*360/7,46) for i in range(7)]), circle(C,46*math.cos(math.radians(540/7)))]
def metatron():
    o=[pt(-90+60*i,46) for i in range(6)]; n=[pt(-90+60*i,23) for i in range(6)]
    return [poly(*o),poly(*o[0::2]),poly(*o[1::2]),poly(*n),poly(*n[0::2]),poly(*n[1::2])]+[[o[i],o[i+3]] for i in range(3)]
def yantra():
    def tri(apex,base,shrink=1.0):
        h=math.sqrt(46**2-(base-50)**2)*shrink
        return poly((50,apex),(50+h,base),(50-h,base))
    return [circle(C,46), tri(4,68), tri(96,32), tri(20,80,.9), tri(80,20,.9), tri(66,38,.55)]
def vesica():
    l,r,t,b=(35,50),(65,50),(50,50-15*3**.5),(50,50+15*3**.5)
    return [circle(l,30,0),circle(r,30,180),[l,r],[t,b],poly(l,r,t),poly(l,r,b)]
def tree():
    P=[(50,8),(75,21),(25,21),(75,43),(25,43),(50,53),(75,66),(25,66),(50,76),(50,93)]
    E='1-2 1-3 2-3 1-6 2-6 3-6 2-4 3-5 4-5 4-6 5-6 4-7 5-8 6-7 6-8 7-8 6-9 7-9 8-9 7-10 8-10 9-10'
    def edge(e):
        i,j=(int(v)-1 for v in e.split('-')); a,b=P[i],P[j]; L=math.dist(a,b); u=5/L
        return [(a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u),(b[0]-(b[0]-a[0])*u,b[1]-(b[1]-a[1])*u)]
    return [circle(q,5) for q in P]+[edge(e) for e in E.split()]
def phyllotaxis():
    return [circle(pt(i*137.508,46*math.sqrt((i-.3)/34)),.4+i*.03) for i in range(1,35)]
def torus():
    return [circle(pt(a,23),23,a+180) for a in range(-90,270,36)]+[circle(C,46)]
def arc(a,b,r):
    mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; d=math.dist(a,b); h=math.sqrt(r*r-(d/2)**2)
    c=(mx-(b[1]-a[1])/d*h, my+(b[0]-a[0])/d*h)
    a0=math.atan2(a[1]-c[1],a[0]-c[0]); da=(math.atan2(b[1]-c[1],b[0]-c[0])-a0+math.pi)%(2*math.pi)-math.pi
    return [(c[0]+r*math.cos(a0+da*i/40), c[1]+r*math.sin(a0+da*i/40)) for i in range(41)]
def triquetra():
    out=[]
    for a in (-90,30,150):
        t=pt(a,46); out+=[arc(C,t,29)+arc(t,C,29)]
    return out+[circle(C,26)]
def stone():
    tri=poly(*[pt(a,46) for a in (-90,30,150)])
    a=46*3**.5; q=a*3**.5/(2+3**.5); x,y=50-q/2,73-q
    return [circle(C,46), tri, poly((x,y),(x+q,y),(x+q,73),(x,73)), circle((50,73-q/2),q/2)]
def icosahedron():
    o={a:pt(a,46) for a in range(-90,270,60)}; i={a:pt(a,25) for a in (-90,30,150)}
    edges=[[i[a],o[(a+d+90)%360-90]] for a in i for d in (-60,0,60)]
    return [poly(*o.values()), poly(*i.values())]+edges
def golden():
    w=92.0; h=w/1.6180339887; x,y=4.0,50-h/2
    boxes=[]; spiral=[]
    for i in range(8):
        s=min(w,h); k=i%4
        if k==0: q=(x,y); c=(x+s,y+s); a0=180; x+=s; w-=s
        elif k==1: q=(x,y); c=(x,y+s); a0=270; y+=s; h-=s
        elif k==2: q=(x+w-s,y); c=(x+w-s,y); a0=0; w-=s
        else: q=(x,y+h-s); c=(x+s,y+h-s); a0=90; h-=s
        if i<5: boxes.append(poly(q,(q[0]+s,q[1]),(q[0]+s,q[1]+s),(q[0],q[1]+s)))
        spiral+=[(c[0]+s*math.cos(math.radians(a0+j*3)), c[1]+s*math.sin(math.radians(a0+j*3))) for j in range(31)]
    return boxes+[spiral]
GLYPHS=[(seed(),True),(vesica(),False),(heptagram(),True),(tree(),False),(metatron(),True),(torus(),True),
        (yantra(),True),(triquetra(),True),(icosahedron(),False),(phyllotaxis(),False),(stone(),False),(golden(),False)]
def ordered(rng):
    """Three shuffled rounds of the figures, never the same figure twice in a row."""
    order=[]; n=len(GLYPHS)
    while len(order)<3*n:
        r=rng.sample(range(n),n)
        if order and r[0]==order[-1] or len(order)==2*n and r[-1]==order[0]: continue
        order+=r
    return order
def seg(buf,a,b,col,hw):
    ax,ay,bx,by=a[0]*K,a[1]*K,b[0]*K,b[1]*K
    dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy; box=[N,N,0,0]
    for py in range(max(0,int(min(ay,by)-hw-1)),min(N,int(max(ay,by)+hw+2))):
        for px in range(max(0,int(min(ax,bx)-hw-1)),min(N,int(max(ax,bx)+hw+2))):
            qx,qy=px+.5-ax,py+.5-ay
            t=max(0,min(1,(qx*dx+qy*dy)/L)) if L else 0
            v=int(max(0,min(1,hw+.5-math.hypot(qx-t*dx,qy-t*dy)))*255)
            i=(py*N+px)*4
            if v>buf[i+3] or (v and col==WHITE):
                buf[i:i+4]=bytes((*col,max(v,buf[i+3])))
                box=[min(box[0],px),min(box[1],py),max(box[2],px+1),max(box[3],py+1)]
    return box
def pieces(strokes):
    for s in strokes:
        for a,b in zip(s,s[1:]):
            yield a,b,math.dist(a,b)
def drawing(strokes,dot):
    frames=DRAW*FPS; ps=list(pieces(strokes)); step=sum(p[2] for p in ps)/frames
    buf=bytearray(N*N*4)
    if dot: seg(buf,C,C,WHITE,4*K)
    i=0; used=0.0
    for f in range(frames):
        want=step
        while i<len(ps) and want>1e-9:
            a,b,l=ps[i]; t0=used/l if l else 1; take=min(want,l-used); used+=take; want-=take; t1=used/l if l else 1
            lerp=lambda t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
            seg(buf,lerp(t0),lerp(t1),GOLD,HW)
            if used>=l-1e-9: i+=1; used=0.0
        if dot: seg(buf,C,C,WHITE,4*K)
        yield bytes(buf)
def faded(img,m):
    b=bytearray(img)
    b[3::4]=bytes(int(v*m) for v in img[3::4])
    return bytes(b)
import random
timeline=[]
def show(img,num,den=1): timeline.append([img,num,den])
def hold_fade(img):
    show(img,HOLD)
    for k in range(1,FADE*4+1): show(faded(img,1-k/(FADE*4+1)),1,4)
    show(bytes(N*N*4),REST)
def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
def rect(prev,cur):
    rows=[y for y in range(N) if prev[y*N*4:(y+1)*N*4]!=cur[y*N*4:(y+1)*N*4]]
    if not rows: return 0,0,1,1
    x0,x1=N,0
    for y in rows:
        for x in range(N):
            i=(y*N+x)*4
            if prev[i:i+4]!=cur[i:i+4]: x0=min(x0,x); x1=max(x1,x+1)
    return x0,rows[0],x1-x0,rows[-1]+1-rows[0]
def encode():
    merged=[]
    for img,n,d in timeline:
        if merged and merged[-1][0]==img and merged[-1][2]==d: merged[-1][1]+=n
        else: merged.append([img,n,d])
    out=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,6,0,0,0))+chunk(b'acTL',struct.pack('>II',len(merged),0))
    seq=0; prev=None
    for j,(img,n,d) in enumerate(merged):
        x,y,w,h=(0,0,N,N) if j==0 else rect(prev,img)
        raw=b''.join(b'\0'+img[((y+r)*N+x)*4:((y+r)*N+x+w)*4] for r in range(h))
        out+=chunk(b'fcTL',struct.pack('>IIIIIHHBB',seq,w,h,x,y,n,d,0,0)); seq+=1
        z=zlib.compress(raw,9)
        if j==0: out+=chunk(b'IDAT',z)
        else: out+=chunk(b'fdAT',struct.pack('>I',seq)+z); seq+=1
        prev=img
    out+=chunk(b'IEND',b'')
    return out,len(merged)
def style(image,line,shapes,light='brightness(.68) saturate(1.3)'):
    still="<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' fill='none' stroke='"+line+"' stroke-width='3.4'>"+shapes+'</svg>'
    A='a[aria-label="T3 Code home"]'
    return (f'{A}{{width:28px!important;height:28px!important;background:{image} center/contain no-repeat!important}}{A}>span{{visibility:hidden}}'
     f'@media (prefers-reduced-motion:reduce){{{A}{{background-image:url("data:image/svg+xml,{urllib.parse.quote(still)}")!important}}}}'
     f':root:not(.dark) {A}{{filter:{light}}}')
STILL=''.join(f"<circle cx='{x:.2f}' cy='{y:.2f}' r='{r}'/>" for (x,y),r in
    [(C,23)]+[(pt(a,23),23) for a in range(-90,270,60)]+[(C,46)])
def build(ident,name,line,dot,canvas,accent):
    global GOLD,WHITE
    GOLD,WHITE=rgb(line),rgb(dot)
    timeline.clear()
    drawn=[list(drawing(*g)) for g in GLYPHS]
    order=ordered(random.Random(72))
    hold_fade(drawn[order[0]][-1])
    for g in order[1:]:
        for img in drawn[g]: show(img,1,FPS)
        hold_fade(drawn[g][-1])
    for img in drawn[order[0]]: show(img,1,FPS)
    out,frames=encode()
    open(os.path.join(HERE,ident+'.png'),'wb').write(out)
    css=style('var(--theme-background-image)',line,STILL)
    th={'version':1,'name':name,'appearance':'dark','colors':{'focus':line},'css':css}
    if canvas: th.update(canvas=canvas,accent=accent)
    with open(os.path.join(HERE,ident+'.json'),'w') as f: json.dump(th,f,indent=2); f.write('\n')
    print(ident,frames,'frames',len(out),'bytes',sum(n/d for _,n,d in timeline),'s')

def vector(line,dot):
    """The whole loop as one animated SVG, small enough to sit in a theme's CSS."""
    order=ordered(random.Random(72)); period=DRAW+HOLD+FADE+REST; T=len(order)*period; e=.01
    num=lambda x:('%.6f'%x).rstrip('0').rstrip('.') or '0'
    length=lambda s:sum(p[2] for p in pieces([s]))
    def shape(s):   # circle() returns 121 points; two arcs draw the same thing
        if len(s)!=121: return 'M'+'L'.join(f'{x:.2f} {y:.2f}' for x,y in s)
        (x,y),(X,Y)=s[0],s[60]; r=math.dist(s[0],((x+X)/2,(y+Y)/2))
        return f"M{x:.2f} {y:.2f}A{r:.2f} {r:.2f} 0 0 1 {X:.2f} {Y:.2f}A{r:.2f} {r:.2f} 0 0 1 {x:.2f} {y:.2f}"
    def anim(attr,pts,base):
        if pts[0][0]>0: pts=[(0,base)]+pts
        if pts[-1][0]<T: pts=pts+[(T,base)]
        # The negative begin opens on a finished figure.
        return (f"<animate attributeName='{attr}' dur='{T}s' begin='-{DRAW}s' repeatCount='indefinite' "
                f"values='{';'.join(num(v) for _,v in pts)}' keyTimes='{';'.join(num(t/T) for t,_ in pts)}'/>")
    out=''
    for g,(strokes,hasdot) in enumerate(GLYPHS):
        slots=[i*period for i,o in enumerate(order) if o==g]; gone=DRAW+HOLD+FADE
        show=[p for s in slots for p in ((s+e,0),(s+2*e,1),(s+DRAW+HOLD,1),(s+gone,0))]
        body=''; total=sum(map(length,strokes)); used=0
        for k in strokes:
            a=DRAW*used/total; used+=length(k); b=DRAW*used/total
            pts=[p for s in slots for p in ((s+a,1.005),(s+b,0),(s+gone+1,0),(s+gone+1+e,1.005))]
            body+=f"<path pathLength='1' d='{shape(k)}'>{anim('stroke-dashoffset',pts,1.005)}</path>"
        if hasdot: body+=f"<circle cx='50' cy='50' r='4' fill='{dot}' stroke='none'/>"
        out+=f"<g opacity='0'>{anim('opacity',show,0)}{body}</g>"
    out=("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' fill='none' stroke='"+line+
         "' stroke-width='3.2' stroke-linecap='round' stroke-dasharray='1 1.01'>"+out+'</svg>')
    return 'url("data:image/svg+xml,'+urllib.parse.quote(out,safe=" ='/:;,.-()@")+'")'

# The shades, each light and dark, with every figure in the CSS, so they need no
# image file. In shades/ they import as one card with a dot per shade.
# athanor.json is the violet one, for the themes folder.
os.makedirs(os.path.join(HERE,'shades'),exist_ok=True)
with open(os.path.join(HERE,'palettes.json')) as f: PALETTES=json.load(f)
def write(path,th):
    assert len(th['css'])<=100000,(path,len(th['css']))
    with open(os.path.join(HERE,path),'w') as f: json.dump(th,f,indent=2); f.write('\n')
    print(path,len(th['css']),'characters of CSS')
for i,(shade,p) in enumerate(PALETTES.items(),1):
    th={'version':1,'id':'athanor-shade-'+shade,'name':'Athanor '+shade.capitalize(),'appearance':'dark',
        'collection':{'id':'athanor-shades','label':'Athanor'},'colors':p['dark'],'variants':{'light':p['light']},
        'css':style(vector(p['line'],p['dot']),p['line'],STILL,f"brightness({p['lightBrightness']}) saturate(1.8)")}
    write(f'shades/{i}-athanor-{shade}.json',th)
    if i==1: write('athanor.json',{k:'Athanor' if k=='name' else v for k,v in th.items() if k not in ('id','collection')})

for ink in INKS[1:]: build(*ink)

# The same colours as one collection: a single card in Settings, Appearance with a
# dot for each. T3 Code only groups themes that you import, and an imported theme
# cannot have an image beside it, so the animation sits in the CSS. That holds
# 100,000 characters, which is room for one figure in each colour.
FIGURE={'athanor':('Dusk',0),'athanor-bone':('Bone',4),'athanor-gold-leaf':('Gold Leaf',11),
        'athanor-verdigris':('Verdigris',3),'athanor-indigo':('Indigo',5),'athanor-ember':('Ember',6)}
os.makedirs(os.path.join(HERE,'collection'),exist_ok=True)
for ident,_,line,dot,canvas,accent in INKS:
    label,g=FIGURE[ident]; GOLD,WHITE=rgb(line),rgb(dot)
    timeline.clear()
    for img in drawing(*GLYPHS[g]): show(img,1,FPS)
    hold_fade(img)
    out,frames=encode()
    shapes=''.join("<path d='M"+'L'.join(f'{x:.1f} {y:.1f}' for x,y in stroke)+"'/>" for stroke in GLYPHS[g][0])
    css=style('url("data:image/png;base64,'+base64.b64encode(out).decode()+'")',line,shapes)
    assert len(css)<=100000,(ident,len(css))
    slug='athanor-set-'+label.lower().replace(' ','-')
    th={'version':1,'id':slug,'name':'Athanor '+label,'appearance':'dark','collection':{'id':'athanor','label':'Athanor'},
        'colors':{'focus':line},'css':css}
    if canvas: th.update(canvas=canvas,accent=accent)
    with open(os.path.join(HERE,'collection',slug+'.json'),'w') as f: json.dump(th,f,indent=2); f.write('\n')
    print(slug,len(css),'characters of CSS')
