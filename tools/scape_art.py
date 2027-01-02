# The view past the far end of every outdoor rink, by day and by night, and six
# skies to go behind it. Scenes: 2640 x 880, forty to the metre, see-through sky.
import math,os,sys,random,base64
import numpy as np
from PIL import Image
from playwright.sync_api import sync_playwright
REPO='/home/claude/bowlandroll'
F=base64.b64encode(open(REPO+'/assets/fonts/Inter-Black.otf','rb').read()).decode()
W,H=2640,880; NT=False; DEFS=[]; _n=0
def rgb(h): h=h.lstrip('#'); return [int(h[i:i+2],16) for i in(0,2,4)]
def hexs(v): return '#'+''.join(f'{int(max(0,min(255,x))):02x}' for x in v)
def c(h,k=1.): # the colour of a thing, by day or after dark
    r,g,b=rgb(h)
    if NT: l=.3*r+.55*g+.15*b; r,g,b=((r*.65+l*.35)*.36*k+8,(g*.65+l*.35)*.40*k+13,(b*.65+l*.35)*.58*k+30)
    return hexs((r,g,b))
def lg(st,x2=0,y2=1):
    global _n; _n+=1; DEFS.append(f'<linearGradient id="g{_n}" x1="0" y1="0" x2="{x2}" y2="{y2}">'+''.join(f'<stop offset="{s[0]}" stop-color="{s[1]}"'+(f' stop-opacity="{s[2]}"' if len(s)>2 else '')+'/>' for s in st)+'</linearGradient>'); return f'url(#g{_n})'
def rg(st):
    global _n; _n+=1; DEFS.append(f'<radialGradient id="g{_n}">'+''.join(f'<stop offset="{o}" stop-color="{k}" stop-opacity="{a}"/>' for o,k,a in st)+'</radialGradient>'); return f'url(#g{_n})'
def R(x,y,w,h,f,rx=0,e=''): return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{rx}" fill="{f}" {e}/>'
def P(d,f='none',s='none',w=0,e=''): return f'<path d="{d}" fill="{f}" stroke="{s}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {e}/>'
def C(x,y,r,f,e=''): return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{f}" {e}/>'
def glow(x,y,rx,ry,k='#FFC766',a=.7): return f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{rx:.0f}" ry="{ry:.0f}" fill="{rg([(0,k,a),(.4,k,a*.4),(1,k,0)])}"/>'
def T(x,y,s,t,f,e=''): return f'<text x="{x}" y="{y}" font-family="I" font-size="{s}" text-anchor="middle" fill="{f}" {e}>{t}</text>'
def wall(a,b): return lg([(0,c(a)),(1,c(b))])
def win(x,y,w,h,rx=3,fr='#FFFFFF'):
    s=R(x-4,y-4,w+8,h+8,c(fr),rx+2)+R(x,y,w,h,lg([(0,'#FFE9A8'),(1,'#FFB43C')]) if NT else lg([(0,'#5F93C4'),(1,'#BFE0F5')]),rx)
    s+=R(x+w/2-1.5,y,3,h,c(fr))+R(x,y+h*.45,w,3,c(fr)); return (glow(x+w/2,y+h/2,w*1.5,h*1.15,a=.34) if NT else '')+s
def lampy(x,y,r=7): return (glow(x,y,r*7,r*7,a=.6)+C(x,y,r,'#FFF3C8')) if NT else C(x,y,r,'#FFF8E2')
def hills(y,amp,seed,a,b,step=180):
    r=random.Random(seed); d=f'M0 {H}V{y+r.uniform(-amp,amp):.0f}'; x=0; py=y
    while x<W: nx=x+step*r.uniform(.8,1.3); ny=y+r.uniform(-amp,amp); d+=f'C{x+(nx-x)*.45:.0f} {py:.0f} {x+(nx-x)*.55:.0f} {ny:.0f} {nx:.0f} {ny:.0f}'; x=nx;py=ny
    return P(d+f'V{H}Z',wall(a,b))
def tree(x,y,s,pal=('#2F8F3E','#1C6B30','#5DBB4C'),seed=0,trunk='#6B4A2C'):
    r=random.Random(seed+int(x)); o=R(x-s*.05,y-s*.5,s*.1,s*.55,c(trunk))
    for k,(f,n,off) in enumerate(((pal[1],9,.06),(pal[0],9,0),(pal[2],6,-.10))):
        for _ in range(n): a=r.uniform(0,6.28);q=r.uniform(0,.30-.05*k)*s; o+=C(x+math.cos(a)*q*1.15+off*s*.6,y-s*.78+math.sin(a)*q*.9+off*s,s*r.uniform(.12,.20)*(1-.13*k),c(f))
    return o
def wood(y,s,n,seed,pal=('#2F8F3E','#1C6B30','#5DBB4C'),x0=0,x1=W):
    r=random.Random(seed); return ''.join(tree(x0+(x1-x0)*(i+r.uniform(.1,.9))/n,y+r.uniform(-8,8),s*r.uniform(.75,1.2),pal,seed) for i in range(n))
def pine(x,y,s,f='#1F6B45',l='#2F8A58',snow=False):
    o=R(x-s*.03,y-s*.1,s*.06,s*.12,c('#5A3C22'))
    for i in range(5):
        t=i/5; w=s*.27*(1-t*.80); yy=y-s*.08-s*.82*t*.95; h=s*.34*(1-t*.4); o+=P(f'M{x-w:.1f} {yy:.1f}Q{x:.1f} {yy+h*.16:.1f} {x+w:.1f} {yy:.1f}L{x:.1f} {yy-h:.1f}Z',c(f))+P(f'M{x-w:.1f} {yy:.1f}Q{x-w*.5:.1f} {yy+h*.10:.1f} {x-w*.12:.1f} {yy+h*.06:.1f}L{x:.1f} {yy-h:.1f}Z',c('#F4FAFF' if snow else l))
    return o
def pines(y,s,n,seed,**k): r=random.Random(seed); return ''.join(pine(W*(i+r.uniform(.1,.9))/n,y+r.uniform(-6,6),s*r.uniform(.65,1.2),**k) for i in range(n))
def roof(x,y,w,h,f,over=14,hip=.0): return P(f'M{x-over} {y}L{x+w*hip+(w/2 if hip==0 else 0):.0f} {y-h}H{x+w-(w*hip if hip else w/2):.0f}L{x+w+over} {y}Z',wall(f,f))+R(x-over,y-3,w+over*2,8,c('#2A2018'),3)
def house(x,y,w,h,rh,wl,rf,nx,ny,ww=26,wh=36,hip=0.,door=True,fr='#FFFFFF'):
    o=R(x,y-h,w,h,wall(wl,wl))+R(x,y-h,w*.5,h,c('#FFFFFF'),0,'opacity=".10"')+roof(x,y-h,w,rh,rf,hip=hip)
    for j in range(ny):
        for i in range(nx): o+=win(x+w*(i+.5)/nx-ww/2,y-h+h*(j+.28)/ny,ww,wh,3,fr)
    return o
def sign(x,y,w,t,bg='#14287A',k=None): h=w*.17; return (glow(x,y+h/2,w*.75,h*2,a=.4) if NT else '')+R(x-w/2-5,y-5,w+10,h+10,'#E9B54A',9)+R(x-w/2,y,w,h,bg,6)+T(x,y+h*.5+min(h*.72,w/(len(t)*.74))*.36,min(h*.72,w/(len(t)*.74)),t,k or '#fff')
def bunting(x0,y0,x1,y1,sag=40,n=16):
    o=P(f'M{x0} {y0}Q{(x0+x1)/2} {(y0+y1)/2+sag*2} {x1} {y1}','none',c('#FFFFFF'),2.5)
    for i in range(n):
        t=(i+.5)/n; x=(1-t)**2*x0+2*t*(1-t)*(x0+x1)/2+t*t*x1; y=(1-t)**2*y0+2*t*(1-t)*((y0+y1)/2+sag*2)+t*t*y1; o+=P(f'M{x-9:.0f} {y:.0f}h18l-9 20Z',c(['#E8394A','#FFC93C','#2F6BE8','#36B36A'][i%4],1.9)); 
        if NT and i%2==0: o+=lampy(x,y,4)
    return o
def flag(x,y,h,f): return R(x-2.5,y-h,5,h,c('#E6E6EA'))+P(f'M{x+3} {y-h+3}q26-9 44 2t36 0v28q-20 8-38-1t-42 0Z',c(f,1.6))
B=850
def coast():
    o=R(0,610,W,270,wall('#2E93D0','#7FD0E8'))
    r=random.Random(1)
    for _ in range(190): x=r.uniform(0,W);y=r.uniform(618,770); o+=R(x,y,r.uniform(20,90),2.6,'#fff',1,f'opacity="{r.uniform(.15,.5)*(.5 if NT else 1):.2f}"')
    L0=len(o); o+=P('M-600 880V380Q120 350 250 400T430 560T560 700V880Z',wall('#F3F1EA','#CFCBBE'))+P('M-600 400V372Q120 340 250 392T430 548L446 580Q330 470 230 430T-600 408Z',c('#58B04C'))+P('M2640 880V470Q2500 430 2380 510T2200 640T2080 740V880Z',wall('#EFEDE4','#C9C5B6'))+P('M2640 490V462Q2500 420 2370 502T2190 632L2200 662Q2340 540 2460 490T2640 492Z',c('#4FA446'))
    o+=P('M196 400L210 170H262L276 400Z',lg([(0,c('#FFFFFF')),(1,c('#D9DCE4'))],1,0))+''.join(P(f'M{201+k*2.6:.0f} {330-k*72}h{70-k*5}l-3-34h-{64-k*5}Z',c('#E0323E',1.6)) for k in range(3))+R(200,150,72,22,c('#33415E'),4)+R(212,112,48,40,'#FFE9A0' if NT else c('#CFEAFF'),4)+P('M206 112L236 84L266 112Z',c('#E0323E',1.5))
    if NT: o+=P('M236 130L1500-40V170Z',lg([(0,'#FFF3C0',.55),(1,'#FFF3C0',0)],1,0))+glow(236,130,130,130,a=.9)
    o=o[:L0]+'<g transform="translate(430 0)">'+o[L0:].replace('M2640 880V470Q2500','M3240 880V470Q2070').replace('M2640 490V462Q2500 420 2370 502T2190 632L2200 662Q2340 540 2460 490T2640 492Z','M0 0')+'</g>'
    for i in range(4): # beach huts
        x=1660+i*72; f=['#FF6B6B','#4FC3E8','#FFD34D','#6FCF7C','#B58BFF','#FF9F45','#4F8DF0','#FF8FBF','#58D0B0'][i]; o+=R(x,690,62,120,c(f,1.3))+''.join(R(x+k*12.4,690,6.2,120,c('#FFFFFF'),0,'opacity=".55"') for k in range(5))+P(f'M{x-6} 692L{x+31} 646L{x+68} 692Z',c('#FFFFFF'))+P(f'M{x+2} 692L{x+31} 658L{x+60} 692Z',c(f,1.2))+R(x+18,722,26,88,c('#2B4A7A'),3)
    # the pier and its pavilion
    o+=R(1060,700,520,18,c('#F4F0E4'))+''.join(R(1070+i*46,716,8,110,c('#5D6B7A')) for i in range(12))+house(1130,700,380,110,60,'#FFFFFF','#2A9AA8',7,1,34,52,hip=.16)+P('M1240 540Q1320 430 1400 540Z',wall('#2FB0BE','#1C7C88'))+R(1316,440,8,46,c('#E9B54A'))+flag(1320,452,58,'#E8394A')+''.join(lampy(1070+i*64,690,6) for i in range(9))+sign(1320,548,230,'COASTAL')
    for x,y,s in((1000,650,.8),(1740,634,.9),(1900,660,1.2),(2150,640,.8)): o+=P(f'M{x-34*s} {y}h{68*s}l-12 {14*s}h-{44*s}Z',c('#FFFFFF'))+P(f'M{x} {y-4}V{y-84*s}L{x+40*s} {y-8}Z',c('#FF8A3C',1.4))+P(f'M{x-4} {y-4}V{y-70*s}L{x-28*s} {y-8}Z',c('#FFFFFF'))
    return o+P(f'M0 880V800Q600 780 1300 800T2640 794V880Z',wall('#F2DCA6','#D9BC7C'))
def garden():
    o=hills(520,26,3,'#8CC79A','#6DB07C')+wood(700,290,15,4)
    o+=house(900,800,840,190,40,'#FFF8EC','#5B7C94',0,0,hip=.05)+''.join(P(f'M{930+i*98} 790V672a34 34 0 0 1 68 0V790Z',lg([(0,'#FFE9A8'),(1,'#FFB43C')]) if NT else lg([(0,'#7DB7E4'),(1,'#D4EEF9')]),c('#FFFFFF'),6)+R(960+i*98,640,5,150,c('#FFFFFF')) for i in range(8))
    o+=P('M1130 572Q1320 330 1510 572Z',lg([(0,'#FFE3A0',.95),(1,'#FFC25A',.95)]) if NT else lg([(0,'#A9D8F5'),(1,'#E4F6FF')]),c('#FFFFFF'),8)+''.join(P(f'M1320 452Q{1320+k*66} 480 {1320+k*92} 572','none',c('#FFFFFF'),5) for k in(-2,-1,0,1,2))+P('M1312 452l8-50 8 50Z',c('#E9B54A'))+(glow(1320,600,620,260,a=.5) if NT else '')
    o+=sign(1320,588,290,'GARDEN CLUB','#1C6B3A')
    for x in(560,700,1900,2040): o+=''.join(C(x,760-k*62,46-k*11,c('#2C8A3C'))+C(x-10,750-k*62,30-k*8,c('#52B04A')) for k in range(3))+R(x-24,790,48,50,c('#C96F4A'),5)
    o+=R(0,780,W,100,wall('#3E9C44','#2A7A34'),0)
    r=random.Random(5); return o+''.join(C(r.uniform(0,W),r.uniform(760,850),r.uniform(6,14),c(r.choice(['#FF5C8A','#FFD34D','#FFFFFF','#B36BFF','#FF8A3C']),1.7)) for _ in range(520))+(''.join(lampy(x,730,8) for x in range(420,2300,160)) if NT else '')
def crowd(x0,x1,y0,y1,seed,n): r=random.Random(seed); return ''.join(C(r.uniform(x0,x1),r.uniform(y0,y1),5,c(r.choice(['#FF5C5C','#FFD34D','#FFFFFF','#4F8DF0','#6FCF7C','#FF9F45','#C08BFF','#2B3A66']),2.0)) for _ in range(n))
def stands(roofc,board,t1,t2):
    o=P('M0 880V420Q1320 250 2640 420V880Z',wall('#39456E','#1A2244'))+crowd(0,W,470,800,8,3600)
    o+=''.join(P(f'M{x} 880L{1320+(x-1320)*.93:.0f} 400','none',c('#22305E'),9) for x in range(60,2640,210))+P('M0 620Q1320 500 2640 620V664Q1320 544 0 664Z',board)+P('M0 620Q1320 500 2640 620','none','#BFE6FF' if NT else c('#FFFFFF'),5)
    o+=P('M-20 450V250Q1320 60 2660 250V450L2640 400Q1320 230 0 400Z',wall(*roofc))+P('M0 400Q1320 230 2640 400','none','#FFF6D8' if NT else c('#FFFFFF'),9)
    o+=''.join(P(f'M{x} {400-170*(1-((x-1320)/1320)**2):.0f}L{x+(x-1320)*.05:.0f} {250-190*(1-((x-1320)/1320)**2):.0f}','none',c('#8FA2C8'),6) for x in range(60,2640,140))
    if NT: o+=''.join(lampy(x,404-170*(1-((x-1320)/1320)**2),6) for x in range(40,2640,70))
    o+=R(980,330,680,210,'#05070F',16)+R(994,344,652,182,lg([(0,'#1B2FB8'),(.6,'#2F7BFF'),(1,'#7A3DFF')],1,1),8)+T(1320,436,84,t1,'#fff')+T(1320,496,42,t2,'#FFE27A','letter-spacing="5"')+(glow(1320,435,700,300,'#5A8CFF',.4) if NT else '')
    return o
def stadium():
    o=stands(('#F4F6FB','#A9B6D0'),lg([(0,'#D42C3C'),(.5,'#FF5A4A'),(1,'#D42C3C')],1,0),'BOWL &amp; ROLL','CHAMPIONSHIP')
    return o+''.join(flag(x,290-170*(1-((x-1320)/1320)**2)+20,74,k) for x,k in zip(range(120,2600,300),['#E8394A','#FFC93C','#2F6BE8','#36B36A','#E8394A','#FFC93C','#2F6BE8','#36B36A','#E8394A']))
def city(seed,y,lo,hi,dark,wn):
    r=random.Random(seed);x=-20;o=''
    while x<W:
        w=r.randint(70,150);h=r.randint(lo,hi); o+=R(x,y-h,w,h+400,lg([(0,dark[0]),(1,dark[1])]))+(R(x+w/2-3,y-h-50,6,50,dark[0])+C(x+w/2,y-h-52,4,'#FF5A5A') if r.random()<.25 else '')
        for a in range(int((w-14)//17)):
            for k in range(int(min(h,420)//24)):
                if r.random()<wn: o+=R(x+10+a*17,y-h+14+k*24,9,13,r.choice(['#FFD98A','#FFE9B8','#9FD8FF','#FFC25A']),1,f'opacity="{r.uniform(.5,1):.2f}"')
        x+=w+r.randint(-4,14)
    return o
def night():
    o=city(3,640,200,470,('#1B2756','#2A3770'),.35)+city(9,720,120,330,('#0E1538','#1A2452'),.45)
    o+=glow(1320,700,1500,330,'#5A7CFF',.45)+P('M0 880V660Q1320 560 2640 660V880Z',lg([(0,'#26357A'),(1,'#0C1236')]))+crowd(0,W,690,820,4,1700)+P('M0 664Q1320 564 2640 664V640Q1320 536 0 640Z','#DCE8FF')+''.join(lampy(x,656-96*(1-((x-1320)/1320)**2),5) for x in range(20,2640,58))
    o+=R(930,410,780,160,'#05070F',18)+R(944,424,752,132,lg([(0,'#1B2FB8'),(.55,'#2F7BFF'),(1,'#9B3DFF')],1,1),8)+T(1320,502,86,'BOWL &amp; ROLL','#fff')+T(1320,542,34,'UNDER THE LIGHTS','#FFE27A','letter-spacing="7"')+glow(1320,490,760,260,'#5A8CFF',.45)
    return o
def mount(x,y,w,h,f,l,snow=.42):
    s=f'M{x-w} {y}L{x-w*.42} {y-h*.55}L{x-w*.30} {y-h*.50}L{x} {y-h}L{x+w*.25} {y-h*.62}L{x+w*.38} {y-h*.66}L{x+w} {y}Z'
    return P(s,wall(f,l))+P(f'M{x} {y-h}L{x+w*.25} {y-h*.62}L{x+w*.38} {y-h*.66}L{x+w} {y}H{x+w*.10}L{x-w*.06} {y-h*.4}L{x+w*.05} {y-h*.62}Z',c('#2B3F66'),e='opacity=".32"')+P(f'M{x} {y-h}L{x-w*snow*.72:.0f} {y-h*(1-snow*1.02):.0f}L{x-w*.20} {y-h*.66}L{x-w*.11} {y-h*.56}L{x-w*.02} {y-h*.70}L{x+w*.08} {y-h*.60}L{x+w*.13} {y-h*.72}L{x+w*.22} {y-h*.66}Z',c('#FFFFFF'))
def chalet(x,y,s,rf='#8C4A2A'): return R(x,y-70*s,170*s,70*s,c('#F4EBDC'))+R(x,y-130*s,170*s,62*s,c('#9A5F34'))+P(f'M{x-34*s} {y-118*s}L{x+85*s} {y-206*s}L{x+204*s} {y-118*s}L{x+192*s} {y-100*s}L{x+85*s} {y-182*s}L{x-22*s} {y-100*s}Z',c(rf))+R(x-14*s,y-76*s,198*s,8*s,c('#5E3818'))+''.join(win(x+(14+i*52)*s,y-118*s,30*s,34*s,2,'#F4EBDC')+win(x+(14+i*52)*s,y-56*s,30*s,38*s,2,'#9A5F34') for i in range(3))+''.join(C(x+(6+k*16)*s,y-78*s,6*s,c('#E8394A',1.6)) for k in range(11))
def alpine():
    o=mount(420,800,620,600,'#8FA9CE','#C3D5EA')+mount(2250,800,640,560,'#8FA9CE','#C3D5EA')+mount(1330,800,780,760,'#7C98C4','#B5CAE4')+mount(900,800,430,400,'#6C88B6','#A5BEDC')+mount(1830,800,460,420,'#6C88B6','#A5BEDC')
    o+=hills(690,22,6,'#7CC46A','#4E9C4A')+pines(770,230,26,7)+chalet(1130,800,1.9)+chalet(700,800,1.15)+chalet(1730,800,1.25)+sign(1291,560,250,'ALPINE','#8C2A2A')
    return o+hills(810,8,8,'#66B556','#4A9A48')
def palm(x,y,s,seed=0):
    r=random.Random(seed+int(x)); o=P(f'M{x} {y}Q{x+s*.10} {y-s*.5} {x+s*.02} {y-s}','none',c('#8A6238'),s*.065)
    for i in range(11): a=math.radians(-190+i*20+r.uniform(-6,6)); l=s*.52; X=x+s*.02;Y=y-s; ex=X+math.cos(a)*l;ey=Y+math.sin(a)*l*.55+l*.42; mx=X+math.cos(a)*l*.6;my=Y+math.sin(a)*l*.9-l*.08; o+=P(f'M{X:.0f} {Y:.0f}Q{mx:.0f} {my-l*.10:.0f} {ex:.0f} {ey:.0f}Q{mx:.0f} {my+l*.16:.0f} {X:.0f} {Y:.0f}',c(r.choice(['#3E9A48','#2C7E3C','#62B552'])))
    return o
def desert():
    o=''
    for x,w,h in((260,520,300),(2240,620,360),(1750,300,210)): o+=P(f'M{x-w/2} 800L{x-w*.36} {800-h}H{x+w*.33}L{x+w/2} 800Z',wall('#D9773F','#B85A34'))+''.join(R(x-w*.40,800-h*k,w*.8,h*.05,c('#F0A060'),0,'opacity=".55"') for k in(.82,.60,.38))
    o+=hills(640,46,11,'#F2C27A','#E0A04E',360)+hills(710,26,12,'#F7D08C','#E6AC5C',420)
    wl='#F6E3BE'; o+=R(960,640,720,210,wall(wl,'#DDBB84'))+R(880,700,120,150,wall(wl,'#DDBB84'))+R(1640,700,120,150,wall(wl,'#DDBB84'))+''.join(R(960+i*48,622,28,22,c(wl)) for i in range(15))
    o+=P('M1210 622V590Q1210 470 1320 440Q1430 470 1430 590V622Z',wall('#2FA6B8','#1C7888'))+P('M1314 444l6-60 6 60Z',c('#E9B54A',1.6))
    for x in(900,1660): o+=R(x,560,80,145,wall(wl,'#E2C490'))+P(f'M{x-8} 562Q{x+40} 470 {x+88} 562Z',wall('#2FA6B8','#1C7888'))+win(x+26,600,28,50,14,'#F6E3BE')
    o+=''.join((glow(x+30,760,60,80,a=.4) if NT else '')+P(f'M{x} 840V730Q{x} 690 {x+30} 672Q{x+60} 690 {x+60} 730V840Z','#FFC25A' if NT else c('#2B5A7A'),c('#C98F4A'),5) for x in range(1000,1640,98))+sign(1320,632,260,'DESERT RINK','#9A3A1C')
    return o+''.join(palm(x,820,s) for x,s in((600,260),(700,200),(800,290),(1860,280),(1960,210),(2060,250),(320,220),(2420,240)))+hills(806,8,13,'#F7D697','#E8B76A')
def harbour():
    o=hills(560,30,14,'#7FA7B8','#5C8AA0')+R(0,690,W,190,wall('#2C7FA8','#4FA6C6'))
    cols=['#FF7A5C','#FFD15C','#5CB8E8','#F5F0E6','#8FD18A','#FF9EB0','#C6A5F0','#F0A04A']; r=random.Random(15); x=60
    while x<2560:
        w=r.randint(92,128);h=r.randint(170,250); 
        if not 1040<x+w/2<1600: o+=house(x,770,w,h,r.randint(50,76),r.choice(cols),r.choice(['#5B6478','#8C4A3A','#3E5068']),2,3,22,34)
        x+=w+3
    o+=house(1060,780,520,170,90,'#E4ECF2','#3A4C66',7,2,34,42,hip=.14)+R(1280,450,80,170,wall('#F2F6FA','#CBD6E0'))+roof(1280,452,80,64,'#3A4C66',8)+C(1320,508,27,'#FFF3C8' if NT else c('#FFFFFF'),f'stroke="{c("#3A4C66")}" stroke-width="6"')+P('M1320 508V490M1320 508L1332 514','none','#22304A',4)+sign(1320,590,250,'HARBOUR')
    o+=R(0,768,W,22,c('#C9BBA2'))+R(0,788,W,92,wall('#8E8270','#5E5648'))
    for x,f,m in((200,'#E8394A',230),(470,'#2F6BE8',290),(760,'#FFFFFF',250),(930,'#36B36A',210),(1700,'#FFC93C',270),(1930,'#E8394A',300),(2180,'#2F6BE8',230),(2420,'#FFFFFF',270)): o+=P(f'M{x-80} 776h160l-22 44h-118Z',c(f,1.5))+R(x-3,776-m,7,m,c('#E8DFCC'))+P(f'M{x} {780-m}L{x-70} 772M{x} {780-m}L{x+70} 772','none',c('#FFFFFF'),2)+P(f'M{x+6} {800-m}L{x+56} 760H{x+6}Z',c('#FFFFFF'),e='opacity=".92"')+(lampy(x,776-m,5) if NT else '')
    return o
def county():
    o=hills(600,24,16,'#86C27C','#5FA85E')+wood(740,330,14,17,('#3A8F3E','#236B30','#6BBB4C'))
    wl='#F4E6C4'; o+=house(780,810,1080,210,60,wl,'#5E6B7C',0,0,hip=.06)+''.join(win(820+i*80,630,38,62)+win(820+i*80,722,38,70) for i in range(4))+''.join(win(1542+i*80,630,38,62)+win(1542+i*80,722,38,70) for i in range(4))
    o+=R(1140,570,360,240,wall('#FFF4D8','#E4CF9E'))+P('M1116 574L1320 470L1524 574Z',wall('#FFF8E6','#DCC592'),c('#B89A5A'),4)+C(1320,536,24,'#FFF3C8' if NT else c('#FFFFFF'),f'stroke="{c("#8A6A2A")}" stroke-width="5"')+P('M1320 536V520M1320 536L1331 542','none','#3A2A10',4)+''.join(R(1160+i*64,580,24,230,lg([(0,c('#FFFFFF')),(1,c('#D6C69E'))],1,0),3) for i in range(6))+''.join(win(1192+i*64,640,26,110) for i in range(5))
    o+=R(1276,400,88,80,wall('#FFF4D8','#E4CF9E'))+''.join(R(1284+i*26,414,14,56,'#FFC25A' if NT else c('#5E6B7C'),7) for i in range(3))+P('M1268 402Q1320 320 1372 402Z',wall('#3E8C7C','#2A6A5E'))+flag(1320,346,84,'#E8394A')+sign(1320,584,280,'COUNTY GROUND','#5A1624')+(glow(1320,690,760,230,a=.4) if NT else '')
    return o+bunting(420,600,780,610)+bunting(1860,610,2220,600)+tree(420,830,400)+tree(2230,830,420)+R(0,800,W,80,wall('#4BA648','#36863A'))
def cottage(x,y,s,wl='#FFF6E6'): return R(x,y-90*s,200*s,90*s,c(wl))+''.join(R(x+k*50*s,y-90*s,6*s,90*s,c('#4A3020')) for k in range(5))+P(f'M{x-22*s} {y-80*s}Q{x+100*s} {y-210*s} {x+222*s} {y-80*s}Q{x+100*s} {y-112*s} {x-22*s} {y-80*s}Z',wall('#D9A95C','#B4823C'))+R(x+150*s,y-200*s,26*s,64*s,c('#B4573C'))+win(x+22*s,y-64*s,34*s,34*s)+win(x+144*s,y-64*s,34*s,34*s)+P(f'M{x+84*s} {y}V{y-50*s}a16 16 0 0 1 {32*s} 0V{y}Z',c('#2F7A4A',1.3))
def village():
    o=hills(570,30,18,'#9CCB84','#74B066')+wood(720,250,16,19)
    L0=len(o); o+=R(560,520,120,300,wall('#D6D0C2','#A8A08E'))+P('M548 524L620 250L692 524Z',wall('#7C8698','#566074'))+R(617,214,6,40,c('#E9B54A'))+R(606,226,28,6,c('#E9B54A'))+R(676,620,300,200,wall('#CFC8B8','#A8A08E'))+roof(676,622,300,96,'#6E788C',10)+''.join(P(f'M{706+i*64} 760V690a18 26 0 0 1 36 0V760Z','#FFC25A' if NT else c('#4F7FB8')) for i in range(4))+C(620,574,22,'#FFF3C8' if NT else c('#FFFFFF'),f'stroke="{c("#566074")}" stroke-width="5"')+P('M600 690V640a20 24 0 0 1 40 0V690Z','#FFC25A' if NT else c('#4F7FB8'))
    o=o[:L0]+'<g transform="translate(130 0)">'+o[L0:]+'</g>'
    o+=house(1110,815,470,190,120,'#D9643C','#8C2F22',6,2,38,46)+R(1170,470,36,90,c('#A8452C'))+R(1480,470,36,90,c('#A8452C'))+sign(1345,612,290,'VILLAGE GREEN','#1C5A34')+cottage(1680,815,1.25)+cottage(2000,815,1.1,'#FFE9C8')+cottage(200,815,1.15)
    return o+tree(1640,825,270)+tree(2330,830,380)+tree(120,830,330)+bunting(1060,610,760,560,30,12)+bunting(1580,610,1900,600,30,12)+R(0,805,W,75,wall('#55AE46','#3A8A38'))+''.join(lampy(x,770,7) for x in(960,1040,1600,1660) if NT)
def pine_night():
    o=''
    for k,(f,y,a) in enumerate((('#35FFB0',330,.50),('#38D8FF',230,.34),('#A070FF',170,.30))):
        top=[(x,y+70*math.sin(x/230+k*1.7)+34*math.sin(x/97+k)) for x in range(-40,2700,40)]
        for (x,t) in top: o+=R(x,t-210,42,330,lg([(0,f,0),(.72,f,a),(1,f,0)]),0,'filter="url(#b6)"')
    o+=mount(500,800,640,470,'#7C98C4','#B5CAE4')+mount(2150,800,680,500,'#7C98C4','#B5CAE4')+mount(1320,800,620,420,'#6C88B6','#A5BEDC')
    o+=pines(740,270,30,21,f='#1A5A40',l='#26775A')+pines(800,350,15,22,f='#123F30',l='#1C5A44')
    o+=R(1020,640,600,180,wall('#9A6232','#6E4220'))+''.join(R(1020,640+i*22,600,4,c('#4A2C14')) for i in range(9))+P('M980 650L1320 440L1660 650Z',wall('#4A5A70','#2E3C50'))+P('M1130 640L1320 520L1510 640Z',lg([(0,'#FFE9A8'),(1,'#FFB43C')]),c('#6E4220'),9)+''.join(R(1224+i*64,520 if i!=0 else 590,7,110,c('#6E4220')) for i in(0,1,2,3))+''.join(win(1050+i*96,694,58,66,3,'#6E4220') for i in range(6))+sign(1320,652,270,'PINE LODGE','#14402C')+glow(1320,690,720,300,a=.55)
    return o+''.join(lampy(1320+s*(330+k*120),740+math.sin(k)*14,9) for s in(-1,1) for k in range(8))+R(0,812,W,70,c('#3E7A44'))
def orchard():
    o=hills(590,30,23,'#B8D69A','#8CC07C')+hills(670,20,24,'#9CCB84','#74B066')
    pk=('#FFB3CF','#F285AE','#FFE3EE'); o+=wood(730,220,20,25,pk)+house(1080,810,480,170,110,'#FFFFFF','#B8503C',6,2,36,44)+R(1160,500,34,80,c('#A8452C'))+sign(1320,630,280,'ORCHARD GREEN','#A82C5C')
    o+=R(1600,660,210,150,wall('#C8452F','#8E2C20'))+P('M1584 664L1640 590H1770L1826 664Z',c('#F4EBDC'))+R(1660,710,90,100,c('#FFFFFF'))+P('M1664 714L1746 806M1746 714L1664 806','none',c('#C8452F'),7)
    for i in range(10): o+=tree([90,300,520,740,960,1900,2080,2270,2450,2600][i],835,310+(i%3)*40,pk,26)
    r=random.Random(27); return o+R(0,808,W,72,wall('#7CC45A','#58A546'))+''.join(C(r.uniform(0,W),r.uniform(790,850),4,c('#FFC8DC',1.6)) for _ in range(420))+(''.join(lampy(x,700,6) for x in range(300,2400,150)) if NT else '')
def meadow():
    o=hills(560,34,28,'#A8D68C','#7CBF6A')+hills(640,30,29,'#8CCB70','#62AE54')+wood(690,150,13,30)
    L0=len(o); o+=P('M500 800L530 470H640L670 800Z',wall('#FFFFFF','#D9DCE0'))+P('M522 476Q585 380 648 476Z',wall('#B8503C','#8C3A2A'))+''.join(f'<g transform="rotate({a} 585 462)">'+R(581,230,8,232,c('#6E4A28'))+R(589,240,40,190,c('#FFF6E0'),0,'opacity=".95"')+''.join(R(589,240+k*38,40,3,c('#6E4A28')) for k in range(6))+'</g>' for a in(20,110,200,290))+C(585,462,13,c('#3A2A1A'))+win(566,560,38,50)+win(566,670,38,50)
    o=o[:L0]+'<g transform="translate(190 0)">'+o[L0:]+'</g>'
    o+=house(1030,815,580,160,110,'#B87A44','#5E6B4A',6,1,46,58,fr='#F4EBDC')+''.join(R(1030+i*29,655,3,160,c('#7A4C26'),0,'opacity=".6"') for i in range(20))+sign(1320,668,280,'WIDE MEADOW','#3E5A1C')
    for x in(1800,1960,2120,2300): o+=f'<ellipse cx="{x}" cy="795" rx="52" ry="40" fill="{wall("#F2D27A","#C99A3C")}"/><circle cx="{x-22}" cy="795" r="22" fill="none" stroke="{c("#A87A2A")}" stroke-width="4"/>'
    r=random.Random(31); return o+R(0,800,W,80,wall('#7CC850','#55A840'))+''.join(C(r.uniform(0,W),r.uniform(772,850),r.uniform(5,10),c(r.choice(['#FF4F4F','#FFD34D','#FFFFFF','#7C8CFF']),1.6)) for _ in range(620))
def balloon(x,y,s,a,b):
    o=''.join(P(f'M{x} {y-60*s}Q{x-70*s*k} {y-60*s} {x-62*s*k} {y+6*s}Q{x-40*s*k} {y+52*s} {x-10*s} {y+72*s}H{x+10*s}Q{x+40*s*k} {y+52*s} {x+62*s*k} {y+6*s}Q{x+70*s*k} {y-60*s} {x} {y-60*s}Z',c(a if i%2==0 else b,1.7)) for i,k in enumerate((1,.72,.42,.16)))
    return (glow(x,y+20*s,110*s,110*s,a=.5) if NT else '')+o+P(f'M{x-9*s} {y+72*s}L{x-8*s} {y+92*s}M{x+9*s} {y+72*s}L{x+8*s} {y+92*s}','none',c('#5A3C22'),2)+R(x-11*s,y+92*s,22*s,17*s,c('#A8743C'),3)
def common():
    o=hills(600,20,32,'#9CCB84','#74B066')+wood(740,260,20,33)+''.join(P(f'M{x-22} 790Q{x-34} 620 {x} 440Q{x+34} 620 {x+22} 790Z',wall('#3A8F3E','#246B30')) for x in(360,450,540,2100,2190,2280))
    o+=balloon(300,210,1.25,'#E8394A','#FFD34D')+balloon(820,130,.9,'#2F6BE8','#FFFFFF')+balloon(1880,160,1.1,'#8A3DE8','#FFB0E0')+balloon(2350,260,.85,'#36B36A','#FFF0B0')
    o+=R(760,690,1120,120,wall('#FFFFFF','#DCE4EC'))+R(730,670,1180,26,c('#2A6A8C'))+''.join(R(780+i*78,694,10,116,c('#FFFFFF')) for i in range(15))+''.join(win(796+i*78,716,54,62) for i in range(14))
    o+=P('M1110 672L1200 560H1440L1530 672Z',wall('#3A8CB0','#246480'))+R(1210,500,220,62,c('#FFFFFF'))+''.join(R(1222+i*40,508,18,48,'#FFC25A' if NT else c('#8FC4E4'),9) for i in range(5))+P('M1190 504Q1320 380 1450 504Z',wall('#3A8CB0','#246480'))+flag(1320,440,70,'#E8394A')+sign(1320,590,280,'THE COMMON')
    return o+R(0,804,W,76,wall('#5CB84C','#3E9440'))
def tent(x,y,w,h,a): 
    o=P(f'M{x} {y}V{y-h*.42}H{x+w}V{y}Z',c('#FFFFFF')); n=int(w//44)
    o+=''.join(R(x+i*w/n,y-h*.42,w/n/2,h*.42,c(a,1.4)) for i in range(n))+P(f'M{x-16} {y-h*.40}Q{x+w*.36} {y-h*.58} {x+w/2} {y-h}Q{x+w*.64} {y-h*.58} {x+w+16} {y-h*.40}Z',c('#FFFFFF'))
    for i in range(0,7,2): o+=P(f'M{x-16+(w+32)*i/7:.0f} {y-h*.40}Q{x+w/2+(w*(i/7-.5))*.5:.0f} {y-h*.60} {x+w/2} {y-h}Q{x+w/2+(w*((i+1)/7-.5))*.5:.0f} {y-h*.60} {x-16+(w+32)*(i+1)/7:.0f} {y-h*.40}Z',c(a,1.4))
    return o+flag(x+w/2,y-h+6,56,a)+(glow(x+w/2,y-h*.25,w*.7,h*.5,a=.45) if NT else '')
def showground():
    o=hills(620,20,34,'#9CCB84','#74B066')+wood(740,200,18,35)
    X,Y,r=800,400,215; o+=P(f'M{X} {Y}L{X-130} 810M{X} {Y}L{X+130} 810','none',c('#E6E9F2'),14)+''.join(f'<circle cx="{X}" cy="{Y}" r="{q}" fill="none" stroke="{c("#FF4F6E",1.7)}" stroke-width="{w}"/>' for q,w in((r,11),(r-34,5)))+''.join(P(f'M{X} {Y}L{X+math.cos(a)*r:.0f} {Y+math.sin(a)*r:.0f}','none',c('#FFFFFF'),4) for a in[k*math.pi/8 for k in range(16)])
    for k in range(16): a=k*math.pi/8; gx,gy=X+math.cos(a)*r,Y+math.sin(a)*r; o+=P(f'M{gx-20:.0f} {gy+6:.0f}h40q0 32-20 32t-20-32Z',c(['#FFD34D','#4F8DF0','#36B36A','#C08BFF'][k%4],1.7))+(lampy(gx,gy,7) if NT else C(gx,gy,6,'#fff'))
    if NT: o+=glow(X,Y,420,420,'#FF6FA0',.35)
    o+=tent(1000,815,660,330,'#E8394A')+tent(1700,815,340,250,'#2F6BE8')+tent(2080,815,300,220,'#FFB020')+tent(260,815,260,190,'#36B36A')+sign(1330,700,300,'SHOWGROUND','#8C1426')
    return o+bunting(810,560,1180,520,30,14)+bunting(1460,520,1900,600,30,16)+bunting(2050,600,2420,620,24,14)+R(0,806,W,74,wall('#5CB84C','#3E9440'))
SCENES=dict(coast=coast,garden=garden,stadium=stadium,night=night,alpine=alpine,desert=desert,harbour=harbour,county=county,village=village,pine_night=pine_night,orchard=orchard,meadow=meadow,common=common,showground=showground)
def cloud(x,y,s,f,a=.9): return ''.join(f'<ellipse cx="{x+dx*s:.0f}" cy="{y+dy*s:.0f}" rx="{rx*s:.0f}" ry="{ry*s:.0f}" fill="{f}" opacity="{a}"/>' for dx,dy,rx,ry in((0,0,150,34),(-80,8,90,26),(90,10,110,26),(-20,-30,74,40),(50,-22,60,32)))
def sky(k):
    r=random.Random(7); st=dict(day=[(0,'#2F8BE8'),(.6,'#86C8F8'),(1,'#DDF2FF')],overcast=[(0,'#7C8DA0'),(.6,'#A9B8C6'),(1,'#D5DEE4')],sunset=[(0,'#3B3F96'),(.35,'#B0508E'),(.62,'#FF7E5A'),(.85,'#FFB85A'),(1,'#FFE08A')],evening=[(0,'#1B2358'),(.45,'#5A4A92'),(.78,'#C4719A'),(1,'#F2A58E')],night=[(0,'#050A24'),(.6,'#0F1C4C'),(1,'#25386E')],flood=[(0,'#060B2A'),(.55,'#13225E'),(1,'#34509A')])[k]
    o=R(0,0,W,H,lg([(a,b) for a,b in st]))
    if k=='day':
        for x,y,s in((300,300,1.2),(820,180,.9),(1250,360,1.1),(1780,210,1.3),(2300,340,1.1),(560,480,.7),(2020,500,.8)): o+=f'<g filter="url(#b6)">{cloud(x,y,s,"#fff",.85)}</g>'
    if k=='overcast':
        for i in range(34): o+=f'<g filter="url(#b18)">{cloud(r.uniform(0,W),r.uniform(0,620),r.uniform(1.4,2.6),r.choice(["#8B9AAA","#C4CFD8","#9DABB9","#E3E9ED"]),.5)}</g>'
    if k=='sunset':
        o+=glow(1700,690,900,520,'#FFF0B0',.9)+C(1700,640,62,'#FFF6D0')
        for i in range(16): x,y=r.uniform(0,W),r.uniform(150,600); o+=f'<g filter="url(#b6)"><ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{r.uniform(160,420):.0f}" ry="{r.uniform(8,20):.0f}" fill="{"#FFD08A" if y>380 else "#FF9EA8"}" opacity=".75"/><ellipse cx="{x+60:.0f}" cy="{y-14:.0f}" rx="{r.uniform(90,240):.0f}" ry="{r.uniform(6,14):.0f}" fill="#8A4A96" opacity=".45"/></g>'
    if k=='evening':
        for i in range(10): o+=f'<g filter="url(#b6)"><ellipse cx="{r.uniform(0,W):.0f}" cy="{r.uniform(300,680):.0f}" rx="{r.uniform(160,380):.0f}" ry="{r.uniform(7,16):.0f}" fill="#FFB0B8" opacity=".38"/></g>'
    if k in('evening','night','flood'):
        n=dict(evening=90,night=520,flood=260)[k]
        for _ in range(n): x,y=r.uniform(0,W),r.uniform(0,700 if k!='evening' else 300); o+=C(x,y,r.choice([1.2,1.6,2.2,3]),'#fff',f'opacity="{r.uniform(.3,1)*(1-y/900):.2f}"')
    if k=='night': o+='<g transform="translate(-205 130)">'+glow(1830,230,330,330,'#CFE0FF',.5)+C(1830,230,58,'#F4F7FF')+C(1812,216,13,'#D3DCF0')+C(1850,246,9,'#D3DCF0')+C(1838,206,6,'#D3DCF0')+'</g>'+P('M0 560Q700 360 1500 420T2640 180V300Q1700 500 1100 520T0 700Z','#8FA8FF',e='opacity=".10" filter="url(#b18)"')
    if k=='flood': o+=glow(1320,880,1700,520,'#7FA8FF',.45)
    return o
def tower(): # a floodlight mast: 360 x 1040
    o=P('M150 1040L168 250H192L210 1040Z','none','#8FA0C0',9)+''.join(P(f'M{166-i*1.5:.0f} {300+i*74}L{196+i*1.6:.0f} {374+i*74}M{194+i*1.5:.0f} {300+i*74}L{164-i*1.6:.0f} {374+i*74}','none','#7888AC',5) for i in range(10))
    o+=R(40,60,280,200,'#26304E',14)
    for j in range(3):
        for i in range(4): x,y=78+i*68,96+j*64; o+=C(x,y,26,'#DDE8FF')+C(x,y,20,'#FFFFFF')
    return f'<ellipse cx="180" cy="160" rx="178" ry="158" fill="{rg([(0,"#EAF2FF",.95),(.45,"#BFD4FF",.35),(1,"#9FC0FF",0)])}"/>'+o+''.join(glow(78+i*68,96+j*64,60,60,'#FFFFFF',.8) for i in range(4) for j in range(3))
def shoot(pg,body,w,h,out,ow,oh,alpha,q=86):
    pg.set_viewport_size({'width':w,'height':h}); bl=''.join(f'<filter id="b{k}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{k}"/></filter>' for k in(6,18))
    pg.set_content(f'<style>@font-face{{font-family:I;src:url(data:font/otf;base64,{F})}}body{{margin:0;background:transparent}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{bl}{"".join(DEFS)}</defs>{body}</svg>'); pg.evaluate('document.fonts.ready'); pg.wait_for_timeout(120); pg.screenshot(path='t.png',omit_background=alpha)
    im=Image.open('t.png').convert('RGBA' if alpha else 'RGB')
    if alpha: # no dark edges when it is made smaller
        a=np.asarray(im,float)/255; p=a.copy(); p[...,:3]*=a[...,3:]; q2=np.dstack([np.asarray(Image.fromarray(p[...,k].astype('float32')).resize((ow,oh),Image.LANCZOS)) for k in range(4)]); A=np.clip(q2[...,3:],1e-4,1); im=Image.fromarray((np.clip(np.dstack([q2[...,:3]/A,A]),0,1)*255+.5).astype('uint8'))
    else:
        im=im.resize((ow,oh),Image.LANCZOS); a=np.asarray(im,float)+np.random.default_rng(1).uniform(-.9,.9,(oh,ow,1)); im=Image.fromarray(np.clip(a,0,255).astype('uint8'))
    im.save(out,quality=q,method=5)
if __name__=='__main__':
    os.makedirs('out',exist_ok=True); want=sys.argv[1:]
    with sync_playwright() as p:
        br=p.chromium.launch(); pg=br.new_page()
        for k,f in SCENES.items():
            if want and k not in want: continue
            for n in ((True,) if k in('night','pine_night') else (False,True)):
                NT=n; DEFS=[]; b=f(); shoot(pg,b,W,H,f'out/{k}_{"night" if n else "day"}.webp',2048,683,True)
        for k in('day','overcast','sunset','evening','night','flood'):
            if want and 'sky' not in want: continue
            DEFS=[]; NT=False; shoot(pg,sky(k),W,H,f'out/sky_{k}.webp',1536,512,False,92)
        if not want or 'sky' in want: DEFS=[]; shoot(pg,tower(),360,1040,'out/tower.webp',256,740,True)
        br.close()
    s=Image.new('RGB',(4*640,7*216)); i=0
    for k in SCENES:
        for n in('day','night'):
            f=f'out/{k}_{n}.webp'
            if os.path.exists(f):
                bg=Image.open(f'out/sky_{"day" if n=="day" else ("flood" if i%4 else "night")}.webp').convert('RGBA').resize((636,212)); m=Image.open(f).resize((636,212),Image.LANCZOS); bg.alpha_composite(m); s.paste(bg.convert('RGB'),(i%4*640,i//4*216)); i+=1
    s.save('sheet.jpg',quality=90)
