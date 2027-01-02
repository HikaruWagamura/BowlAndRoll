# Seven indoor halls. Each has one bay of wall and roof that repeats along the
# green, and one end wall. Bay: 800 x 1940, a hundred to the metre, the floor at
# the bottom, the top of the wall at 1290 and the ridge at 0. End: 2340 x 1050.
import math,os,sys,base64,random
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from playwright.sync_api import sync_playwright
HERE=os.path.dirname(os.path.abspath(__file__)); REPO='/home/claude/bowlandroll'
F=base64.b64encode(open(REPO+'/assets/fonts/Inter-Black.otf','rb').read()).decode()
W,H=800,1940; EW,EH=2340,1050; _n=0
def lg(stops,x2=0,y2=1,units=''):
    global _n; _n+=1; DEFS.append(f'<linearGradient id="g{_n}" x1="0" y1="0" x2="{x2}" y2="{y2}" {units}>'+''.join(f'<stop offset="{o}" stop-color="{c}"'+(f' stop-opacity="{a[0]}"' if a else '')+'/>' for o,c,*a in stops)+'</linearGradient>'); return f'url(#g{_n})'
def rg(stops):
    global _n; _n+=1; DEFS.append(f'<radialGradient id="g{_n}">'+''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o,c,a in stops)+'</radialGradient>'); return f'url(#g{_n})'
def R(x,y,w,h,f,rx=0,x_=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{f}" {x_}/>'
def glow(x,y,rx,ry,c,a=.8): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{rg([(0,c,a),(.35,c,a*.5),(1,c,0)])}"/>'
def T(x,y,s,t,f,x_=''): return f'<text x="{x}" y="{y}" font-family="I" font-size="{s}" text-anchor="middle" fill="{f}" {x_}>{t}</text>'
def P(d,f='none',s='none',w=0,x_=''): return f'<path d="{d}" fill="{f}" stroke="{s}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {x_}/>'
def arch(x,y,w,h): r=w/2; return f'M{x} {y+h}V{y+r}A{r} {r} 0 0 1 {x+w} {y+r}V{y+h}Z'
GOLD=lambda x2=0,y2=1: lg([(0,'#FFE6A0'),(.35,'#E9B54A'),(.7,'#A86E1C'),(1,'#F0C766')],x2,y2)
def rib(w,stops): # half at each end, so bays meet in the middle of it
    f=lg(stops,1,0); g=f'<g>{R(-w/2,0,w,H,f)}</g>'; return g+f'<g transform="translate({W} 0)">{R(-w/2,0,w,H,f)}</g>'
def shade(x0=0): # soft shadow beside the ribs
    return R(0,0,130,H,lg([(0,'#000',.42),(1,'#000',0)],1,0))+R(W-130,0,130,H,lg([(0,'#000',0),(1,'#000',.42)],1,0))
def neon(d,c,w=9): return P(d,'none',c,w*4.2,'opacity=".20" filter="url(#b18)"')+P(d,'none',c,w*1.9,'opacity=".65" filter="url(#b6)"')+P(d,'none',c,w)+P(d,'none','#fff',w*.38,'opacity=".9"')
def bowl(x,y,r,a='#2E5BE8',b='#0A1C66'): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{rg([(0,a,1),(.7,a,1),(1,b,1)])}"/><circle cx="{x}" cy="{y}" r="{r*.62}" fill="none" stroke="#F0C766" stroke-width="{r*.07}"/><circle cx="{x}" cy="{y}" r="{r*.34}" fill="none" stroke="#F0C766" stroke-width="{r*.07}"/><circle cx="{x}" cy="{y}" r="{r*.1}" fill="#F0C766"/><ellipse cx="{x-r*.35}" cy="{y-r*.5}" rx="{r*.28}" ry="{r*.16}" fill="#fff" opacity=".5"/>'
def sign(x,y,w,h,bg='#0B1B52',s1='BOWL &amp; ROLL',s2='INDOOR'): return R(x-w/2-9,y-9,w+18,h+18,GOLD(),26)+R(x-w/2,y,w,h,lg([(0,'#1B3390'),(1,bg)]),18)+T(x,y+h*.52,h*.40,s1,'#fff')+T(x,y+h*.84,h*.22,s2,'#F6CF6A','letter-spacing="10"')
def window(x,y,w,h,sky,frame,bars=3):
    s=P(arch(x-12,y-12,w+24,h+18),frame)+P(arch(x,y,w,h),sky)
    for i in range(1,bars): s+=R(x+w*i/bars-4,y+(0 if i*2==bars else 8),8,h-8,frame)
    return s+R(x,y+h*.46,w,8,frame)
def scorebox(x,y,w,h): 
    s=R(x-8,y-8,w+16,h+16,'#0A0F22',16)+R(x,y,w,h,'#05070F',10)+T(x+w*.27,y+h*.34,h*.20,'HOME','#FFD25E')+T(x+w*.73,y+h*.34,h*.20,'AWAY','#FFD25E')
    return s+T(x+w*.27,y+h*.84,h*.46,'21','#FF5A3C')+T(x+w*.73,y+h*.84,h*.46,'18','#FF5A3C')
# ------------------------------------------------------------------ the halls
def club():
    b=R(0,0,W,1290,lg([(0,'#E9D9B8'),(.5,'#F4E8CF'),(1,'#D9C6A0')]))
    for i in range(1,27): b+=R(0,i*48,W,3,'#8C6B3E',0,'opacity=".30"')
    b+=R(0,1290,W,650,lg([(0,'#F6EEDD'),(1,'#D8C9AA')]))+R(0,1660,W,280,lg([(0,'#17307E'),(1,'#0A1642')]))+R(0,1652,W,12,GOLD())
    b+=shade()
    for y in(330,860): b+=glow(400,y,430,210,'#FFF6D8',.95)+R(150,y-34,500,68,'#8A6A3A',34)+R(162,y-24,476,48,'#FFFDF2',24)
    for x in(150,440): b+=window(x,1338,210,290,lg([(0,'#6FB6F2'),(.7,'#D8F0FF'),(1,'#BFE3A8')]),'#FFFFFF',2)
    b+=glow(400,1500,420,200,'#FFFFFF',.35)
    b+=R(0,1284,W,26,lg([(0,'#9A6632'),(1,'#5E3814')]))+R(0,0,W,40,lg([(0,'#5E3814'),(1,'#9A6632')]))
    b+=rib(96,[(0,'#5E3814'),(.3,'#B27A40'),(.6,'#8A5626'),(1,'#4A2A0E')])
    e=R(0,0,EW,EH,lg([(0,'#F2E5C9'),(1,'#DCCCA9')]))
    for i in range(24): e+=R(i*100,0,3,EH,'#8C6B3E',0,'opacity=".18"')
    for x in(170,1810): e+=window(x,330,360,420,lg([(0,'#5EABEF'),(.7,'#D8F0FF'),(1,'#A9D88C')]),'#fff',3)+glow(x+180,520,330,330,'#FFFFFF',.45)
    for x in(650,1560): e+=P(f'M{x} 250h130v330l-65 60-65-60Z',lg([(0,'#D42C3C'),(1,'#7E101E')]),'#F0C766',8)+bowl(x+65,390,44)
    e+=sign(1170,220,620,200)+scorebox(930,470,480,190)+R(0,770,EW,280,lg([(0,'#17307E'),(1,'#0A1642')]))+R(0,760,EW,14,GOLD())
    for x in(40,600,1740,2300): e+=R(x-28,0,56,EH,lg([(0,'#5E3814'),(.4,'#B27A40'),(1,'#4A2A0E')],1,0))
    return b,e
def drape(w,h,n,a,bb,c): 
    s=''
    for i in range(n): s+=R(i*w/n,0,w/n+1,h,lg([(0,c),(.35,bb),(.55,a),(.75,bb),(1,c)],1,0))
    return s
def royal():
    b=R(0,0,W,1290,lg([(0,'#1A2E86'),(1,'#101C58')]))
    for y in range(6):
        for x in range(2):
            X0=70+x*335;Y0=40+y*205; b+=R(X0,Y0,315,185,GOLD(1,1),10)+R(X0+13,Y0+13,289,159,lg([(0,'#F8EEDC'),(1,'#D9C6A4')]),6)+R(X0+32,Y0+32,251,121,lg([(0,'#2743B0'),(1,'#142264')]),4)+P(f'M{X0+157} {Y0+52}l12 28 28 12-28 12-12 28-12-28-28-12 28-12Z',GOLD())
    for y in(345,755): b+=glow(400,y,400,230,'#FFE9B0',.50)
    b+=f'<g transform="translate(0 1290)">{drape(W,650,10,"#D21F38","#9A1024","#4E0612")}</g>'
    b+=P('M50 1300Q225 1470 400 1300Q575 1470 750 1300V1290H50Z',lg([(0,'#E0304A'),(1,'#8E0E20')]),'#F0C766',9)
    b+=glow(400,1480,300,190,'#FFC870',.35)+shade()
    b+=R(0,1262,W,46,GOLD())+R(0,0,W,24,GOLD())
    b+=rib(104,[(0,'#8E5E16'),(.2,'#FFE6A0'),(.45,'#F4EAD6'),(.6,'#F4EAD6'),(.8,'#E0A93C'),(1,'#7A4C10')])
    e=f'{drape(EW,EH,30,"#C81C34","#8E0E20","#450510")}'
    e+=P('M560 1050V430A610 430 0 0 1 1780 430V1050Z',lg([(0,'#1E358F'),(1,'#0B1647')]),'#E9B54A',34)+P('M560 1050V430A610 430 0 0 1 1780 430V1050Z','none','#FFF0C0',6)
    e+=glow(1170,420,620,420,'#FFD98A',.55)
    for a in range(-80,81,10): e+=P(f'M1170 760L{1170+math.sin(math.radians(a))*560:.0f} {760-math.cos(math.radians(a))*560:.0f}','none','#F0C766',5,'opacity=".35"')
    e+=bowl(1170,330,120)+T(1170,590,118,'BOWL &amp; ROLL','#FFE7A8')+T(1170,668,50,'ROYAL HALL','#fff','letter-spacing="16"')
    e+=P('M1020 190l50 46 40-76 60 62 60-62 40 76 50-46-20 92H1040Z',GOLD(),'#8E5E16',4)
    for x0,x1 in((0,560),(1780,2340)):
        for k in range(2): a=x0+k*280; e+=P(f'M{a} 0H{a+280}V120Q{a+140} 330 {a} 120Z',lg([(0,'#E0304A'),(1,'#8E0E20')]),'#F0C766',10)
    for x in(560,1780): e+=R(x-46,330,92,720,lg([(0,'#B98A3A'),(.3,'#FFF6E2'),(.6,'#EBDDC0'),(1,'#8E6A2A')],1,0))+R(x-66,300,132,50,GOLD(),8)
    return b,e
def truss(y,h,c,w=12):
    s=R(0,y,W,w*1.3,c)+R(0,y+h,W,w*1.3,c)
    for i in range(8): s+=P(f'M{i*100} {y+h+6}l50 {-h}l50 {h}','none',c,w*.8)
    return s
def gym():
    b=R(0,0,W,1290,lg([(0,'#DCE6EE'),(1,'#F4F8FB')]))
    for i in range(65): b+=R(0,i*20,W,7,'#7C93A6',0,'opacity=".20"')
    b+=R(0,1290,W,370,lg([(0,'#F7FAFC'),(1,'#DDE8EE')]))+R(0,1560,W,100,lg([(0,'#1E9A58'),(1,'#0F6A3A')]))+R(0,1548,W,10,'#FFC93C')+R(0,1660,W,280,lg([(0,'#D9A05C'),(1,'#8C5A26')]))
    for i in range(5): b+=R(i*160+100,1338,128,176,lg([(0,'#57A9F0'),(1,'#DDF3FF')]),8,'stroke="#3A5A78" stroke-width="9"') if 0<i<4 else ''
    b+=glow(400,1420,420,160,'#fff',.45)+shade()
    b+=truss(560,110,'#1C7A48')+truss(1090,110,'#1C7A48')
    for x in(210,590):
        for y in(330,880): b+=glow(x,y,250,210,'#FFFFFF',.95)+f'<circle cx="{x}" cy="{y}" r="66" fill="#31495C"/><circle cx="{x}" cy="{y}" r="53" fill="#FFFEF4"/>'
    b+=rib(70,[(0,'#0F5A32'),(.35,'#35B873'),(.6,'#1C7A48'),(1,'#0A4324')])
    e=R(0,0,EW,EH,lg([(0,'#F2F7FA'),(1,'#DCE7ED')]))
    for i in range(12): e+=R(90+i*183,150,150,120,lg([(0,'#57A9F0'),(1,'#DDF3FF')]),8,'stroke="#3A5A78" stroke-width="9"')
    e+=glow(1170,210,1000,190,'#fff',.4)+R(0,640,EW,130,lg([(0,'#1E9A58'),(1,'#0F6A3A')]))+R(0,628,EW,12,'#FFC93C')+T(1170,735,92,'CLUB GYM','#fff','letter-spacing="26"')+R(0,770,EW,280,lg([(0,'#D9A05C'),(1,'#8C5A26')]))
    e+=scorebox(870,330,600,240)
    for i,cc in enumerate(('#E23A3A','#2458E0','#F2A51E','#7A35D8')):
        x=(190,480,1690,1980)[i]; e+=P(f'M{x} 310h170v250l-85 50-85-50Z',lg([(0,cc),(1,cc)]),'#fff',8)+bowl(x+85,430,50)
    return b,e
def expo():
    b=R(0,0,W,1290,lg([(0,'#0B0E1E'),(1,'#141A38')]))+truss(200,90,'#2C3560',12)+truss(700,90,'#2C3560',12)+truss(1130,90,'#2C3560',12)
    for y,c in((250,'#8FB4FF'),(750,'#C9A0FF')):
        for x in(130,310,490,670): b+=glow(x,y+40,150,190,c,.75)+f'<circle cx="{x}" cy="{y+40}" r="40" fill="#3A4470"/><circle cx="{x}" cy="{y+40}" r="29" fill="#fff"/>'
    b+=R(0,1290,W,650,lg([(0,'#121736'),(1,'#070A18')]))
    b+=glow(400,1430,520,220,'#3A6BFF',.55)+R(0,1350,W,150,lg([(0,'#3A1BB8'),(.5,'#1E6BFF'),(1,'#3A1BB8')],1,0))+R(0,1350,W,8,'#9FD8FF')+R(0,1492,W,8,'#9FD8FF')+T(400,1458,92,'BOWL &amp; ROLL','#fff')
    b+=neon(f'M0 1300H{W}','#FF3FB4',8)+neon(f'M0 1570H{W}','#19D8FF',8)
    b+=neon('M0 980H800','#5A7CFF',6)+rib(44,[(0,'#05070F'),(.5,'#39467E'),(1,'#05070F')])
    e=R(0,0,EW,EH,lg([(0,'#0A0D1F'),(1,'#121736')]))+glow(1170,420,1150,520,'#4A3BFF',.65)
    for x,a in((250,26),(700,13),(1640,-13),(2090,-26)): e+=f'<g transform="translate({x} 0) rotate({-a})">'+P('M-24 0L-150 950H150L24 0Z',lg([(0,'#BFD4FF',.60),(1,'#BFD4FF',0)]))+'</g>'
    def screen(x,y,w,h,f): return glow(x+w/2,y+h/2,w*.75,h*.95,'#5A7CFF',.6)+R(x-12,y-12,w+24,h+24,'#05070F',20)+R(x,y,w,h,f,10)
    e+=screen(720,190,900,420,lg([(0,'#2B12A8'),(.45,'#1E6BFF'),(.75,'#8A2CFF'),(1,'#FF3FB4')],1,1))
    for k in range(5): e+=P(f'M720 {520-k*46}Q1170 {660-k*90} 1620 {330-k*26}','none','#fff',5,'opacity=".22"')
    e+=bowl(1170,300,78)+T(1170,490,124,'BOWL &amp; ROLL','#fff')+T(1170,566,56,'CHAMPIONSHIP ARENA','#FFE27A','letter-spacing="5"')
    e+=screen(180,300,400,240,lg([(0,'#FF3FB4'),(1,'#5A1BD8')],1,1))+T(380,410,76,'LIVE','#fff')+T(380,490,50,'THE OPEN','#FFE27A')+screen(1760,300,400,240,lg([(0,'#19D8FF'),(1,'#1E3BD8')],1,1))+T(1960,410,76,'FIRST','#fff')+T(1960,490,62,'TO 21','#FFE27A')
    e+=neon('M0 690H2340','#19D8FF',10)+neon('M0 130H2340','#FF3FB4',8)
    return b,e
def night():
    b=R(0,0,W,1290,lg([(0,'#160B33'),(1,'#261150')]))
    for i in range(14): b+=R(0,i*94,W,5,'#000',0,'opacity=".35"')
    rnd=random.Random(3); b+=R(0,1290,W,650,'#1C0E38')
    for r in range(17):
        for k in range(-1,9): b+=R(k*100+(r%2)*50+3,1290+r*38+3,94,32,rnd.choice(['#4B2468','#552A74','#43205E','#5E3080']),4)
    b+=glow(400,1480,460,260,'#FF2FA0',.45)+glow(400,700,460,420,'#19D8FF',.28)+shade()
    b+=neon('M0 470L200 330L400 470L600 330L800 470','#19E3FF')+neon('M0 660L200 520L400 660L600 520L800 660','#FF2FA0')+neon('M0 1010H800','#9B5CFF',8)
    b+=neon(arch(110,1340,230,310),'#19E3FF',9)+neon('M225 1420m-58 0a58 58 0 1 0 116 0a58 58 0 1 0-116 0M225 1420m-26 0a26 26 0 1 0 52 0a26 26 0 1 0-52 0','#FFD21F',8)
    b+=neon('M575 1350l32 68 74 9-55 51 15 74-66-37-66 37 15-74-55-51 74-9Z','#FF2FA0',9)+neon('M455 1610H700','#7BFF3A',8)
    b+=rib(54,[(0,'#0A0418'),(.5,'#3E1F6A'),(1,'#0A0418')])
    e=R(0,0,EW,EH,lg([(0,'#1A0C3C'),(1,'#3A1560')]))+P('M420 1050V470A750 400 0 0 1 1920 470V1050Z',lg([(0,'#0B1450'),(.55,'#5A1F9A'),(.8,'#FF4F8E'),(1,'#FFB04A')]))
    e+=f'<circle cx="1170" cy="560" r="170" fill="{lg([(0,"#FFE27A"),(1,"#FF4F8E")])}"/>'
    x=440
    while x<1900:
        w=rnd.randint(50,110);h=rnd.randint(110,300)*(1.15 if abs(x-1170)>250 else .7); y=800-h; e+=R(x,y,w,h+250,'#150A30')
        for a in range(int(w//22)-1):
            for c in range(int(h//26)): 
                if rnd.random()<.45: e+=R(x+10+a*22,y+12+c*26,10,13,rnd.choice(['#FFD98A','#8FE6FF','#FF9AD0']))
        x+=w+4
    e+=neon('M420 1050V470A750 400 0 0 1 1920 470V1050','#19E3FF',14)+neon('M360 1050V460A810 440 0 0 1 1980 460V1050','#FF2FA0',12)
    s='BOWL &amp; ROLL'; e+=T(1170,300,150,s,'#FF2FA0','filter="url(#b18)"')+T(1170,300,150,s,'#FFE3F2','stroke="#FF2FA0" stroke-width="5"')
    for x,cc in((190,'#FFD21F'),(2150,'#FFD21F')): e+=neon(f'M{x} 480m-95 0a95 95 0 1 0 190 0a95 95 0 1 0-190 0M{x} 480m-45 0a45 45 0 1 0 90 0a45 45 0 1 0-90 0',cc,11)
    return b,e
def palm(x,y,s,c,seed):
    r=random.Random(seed); o=''
    for i in range(13):
        a=math.radians(-175+i*29+r.uniform(-8,8)) if i<7 else math.radians(-165+(i-7)*26+r.uniform(-8,8)); l=s*r.uniform(.75,1.1); ex=x+math.cos(a)*l; ey=y+math.sin(a)*l*.75+l*.32; mx=x+math.cos(a)*l*.55; my=y+math.sin(a)*l*.95-l*.10
        o+=P(f'M{x} {y}Q{mx:.0f} {my-s*.10:.0f} {ex:.0f} {ey:.0f}Q{mx:.0f} {my+s*.13:.0f} {x} {y}',r.choice(c),'#0C3E1E',1.5)
    return o
def glass():
    G=['#1E8A3C','#2FA84A','#146A30','#49BE52']
    b=R(0,0,W,1660,lg([(0,'#3F9BEE'),(.45,'#8ACBFA'),(.8,'#DDF3FF'),(1,'#F6FBEF')]))
    for x,y,s in((200,330,1),(560,620,1.25),(250,960,.9)): b+=''.join(f'<ellipse cx="{x+dx*s}" cy="{y+dy*s}" rx="{rx*s}" ry="{ry*s}" fill="#fff" opacity=".8" filter="url(#b6)"/>' for dx,dy,rx,ry in((0,0,120,38),(-70,10,80,30),(70,14,90,28),(10,-26,70,36)))
    for i in range(1,5): b+=R(i*160-4,0,8,1660,'#F7FBFF')+R(i*160+4,0,3,1660,'#6C8CA8',0,'opacity=".5"')
    for y in range(0,1290,160): b+=R(0,y,W,8,'#F7FBFF')+R(0,y+8,W,3,'#6C8CA8',0,'opacity=".5"')
    b+=R(0,1278,W,28,lg([(0,'#fff'),(1,'#A9BECF')]))+R(0,1480,W,8,'#F7FBFF')
    b+=P('M0 1660V1600Q90 1540 180 1600T400 1590T620 1600T800 1600V1660Z','#2C8E43')+palm(210,1530,190,G,1)+palm(600,1510,210,G,2)+palm(400,1590,140,G,5)
    b+=R(0,1660,W,280,lg([(0,'#E9EEF2'),(1,'#A9B6C2')]))+R(0,1652,W,14,'#FFFFFF')
    for y in(420,900): b+=glow(400,y,300,160,'#FFFBE2',.5)
    b+=rib(58,[(0,'#8FA6B8'),(.3,'#FFFFFF'),(.65,'#E3EDF4'),(1,'#7C93A6')])
    e=R(0,0,EW,EH,lg([(0,'#4FA6F0'),(.6,'#CDEBFF'),(1,'#F2FBE8')]))
    for x,y,s in((500,200,1.6),(1750,260,1.8),(1150,130,1.3)): e+=''.join(f'<ellipse cx="{x+dx*s}" cy="{y+dy*s}" rx="{rx*s}" ry="{ry*s}" fill="#fff" opacity=".85" filter="url(#b6)"/>' for dx,dy,rx,ry in((0,0,120,38),(-70,10,80,30),(70,14,90,28),(10,-26,70,36)))
    e+=P('M0 800V640Q200 560 420 640T900 620T1400 640T1900 610T2340 650V800Z','#5DB36A',x_='opacity=".8"')
    for k,(x,y,s) in enumerate(((180,560,300),(470,620,230),(2160,550,310),(1860,620,240),(700,660,170),(1640,660,170))): e+=R(x-12,y,24,300,'#7A5226')+palm(x,y,s,G,k+9)
    for a in range(0,181,15): e+=P(f'M1170 760L{1170-math.cos(math.radians(a))*1700:.0f} {760-math.sin(math.radians(a))*1700:.0f}','none','#F7FBFF',10)
    for r in(330,620,930,1260): e+=f'<circle cx="1170" cy="760" r="{r}" fill="none" stroke="#F7FBFF" stroke-width="11"/>'
    e+=sign(1170,500,640,200,'#0E5A34',s2='THE GLASSHOUSE').replace('#1B3390','#1E8A50')+R(0,770,EW,280,lg([(0,'#E9EEF2'),(1,'#A9B6C2')]))+R(0,758,EW,16,'#fff')
    return b,e
def sun(x,y,r,n,c,a0=-90,a1=90,w=7): return ''.join(P(f'M{x} {y}L{x+math.sin(math.radians(a0+(a1-a0)*i/n))*r:.0f} {y-math.cos(math.radians(a0+(a1-a0)*i/n))*r:.0f}','none',c,w) for i in range(n+1))
def deco():
    g=GOLD(1,1); b=R(0,0,W,1290,lg([(0,'#06382C'),(1,'#0C5C46')]))
    for y in(1180,760,340): b+=P(f'M60 {y}A340 340 0 0 1 740 {y}Z','#0A4A39',g,12)+sun(400,y,330,10,g,w=6)+P(f'M220 {y}A180 180 0 0 1 580 {y}Z','#07322A',g,9)+P(f'M310 {y}A90 90 0 0 1 490 {y}Z',g)+R(40,y,720,14,g)+glow(400,y-40,330,170,'#FFE2A0',.55)
    b+=R(0,1290,W,370,lg([(0,'#0F6E54'),(1,'#07382C')]))
    for x in(215,585): b+=R(x-115,1330,230,300,g,0)+R(x-103,1342,206,276,'#08261F')+P(f'M{x-80} 1600V1440L{x} 1370L{x+80} 1440V1600','none',g,7)+P(f'M{x-50} 1600V1460L{x} 1416L{x+50} 1460V1600','none',g,5)+glow(x,1480,150,150,'#FFD98A',.85)+P(f'M{x-34} 1470H{x+34}L{x+18} 1560H{x-18}Z','#FFF3CC',g,5)
    b+=R(0,1660,W,280,lg([(0,'#16110A'),(1,'#050403')]))+R(0,1650,W,16,g)+R(0,1276,W,34,GOLD())+shade()
    b+=rib(92,[(0,'#4A3208'),(.16,'#FFE6A0'),(.26,'#14100A'),(.5,'#3A342C'),(.74,'#14100A'),(.84,'#E9B54A'),(1,'#4A3208')])
    e=R(0,0,EW,EH,lg([(0,'#07382C'),(1,'#0F6E54')]))+glow(1170,700,1150,700,'#FFD98A',.55)+sun(1170,760,1400,28,g,w=12)
    for r,f in((620,'#0A4A39'),(470,'#07322A')): e+=P(f'M{1170-r} 760A{r} {r} 0 0 1 {1170+r} 760Z',f,g,18)
    e+=sun(1170,760,460,16,g,w=7)+P('M870 760A300 300 0 0 1 1470 760Z','#0B1B3A',g,14)+bowl(1170,560,70)+T(1170,712,76,'BOWL &amp; ROLL','#FFE7A8')
    for x in(260,2080):
        for k,(w,h) in enumerate(((240,560),(170,640),(96,720))): e+=R(x-w/2,770-h,w,h,g)+R(x-w/2+10,780-h,w-20,h,'#08261F')
        e+=glow(x,330,130,330,'#FFE2A0',.9)+R(x-20,110,40,640,'#FFF6DA',20)
    return b,e+R(0,770,EW,280,lg([(0,'#16110A'),(1,'#050403')]))+R(0,758,EW,18,g)
ALL=dict(indoor=club,royal_in=royal,gym=gym,expo=expo,night_in=night,glass=glass,deco=deco)
def shoot(pg,body,w,h,out,ow,oh,seed):
    pg.set_viewport_size({'width':w,'height':h})
    blurs=''.join(f'<filter id="b{k}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{k}"/></filter>' for k in(6,18))
    pg.set_content(f'<style>@font-face{{font-family:I;src:url(data:font/otf;base64,{F})}}body{{margin:0}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{blurs}{"".join(DEFS)}</defs>{body}</svg>'); pg.evaluate('document.fonts.ready'); pg.wait_for_timeout(150)
    pg.screenshot(path='t.png'); im=Image.open('t.png').convert('RGB').resize((ow,oh),Image.LANCZOS); a=np.asarray(im,float)
    n=nd.gaussian_filter(np.random.default_rng(seed).standard_normal((oh,ow)),(40,40),mode='wrap'); a=a*(1+.05*n/n.std())[...,None] if False else a*(1+.008*n/n.std())[...,None]
    Image.fromarray(np.clip(a,0,255).astype('uint8')).save(out,quality=88,method=5)
if __name__=='__main__':
    os.chdir(HERE); os.makedirs('out',exist_ok=True); want=sys.argv[1:] or list(ALL)
    with sync_playwright() as p:
        br=p.chromium.launch(); pg=br.new_page()
        for k in want:
            DEFS=[]; b,e=ALL[k](); shoot(pg,b,W,H,f'out/{k}_bay.webp',1024,2048,1); shoot(pg,e,EW,EH,f'out/{k}_end.webp',1536,768,2); print(k,os.path.getsize(f'out/{k}_bay.webp')//1024,os.path.getsize(f'out/{k}_end.webp')//1024)
        br.close()
    s=Image.new('RGB',(7*300,620+155))
    for i,k in enumerate(ALL): s.paste(Image.open(f'out/{k}_bay.webp').resize((294,613)),(i*300,0)); s.paste(Image.open(f'out/{k}_end.webp').resize((294,147)),(i*300,620))
    s.save('sheet.jpg',quality=90)
