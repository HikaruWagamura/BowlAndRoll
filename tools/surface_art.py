# Twenty playing surfaces. Every picture repeats without a seam.
# RGB is the colour; alpha says how much it shines or glows (never 0).
import numpy as np, math, os, sys
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from playwright.sync_api import sync_playwright
N=2048; OUT=1024
os.makedirs('out',exist_ok=True)
c=(np.arange(N)+.5)/N; X,Y=np.meshgrid(c,c); T=2*np.pi
hx=lambda s:np.array([int(s[i:i+2],16)/255 for i in (1,3,5)])
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
mix=lambda p,q,t:p*(1-t[...,None])+q*t[...,None]
def blur(a,s): return nd.gaussian_filter(a,s,mode='wrap')
def nrm(a): a=a-a.mean(); return a/(a.std()+1e-9)
def noise(s,seed): return nrm(blur(np.random.default_rng(seed).standard_normal((N,N)),s))
def fbm(top,o,seed):  # top: size of the biggest blob in pixels
    s=0
    for i in range(o): s=s+nrm(nd.zoom(blur(np.random.default_rng(seed+i).standard_normal((N//4,N//4)),max(top/4/2**i,.6)),4,order=1,mode='grid-wrap',grid_mode=True))*.55**i
    return nrm(s)
def cells(n,seed,k=2,warp=0):
    r=np.random.default_rng(seed);p=r.random((n,2));x,y=X,Y
    if warp: x=(X+fbm(160,4,seed+50)*warp)%1; y=(Y+fbm(160,4,seed+80)*warp)%1
    d,i=cKDTree(p,boxsize=1).query(np.c_[x.ravel(),y.ravel()],k=k)
    return [d[:,j].reshape(N,N) for j in range(k)],i[:,0].reshape(N,N),r
def svg(body,defs='',wrap=True):
    g=f'<g id="a">{body}</g>'
    if wrap: g+=''.join(f'<use href="#a" x="{dx*1000}" y="{dy*1000}"/>' for dx in(-1,0,1) for dy in(-1,0,1) if dx or dy)
    pg.set_content(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="{N}" height="{N}" viewBox="0 0 1000 1000"><defs>{defs}</defs>{g}</svg>')
    pg.screenshot(path='t.png',omit_background=True); a=np.asarray(Image.open('t.png').convert('RGBA'),float)/255; return a[...,:3],a[...,3]
def save(name,rgb,al):
    a=np.dstack([np.clip(rgb,0,1),np.clip(al if np.ndim(al) else np.full((N,N),al),.05,1)])
    big=name=='supernova'; a=a if big else a.reshape(OUT,2,OUT,2,4).mean((1,3)); Image.fromarray((a*255+.5).astype('uint8')).save(f'out/{name}.webp',quality=78 if big else 90,method=5,exact=True); print(name,os.path.getsize(f'out/{name}.webp')//1024,'KB',flush=True)
# ---- grass
def turf(seed,lean=1.):
    a=np.random.default_rng(seed).standard_normal((N,N)); b=np.random.default_rng(seed+1).standard_normal((N,N))
    g=nrm(nd.gaussian_filter(a,(9,1.5),mode='wrap'))+.7*nrm(nd.gaussian_filter(nd.rotate(np.tile(b,(1,1)),0),(4,1.3),mode='wrap'))+.5*noise(1.4,seed+2)
    k=noise(5,seed+3); return nrm(g+.35*k)
def grass(a,b,t,seed,con=.16):
    f=turf(seed); col=mix(hx(a),hx(b),t); tip=np.clip(f,0,3)[...,None]
    col=col*(1+con*f[...,None]); col=col+tip*np.array([.030,.036,.006]); return col*(1+.035*fbm(300,3,seed+9)[...,None])
def soft(v,n,w=.012):  # a crisp edge that still looks mown
    return 1/(1+np.exp(-v/w))
def royal_check():
    s=soft(np.sin(T*2*X)*np.sin(T*2*Y),1,.05); i=ss(.93,.99,np.maximum(np.abs(np.cos(T*2*X)),np.abs(np.cos(T*2*Y))))
    return grass('#1E7A2C','#5FC23C',s*(1-.18*i),11),.12
def diamond_cut():
    u=(X+Y)*3;v=(X-Y)*3; q=(np.floor(u)+np.floor(v))%2; fu,fv=np.abs(u%1-.5)*2,np.abs(v%1-.5)*2; e=np.maximum(fu,fv)
    t=blur(q,4)*.62+.18+.30*ss(.5,.46,e)*blur(q,4)-.16*ss(.5,.46,e)*(1-blur(q,4)); t=t+.38*ss(.93,.965,e)
    return grass('#17692F','#6CCB3F',np.clip(t,0,1),21),.12
def mown_tartan():
    def bands(v): 
        s=0
        for a,b,h in((0,.30,.55),(.36,.40,.9),(.46,.50,.9),(.62,.80,.35)): s=s+h*ss(a-.004,a+.004,v)*ss(b+.004,b-.004,v)
        return s
    t=(bands(X*2%1)+bands(Y*2%1))/1.75; return grass('#14602B','#8BD648',np.clip(t,0,1),31),.12
def flower(r,pet,col,mid,rot,k=.36):
    s=''.join(f'<ellipse cx="0" cy="{-r*.60:.2f}" rx="{r*k:.2f}" ry="{r*.44:.2f}" fill="{col}" transform="rotate({rot+360/pet*i:.1f})"/>' for i in range(pet))
    return f'{s}<circle r="{r*.30:.2f}" fill="{mid}"/><circle cx="{-r*.08:.2f}" cy="{-r*.08:.2f}" r="{r*.15:.2f}" fill="#fff" opacity=".35"/>'
def scatter(n,seed,gap):
    r=np.random.default_rng(seed);p=[]
    for _ in range(n*30):
        q=r.random(2)
        if all(np.hypot(*(np.abs(q-o)-(np.abs(q-o)>.5)))>gap for o in p): p.append(q)
        if len(p)>=n: break
    return p,r
def lay(col,body,lift=5):
    f,a=svg(body); sh=blur(np.roll(a,(lift,lift),(0,1)),5); col=col*(1-.5*sh[...,None]); return mix(col,f,a),a
def daisy_meadow():
    base=grass('#2E8F34','#62BF3E',ss(-1,1,fbm(260,3,41)),42); p,r=scatter(250,43,.040); b=''
    for i,(x,y) in enumerate(p):
        k=r.random(); s=r.uniform(11,16)
        f=flower(s,13,'#FFFFFF','#FFC21F',r.uniform(0,360),.17) if k<.60 else flower(s*.62,5,'#FFD63A','#F09A12',r.uniform(0,360)) if k<.82 else flower(s*.62,5,'#B58BFF','#FFF2C0',r.uniform(0,360))
        b+=f'<g transform="translate({x*1000:.1f} {y*1000:.1f})">{f}</g>'
    col,a=lay(base,b); return col,.12
def blossom():
    base=grass('#1C7038','#3E9C42',ss(-1,1,fbm(260,3,51)),52); dens=fbm(260,3,53); r=np.random.default_rng(54); b=''
    for _ in range(4200):
        x,y=r.random(2)
        if r.random()>ss(-.7,1.3,dens[int(y*N),int(x*N)])*.85+.06: continue
        s=r.uniform(5,8.5); c=['#FFD3E4','#FFB3D0','#FF94BE','#FFE8F1'][r.integers(4)]
        b+=f'<path transform="translate({x*1000:.1f} {y*1000:.1f}) rotate({r.uniform(0,360):.0f}) scale({s:.1f} {s*r.uniform(.5,1):.1f})" d="M0 1C-.9 .4-.8-.7-.25-1L0-.72 .25-1C.8-.7 .9 .4 0 1Z" fill="{c}"/>'
    p,r=scatter(34,55,.1)
    for x,y in p: b+=f'<g transform="translate({x*1000:.1f} {y*1000:.1f})">{flower(r.uniform(14,19),5,"#FFC4DB","#E8457F",r.uniform(0,360))}</g>'
    col,a=lay(base,b,4); return col,.12
def frosted():
    s=ss(-.1,.1,np.sin(T*2*X)); base=grass('#1F7F8E','#4FB6C4',s,61,.13); f=np.clip(turf(66),0,3); ic=np.clip(f*.30+.16*fbm(200,4,63)+.10,0,.78)
    col=mix(base,hx('#D3EEFF'),ic*.86); sp=noise(1.,64); g=ss(3.2,3.9,sp); return col+g[...,None]*.8,.14+.5*g
# ---- carpet
def yarn(seed,n=340):
    a=np.sin(T*n*X+.9*noise(6,seed))*np.sin(T*n*Y+.9*noise(6,seed+1)); return nrm(a+.55*noise(1.6,seed+2)+.30*noise(9,seed+3))
def woven(col,seed,con=.10): return col*(1+con*yarn(seed)[...,None])*(1+.03*fbm(240,3,seed+5)[...,None])
def relief(a,s=3,g=.9): h=blur(a,s); return np.clip((h-np.roll(h,(-4,-4),(0,1)))*g,-.3,.3)
GOLD='<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="250" y2="250" spreadMethod="reflect"><stop offset="0" stop-color="#FFD25E"/><stop offset=".5" stop-color="#C47A0C"/><stop offset="1" stop-color="#F8BC3C"/></linearGradient>'
def motif(s=1):
    half='<path d="M0-118C20-96 34-78 30-58C50-74 78-66 78-40C78-20 60-10 44-16C66 0 74 26 58 46C46 60 28 58 20 48C26 70 16 92 0 108Z"/><path d="M0-96C10-80 16-66 12-50C8-38 4-30 0-22Z" fill="#0B1B52"/><path d="M30-36C40-50 60-48 60-36C60-27 48-24 42-30" fill="none" stroke="#0B1B52" stroke-width="6" stroke-linecap="round"/><path d="M22 12C38 12 50 26 42 38C36 46 26 42 26 34" fill="none" stroke="#0B1B52" stroke-width="6" stroke-linecap="round"/><path d="M0 0C12 12 14 34 0 62Z" fill="#0B1B52"/>'
    return f'<g transform="scale({s})" fill="url(#g)">{half}<g transform="scale(-1 1)">{half}</g></g>'
def damask():
    b=''
    for x,y in((125,125),(625,125),(375,375),(875,375),(125,625),(625,625),(375,875),(875,875)):
        b+=f'<g transform="translate({x} {y})">{motif(.92)}</g>'
    for x in(0,500):
        for y in(0,500):
            for dx in(0,250):
                X0=x+dx+125; Y0=y+dx+125; b+=f'<path d="M{X0} {Y0-178}C{X0+70} {Y0-120} {X0+120} {Y0-70} {X0+125} {Y0}C{X0+120} {Y0+70} {X0+70} {Y0+120} {X0} {Y0+178}C{X0-70} {Y0+120} {X0-120} {Y0+70} {X0-125} {Y0}C{X0-120} {Y0-70} {X0-70} {Y0-120} {X0} {Y0-178}Z" fill="none" stroke="url(#g)" stroke-width="5" opacity=".75"/>'
    f,a=svg(b,GOLD); col=mix(np.ones((N,N,3))*hx('#112A78'),f,a); return woven(col,71)+relief(a)[...,None]*.5,.10+.35*a
def highland():
    st=[(0,.20,'#B3121F'),(.20,.24,'#0D1B4C'),(.24,.27,'#B3121F'),(.27,.47,'#0D1B4C'),(.47,.50,'#14572F'),(.50,.70,'#14572F'),(.70,.74,'#0D1B4C'),(.74,1,'#B3121F')]
    fine=[(.10,.008,'#FFD34A'),(.365,.007,'#F4F4F4'),(.60,.007,'#FFD34A'),(.86,.007,'#F4F4F4')]
    def warp(v):
        o=np.zeros((N,3))
        for a,b,cc in st: o[(v>=a)&(v<b)]=hx(cc)
        for m,w,cc in fine: o[np.abs(v-m)<w]=hx(cc)
        return o
    v=(c*3)%1; W=warp(v); tw=((np.floor(X*N/4)+np.floor(Y*N/4))%4<2)
    col=np.where(tw[...,None],W[None,:,:],W[:,None,:]); return col*(1+.07*yarn(81)[...,None])*(.93+.14*tw[...,None]),.08
def persian():
    def ring(n,r,fn): return ''.join(f'<g transform="rotate({360/n*i})">{fn}</g>' for i in range(n))
    leaf=lambda r,l,w,cc:f'<path d="M0 {-r}C{w} {-r-l*.3} {w} {-r-l*.7} 0 {-r-l}C{-w} {-r-l*.7} {-w} {-r-l*.3} 0 {-r}Z" fill="{cc}"/>'
    med=lambda a,b,d:(ring(16,0,leaf(150,58,18,a))+ring(16,0,f'<g transform="rotate(11)">{leaf(150,36,11,"#E9C98A")}</g>')+f'<circle r="156" fill="{b}" stroke="#E9C98A" stroke-width="5"/>'+ring(12,0,leaf(84,60,20,'#E9C98A')+leaf(92,40,11,a))+ring(12,0,f'<g transform="rotate(15)"><circle cy="-128" r="8" fill="#E9C98A"/></g>')+f'<circle r="82" fill="{d}" stroke="#E9C98A" stroke-width="5"/>'+ring(8,0,leaf(26,46,17,'#F2DDB0')+leaf(34,28,8,a))+'<circle r="22" fill="#E9C98A"/><circle r="11" fill="#7A1020"/>')
    b=''
    for x,y in((0,0),(500,500)): b+=f'<g transform="translate({x} {y})">{med("#1E3F7A","#12284F","#A11C2C")}</g>'
    for x,y in((500,0),(0,500)): b+=f'<g transform="translate({x} {y})">{med("#2C6B5A","#7A1020","#12284F")}</g>'
    for x in(250,750):
        for y in(250,750):
            b+=f'<g transform="translate({x} {y})">{ring(4,0,leaf(8,62,20,"#E9C98A")+leaf(18,40,11,"#1E3F7A"))}{ring(4,0,"<g transform=rotate(45)>"+leaf(14,42,12,"#D98B3A")+"</g>")}<circle r="15" fill="#F2DDB0"/></g>'
    b=b.replace('transform=rotate(45)','transform="rotate(45)"')
    f,a=svg(b); base=np.ones((N,N,3))*hx('#8E1526'); col=mix(base,f,a); kn=np.sin(T*256*X)*np.sin(T*256*Y); return col*(1+.10*yarn(91)[...,None]+.05*kn[...,None]),.08
def deco():
    b='';r=125
    for j in range(-1,18):
        for i in range(-1,5):
            x=i*250+(j%2)*125; y=j*62.5
            b+=f'<g transform="translate({x} {y})"><circle r="{r}" fill="#0B5A43" stroke="url(#g)" stroke-width="6"/>'+''.join(f'<circle r="{q}" fill="{cc}" stroke="url(#g)" stroke-width="{w}"/>' for q,cc,w in((100,'#0E6E51',3),(74,'#0B5A43',5),(46,'#118061',3)))+''.join(f'<path d="M0 0L{math.sin(math.radians(a))*122:.1f} {-math.cos(math.radians(a))*122:.1f}" stroke="url(#g)" stroke-width="2.600"/>' for a in range(-80,81,20))+'<circle r="20" fill="url(#g)"/></g>'
    f,a=svg(b,GOLD,False); lum=f.mean(-1); g=ss(.10,.30,f[...,0]-f[...,2]); return woven(f,101,.085)+relief(g)[...,None]*.35,.10+.45*g
def casino():
    suit={'s':'M0-34C10-16 32-6 32 12C32 26 14 30 5 18C6 28 10 34 16 38H-16C-10 34-6 28-5 18C-14 30-32 26-32 12C-32-6-10-16 0-34Z','h':'M0 34C-12 18-34 6-34-12C-34-30-10-34 0-16C10-34 34-30 34-12C34 6 12 18 0 34Z','d':'M0-38C8-20 18-8 28 0C18 8 8 20 0 38C-8 20-18 8-28 0C-18-8-8-20 0-38Z','c':'M0-36C18-36 22-16 12-6C30-10 38 12 22 20C14 24 7 18 4 14C5 26 10 32 16 36H-16C-10 32-5 26-4 14C-7 18-14 24-22 20C-38 12-30-10-12-6C-22-16-18-36 0-36Z'}
    b='';o='shdc'
    for j in range(4):
        for i in range(4):
            x,y=i*250+125,j*250+125; k=o[(i+j*3)%4]; red=k in'hd'
            b+=f'<g transform="translate({x} {y})"><path d="M0-112L112 0L0 112L-112 0Z" fill="{"#2A0713" if red else "#5E0F22"}" stroke="url(#g)" stroke-width="5"/><path d="M0-92L92 0L0 92L-92 0Z" fill="none" stroke="url(#g)" stroke-width="2"/><path transform="scale(1.25)" d="{suit[k]}" fill="{"#E0283C" if red else "url(#g)"}" stroke="{"#F3CB72" if red else "#3A0A14"}" stroke-width="2.500"/></g>'
            b+=f'<g transform="translate({i*250} {j*250})"><circle r="30" fill="url(#g)"/><circle r="22" fill="#8C1830"/>'+''.join(f'<path transform="rotate({a})" d="M0-20L5-5L0 0L-5-5Z" fill="#F3CB72"/>' for a in range(0,360,45))+'</g>'
    f,a=svg(b,GOLD); col=mix(np.ones((N,N,3))*hx('#7A1428'),f,a); return woven(col,111),.10+.3*ss(.25,.5,f[...,1])*a
def arcade():
    r=np.random.default_rng(121); cols=['#19E3FF','#FF2FA0','#FFD21F','#7BFF3A','#9B5CFF','#FF7A1F']; b=''; p,r=scatter(74,122,.088)
    for x,y in p:
        cc=cols[r.integers(6)];k=r.integers(6);s=r.uniform(.8,1.25);d={0:'<path d="M-44 0q11-26 22 0t22 0t22 0t22 0" fill="none" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>',1:'<path d="M0-32L30 22H-30Z" fill="none" stroke-width="8" stroke-linejoin="round"/>',2:'<circle r="24" fill="none" stroke-width="8"/><circle r="7" stroke="none" FILL/>',3:'<path d="M-36 18L-18-16L0 18L18-16L36 18" fill="none" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>',4:'<path d="M0-34L8-9L34-9L13 7L21 32L0 16L-21 32L-13 7L-34-9L-8-9Z" stroke="none" FILL/>',5:'<path d="M-26-26H26V26H-26Z" fill="none" stroke-width="8" stroke-linejoin="round"/><path d="M-10-10H10V10H-10Z" stroke="none" FILL/>'}[int(k)].replace('FILL',f'fill="{cols[r.integers(6)]}"')
        b+=f'<g transform="translate({x*1000:.0f} {y*1000:.0f}) rotate({r.uniform(0,360):.0f}) scale({s:.2f})" stroke="{cc}">{d}</g>'
    for _ in range(420): b+=f'<circle cx="{r.random()*1000:.0f}" cy="{r.random()*1000:.0f}" r="{r.uniform(2,4.5):.1f}" fill="{cols[r.integers(6)]}"/>'
    f,a=svg(b); col=mix(np.ones((N,N,3))*hx('#15123A'),f,a); col=woven(col,123,.08)+blur(a,16)[...,None]*hx('#3A2A90')*.35; return col,.08+.55*a
# ---- floors
def walnut():
    L,Wd=8,2; k=32; u=X*k;v=Y*k; iu=np.floor(u).astype(int);iv=np.floor(v).astype(int)
    col=np.zeros((N,N,3)); best=np.zeros((N,N),int); al=np.zeros((N,N));ac=np.zeros((N,N))
    # herringbone: each square belongs to an upright or a flat plank
    a=(np.floor(u/Wd)-np.floor(v/Wd)); n=int(L/Wd); m=np.mod(a,2*n); flat=m<n
    along=np.where(flat,(m+ (u/Wd)%1),0); gu=np.floor(u/Wd);gv=np.floor(v/Wd)
    along=np.where(flat,(m+(u/Wd)%1)/n,((2*n-1-m)+(v/Wd)%1)/n); across=np.where(flat,(v/Wd)%1,(u/Wd)%1)
    row=np.where(flat,gv,gu); start=np.where(flat,gu-m,gv-(2*n-1-m)); K=k//Wd
    key=(np.mod(row,K)*131+np.mod(start,K)*17+flat*7).astype(int); r=np.random.default_rng(131).random(8000); tone=r[key%8000]; off=r[(key*3+5)%8000]
    px=np.where(flat,X,Y);py=np.where(flat,Y,X)
    gr=nrm(nd.gaussian_filter(np.random.default_rng(132).standard_normal((N,N)),(1.1,46),mode='wrap'))+.8*nrm(nd.gaussian_filter(np.random.default_rng(133).standard_normal((N,N)),(4,110),mode='wrap'))
    G=np.where(flat,gr,gr.T); G=np.where(tone>.5,G,np.roll(G,(311,523),(0,1)))
    base=mix(hx('#5A2E14'),hx('#A8693A'),np.clip(tone*.8+.12+.16*nrm(G),0,1)); e=np.minimum(np.minimum(across,1-across)*Wd,np.minimum(along,1-along)*L)
    line=ss(.10,.02,e); hi=ss(.20,.12,e)*ss(.05,.12,e); return base*(1-.72*line[...,None])*(1+.10*hi[...,None]),.62*(1-line)+.1
def veins(seed,n,w): 
    d,_,_=cells(n,seed,2,.085); e=d[1]-d[0]; return ss(w,0,e)*np.clip(.55+.35*fbm(260,3,seed+7),.05,1)
def marble():
    b=mix(hx('#0B1024'),hx('#27305A'),ss(-1.6,2.,fbm(420,5,141))); w=veins(142,16,.012); g=veins(146,7,.011); g2=blur(g,7)
    col=mix(b,hx('#8E9BC8'),w*.45); col=mix(col,hx('#E9B752'),g); col=col+g2[...,None]*hx('#7A5216')*.35
    u,v=X*2%1,Y*2%1; e=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); inl=ss(.016,.012,e); dia=np.abs(((X*2+.5)%1)-.5)+np.abs(((Y*2+.5)%1)-.5); dd=ss(.118,.112,dia); ring=dd-ss(.096,.090,dia)
    col=mix(col,hx('#E6B24C')*1.,np.maximum(inl,ring)); col=mix(col,mix(hx('#5B1524'),hx('#9A2A3C'),ss(-1,1,fbm(90,3,148))),ss(.096,.090,dia)); return col,.85
def ice():
    b=mix(hx('#5FB4E6'),hx('#CDEFFF'),ss(-1.8,1.8,fbm(380,5,151))); cr=veins(152,9,.008); cr2=blur(cr,10); r=np.random.default_rng(153); s=''
    for _ in range(190):
        x,y=r.random(2)*1000;a=r.uniform(0,6.28);l=r.uniform(60,260);bd=r.uniform(-50,50); s+=f'<path d="M{x:.0f} {y:.0f}q{math.cos(a)*l/2-math.sin(a)*bd:.0f} {math.sin(a)*l/2+math.cos(a)*bd:.0f} {math.cos(a)*l:.0f} {math.sin(a)*l:.0f}" stroke="#fff" stroke-width="{r.uniform(.6,1.8):.1f}" fill="none" opacity="{r.uniform(.25,.8):.2f}"/>'
    f,a=svg(s); col=mix(b,np.ones(3),np.clip(cr*.9+cr2*.35+a*.75,0,1)); d,_,_=cells(500,156); bub=ss(.006,.004,d[0])-ss(.004,.0025,d[0])*.7; col=mix(col,np.ones(3),np.clip(bub,0,1)*.5); return col,.80
def mosaic():
    k=72; gx,gy=X*k,Y*k; cx,cy=np.floor(gx),np.floor(gy); r=np.random.default_rng(161); tn=r.random((k,k))[cy.astype(int),cx.astype(int)]; jt=r.normal(0,.05,(k,k,2))[cy.astype(int),cx.astype(int)]
    u,v=(cx+.5)/k,(cy+.5)/k; pal=dict(s='#D9C59A',b='#1D5E8C',l='#4FA3BF',t='#B8512F',n='#15304F',g='#D9A23A')
    col=np.ones((N,N,3))*hx(pal['s']); lu=u*2%1-.5;lv=v*2%1-.5; R=np.hypot(lu,lv);A=np.arctan2(lv,lu)
    wave=np.abs(((v*2+.06*np.sin(T*4*u))%1)-.5)
    for lo,hi,cc in((.0,.055,'g'),(.055,.13,'t'),(.13,.155,'n'),(.155,.24,'l'),(.24,.265,'n'),(.265,.335,'t'),(.335,.36,'n')): col[(R>=lo)&(R<hi)]=hx(pal[cc])
    pet=(R>.155)&(R<.24)&(np.cos(A*8)>0); col[pet]=hx(pal['b']); dia=(R>.265)&(R<.335)&(np.cos(A*12)>.2); col[dia]=hx(pal['g'])
    far=np.abs(np.abs(lu)-.5)+np.abs(np.abs(lv)-.5); 
    for lo,hi,cc in((0,.05,'g'),(.05,.12,'b'),(.12,.145,'n')): col[(far>=lo)&(far<hi)]=hx(pal[cc])
    col=col*(.80+.36*tn[...,None]); fx,fy=gx%1-.5+jt[...,0],gy%1-.5+jt[...,1]; e=np.maximum(np.abs(fx),np.abs(fy)); gr=ss(.40,.45,e); col=mix(col*(1+.16*(-fx-fy)[...,None]),hx('#6E6450')*.8,gr); return col*(1+.05*noise(3,162)[...,None]),.55*(1-gr)+.08
# ---- showpieces: alpha is the glow
def neon():
    k=8; e=np.minimum(np.abs((X*k+.5)%1-.5),np.abs((Y*k+.5)%1-.5)); big=np.minimum(np.abs((X*2+.5)%1-.5),np.abs((Y*2+.5)%1-.5))
    l=ss(.030,.016,e); h=np.exp(-(e/.11)**2); L=ss(.010,.006,big); H=np.exp(-(big/.035)**2); cy,mg=hx('#16D8FF'),hx('#FF2BB0')
    hue=.5+.5*np.sin(T*(X+Y)); cc=mix(cy,hx('#6A5CFF'),hue); b=mix(hx('#080A24'),hx('#131545'),ss(0,.5,e)); col=b+cc*(h*.28)[...,None]; col=mix(col,cc*.8+.2,l); col=col+mg*(H*.5)[...,None]; col=mix(col,mg*.72+.28,L)
    pt=np.hypot((X*2+.5)%1-.5,(Y*2+.5)%1-.5); col=mix(col,np.ones(3),ss(.035,.022,pt)); return col,np.clip(.12+.5*h+.5*H+l,0,1)
def galaxy():
    a,b2,d=fbm(460,6,181),fbm(520,6,191),fbm(380,6,201); col=np.ones((N,N,3))*hx('#070818'); col=col+hx('#5B21C8')*(np.clip(a+.4,0,3)**1.5*.34)[...,None]+hx('#0E7FD6')*(np.clip(b2+.1,0,3)**1.5*.30)[...,None]+hx('#F0388C')*(np.clip(d-.3,0,3)**1.6*.30)[...,None]
    col=col*(1-.45*ss(.3,1.6,fbm(300,6,211)))[...,None]; r=np.random.default_rng(221); st=np.zeros((N,N)); ys,xs=r.integers(0,N,(2,5200)); st[ys,xs]=r.random(5200)**3*1.; st=blur(st,1.1)*9; bg=np.zeros((N,N)); ys,xs=r.integers(0,N,(2,90)); bg[ys,xs]=1; g=blur(bg,2.6)*36+blur(bg,11)*130; fl=(nd.gaussian_filter(bg,(.8,15),mode='wrap')+nd.gaussian_filter(bg,(15,.8),mode='wrap'))*45
    s=np.clip(st+g+fl,0,1); col=col+s[...,None]*np.array([.95,.97,1]); return col,np.clip(.35+col.max(-1)*.5,0,1)
def molten():
    d,i,r=cells(46,231,2,.02); e=d[1]-d[0]; tn=r.random(46)[i]; rock=mix(hx('#15110F'),hx('#3C332E'),np.clip(tn*.55+.25+.13*fbm(70,5,232),0,1)); h=blur(ss(0,.03,e),5); sh=np.clip((h-np.roll(h,(-7,-7),(0,1)))*1.6,-.5,.6); rock=rock*(1+sh[...,None])
    w=.020+.007*fbm(200,3,236); cr=ss(w,w*.35,e); hot=ss(w*.55,0,e); gl=np.exp(-(e/.040)**2); fine,_,_=cells(420,238,2,.02); fe=fine[1]-fine[0]; fc=ss(.0045,.001,fe)*ss(-.2,1.2,fbm(220,3,239))*(1-cr)
    col=rock+hx('#FF4A08')*(gl*.34)[...,None]; col=mix(col,hx('#FF5A0A'),np.clip(cr+fc*.8,0,1)); col=mix(col,hx('#FFD34A'),hot); return col,np.clip(.06+cr+gl*.45+fc*.7,0,1)
def ocean():
    def ca(n,s): d,_,_=cells(n,s,2,.03); return ss(.040,0,d[1]-d[0])**2.2
    k=np.clip(ca(60,241)*.8+ca(110,251)*.5,0,1); deep=mix(hx('#03305E'),hx('#0A7FA8'),ss(-1.8,1.8,fbm(480,5,261))); col=deep+np.array([.35,.85,.90])*(k*.75)[...,None]; d,_,r=cells(900,271); sel=fbm(200,3,275)>.6; bub=(ss(.0085,.007,d[0])-ss(.007,.005,d[0])*.75)*sel; col=mix(col,np.ones(3),np.clip(bub,0,1)*.7); return col,np.clip(.25+k*.75,0,1)
def fur(seed,lx=1.5,ly=13):
    g=nrm(nd.gaussian_filter(np.random.default_rng(seed).standard_normal((N,N)),(ly,lx),mode='wrap')); h=nrm(nd.gaussian_filter(np.random.default_rng(seed+1).standard_normal((N,N)),(ly*2.2,lx*2.6),mode='wrap')); return nrm(g+.7*h)
def ruffle(a,seed,wide,fine):  # push the picture about so that no edge is drawn with a ruler
    yy,xx=np.mgrid[0:N,0:N]; dy=fbm(90,3,seed)*wide+fur(seed+20)*fine; dx=fbm(90,3,seed+10)*wide
    return nd.map_coordinates(a,[yy+dy,xx+dx],order=1,mode='grid-wrap')
def leopard():
    p,r=scatter(62,301,.112); dark='';mid=''
    for x,y in p:
        R=r.uniform(36,47); sq=r.uniform(.68,.95); rot=r.uniform(0,360); t=f'transform="translate({x*1000:.0f} {y*1000:.0f}) rotate({rot:.0f}) scale(1 {sq:.2f})"'
        mid+=f'<circle {t} r="{R}" fill="#fff"/>'; k=r.integers(3,5); a0=0
        for q in range(k):
            sp=360/k*r.uniform(.30,.72); a1=math.radians(a0);a2=math.radians(a0+sp); dark+=f'<path {t} d="M{math.cos(a1)*R:.1f} {math.sin(a1)*R:.1f}A{R} {R} 0 0 1 {math.cos(a2)*R:.1f} {math.sin(a2)*R:.1f}" fill="none" stroke="#fff" stroke-width="{r.uniform(17,31):.1f}" stroke-linecap="round"/>'; a0+=360/k
    q2=np.array(p); n=0
    for _ in range(4000):
        q=r.random(2); d=np.abs(q2-q); d=np.minimum(d,1-d); m=np.hypot(d[:,0],d[:,1]).min()
        if m>.072: dark+=f'<ellipse transform="translate({q[0]*1000:.0f} {q[1]*1000:.0f}) rotate({r.uniform(0,180):.0f})" rx="{r.uniform(8,15):.0f}" ry="{r.uniform(6,10):.0f}" fill="#fff"/>'; q2=np.vstack([q2,q]); n+=1
    _,d=svg(dark);_,m=svg(mid); d=ss(.35,.65,blur(ruffle(d,310,9,2.2),1.2)); m=ss(.2,.8,blur(ruffle(m,310,9,2.2),5)); f=fur(330)
    col=mix(hx('#D98A22'),hx('#F6BE58'),ss(-1.6,1.6,fbm(420,3,340))); col=mix(col,np.ones((N,N,3))*hx('#A8560F'),m*.85); col=col*(1+.13*f[...,None]); blk=hx('#1C0E06')*(1+.55*np.clip(f,-1.2,2.5)[...,None]); return mix(col,blk,d),.10
def bumblebee():
    w=np.sin(T*2*Y+.10*np.sin(T*2*X)); f=fur(351,1.6,17); e=w+.10*f+.05*fbm(120,3,352); t=ss(-.07,.07,e)
    # honeycomb pressed into the yellow: 12 cells across, 14 rows
    nx,ny=12,14; sx,sy=1/nx,2/ny
    def near(ox,oy):
        a=(X/sx+ox)%1-.5;b=(Y/sy+oy)%1-.5; return a*sx,b*sy
    a1=near(0,0);a2=near(.5,.5); k=sx/sy*math.sqrt(3); hexd=lambda a:np.maximum(np.abs(a[0]),np.abs(a[0])*.5+np.abs(a[1])*k*.866)
    d=np.minimum(hexd(a1),hexd(a2))/(sx*.5); wall=ss(.84,.92,d); hs=np.clip((blur(wall,3)-np.roll(blur(wall,3),(-5,-5),(0,1)))*.9,-.3,.3)
    y=mix(hx('#F09A00'),hx('#FFD21C'),ss(-.1,.9,w+.15*fbm(200,3,353))); y=mix(y,hx('#FFE98A')*np.ones((N,N,3)),wall*.55); y=y*(1-.10*(1-wall)*ss(.3,0,d))[...,None]+hs[...,None]*.5; y=y*(1+.10*f[...,None])
    b=hx('#15100C')*(1+.75*np.clip(f,-1.1,2.6)[...,None])+hx('#5A3A05')*(ss(-.45,0,w)*np.clip(f,0,2.5)*.20)[...,None]
    tip=ss(.9,2.2,f)*np.exp(-(e/.22)**2); col=mix(b,y,t); return mix(col,hx('#FFD84A')*np.ones((N,N,3)),tip*.55*(1-t)),.10
def supernova():
    col=np.ones((N,N,3))*hx('#06061A'); gl=np.zeros((N,N)); a,b2=fbm(420,6,401),fbm(340,6,411)
    col=col+hx('#3A1470')*(np.clip(a+.6,0,3)*.30)[...,None]+hx('#0B3E86')*(np.clip(b2+.3,0,3)*.26)[...,None]
    def burst(cx,cy,size,seed,core,c1,c2,c3):
        nonlocal col
        dx=(X-cx+.5)%1-.5;dy=(Y-cy+.5)%1-.5; r0=np.hypot(dx,dy)/size; th=np.arctan2(dy,dx); n1,n2=fbm(190,6,seed),fbm(90,5,seed+20)
        r=r0*(1+.13*n1+.05*n2); fade=ss(1.5,.9,r0)
        R=np.random.default_rng(seed); ray=np.zeros(4096)
        ray=nrm(nd.gaussian_filter1d(R.standard_normal(4096),5,mode='wrap'))+.8*nrm(nd.gaussian_filter1d(R.standard_normal(4096),20,mode='wrap')); rv=np.interp((th/T+.5+.006*n2)%1*4096,np.arange(4096),ray)
        fil=np.clip(.80+.36*rv+.28*n2,.12,2.2)
        shell=np.exp(-((r-.78)/.11)**2)*fil; inner=np.exp(-((r-.50)/.17)**2)*np.clip(.7+.42*rv+.25*n1,.1,2); hot=np.exp(-(r/.26)**2)*1.1; wisp=np.exp(-((r-1.02)/.07)**2)*np.clip(.3+.5*rv,0,2)
        for amt,cc,k in((wisp,c3,.55),(shell,c2,1.5),(inner,c1,1.25),(hot,core,1.7)): col=col+hx(cc)*(amt*fade*k)[...,None]
        st=np.exp(-(r0/.05)**2)*1.5; sp=(np.exp(-(dy/size/.010)**2)*np.exp(-np.abs(dx)/size/.30)+np.exp(-(dx/size/.010)**2)*np.exp(-np.abs(dy)/size/.30)); u,v=(dx+dy)/2**.5,(dx-dy)/2**.5; sp=sp+.5*(np.exp(-(u/size/.008)**2)*np.exp(-np.abs(v)/size/.16)+np.exp(-(v/size/.008)**2)*np.exp(-np.abs(u)/size/.16)); col=col+(st+sp*.9)[...,None]*np.array([1,.96,.88])
    burst(0,0,.34,421,'#FFE9A0','#FF9A12','#FF2A0C','#E0109A'); burst(.5,.5,.27,461,'#E8FBFF','#28D8FF','#3A5CFF','#A02CFF')
    r=np.random.default_rng(481); st=np.zeros((N,N)); ys,xs=r.integers(0,N,(2,6000)); st[ys,xs]=r.random(6000)**3; st=blur(st,1.0)*8; col=1-np.exp(-np.clip(col,0,None)*1.55); col=col+np.clip(st,0,1)[...,None]; return col,np.clip(.25+col.max(-1)*.7,0,1)
ALL=[royal_check,diamond_cut,mown_tartan,daisy_meadow,blossom,frosted,damask,highland,persian,deco,casino,arcade,walnut,marble,ice,mosaic,neon,galaxy,molten,ocean,leopard,bumblebee,supernova]
want=sys.argv[1:]
with sync_playwright() as p:
    br=p.chromium.launch(); pg=br.new_page(viewport={'width':N,'height':N})
    for f in ALL:
        if want and f.__name__ not in want: continue
        save(f.__name__,*f())
    br.close()
s=Image.new('RGB',(5*360,5*360))
for i,f in enumerate(ALL):
    q=f'out/{f.__name__}.webp'
    if os.path.exists(q): s.paste(Image.open(q).convert('RGB').resize((354,354),Image.LANCZOS),(i%5*360,i//5*360))
s.save('sheet.jpg',quality=90)
