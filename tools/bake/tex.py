# Vẽ chất liệu cho phòng: gỗ, gạch bông, vải, chiếu, chăn hoa, vôi tường, gạch men, tranh. Lặp khít bốn phía.
import numpy as np, os, glob
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R=os.path.dirname(os.path.abspath(__file__))+'/../../'; O=R+'assets/room/'
rng=np.random.default_rng(7)
def noise(n,fx,fy,p=1.0):   # nhiễu lặp khít, fx fy: tần số trội mỗi chiều
    w=np.fft.fft2(rng.standard_normal((n,n))); a=np.abs(np.fft.fftfreq(n))*n; X,Y=np.meshgrid(a,a)
    r=np.fft.ifft2(w*np.exp(-((X/fx)**2+(Y/fy)**2)**p)).real; r-=r.mean(); return r/(r.std()+1e-9)
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
def hx(s): return np.array([int(s[i:i+2],16) for i in (1,3,5)],float)
def sv(n,a,q=92): Image.fromarray(np.clip(a,0,255).astype('uint8')).save(O+n+'.jpg',quality=q)
n=1024; y,x=np.mgrid[0:n,0:n]/n
# gỗ: thớ chạy theo u
warp=noise(n,1.1,4)*.075+noise(n,5,14)*.02
ring=.5+.5*np.sin(2*np.pi*(y*9+warp*7)); ring=ring**1.6
fib=noise(n,7,190); fib2=noise(n,18,330); big=noise(n,2,4)
c=mix(hx('#e0ac76'),hx('#ad7443'),ring*.62+.16+fib*.10+big*.07); c*=(1+fib2*.045+np.minimum(fib,0)*.05)[...,None]
sv('go',c)
# gạch bông 2x2 viên: cánh hoa bốn góc ghép thành hoa lớn
def tile():
    m=512; im=Image.new('RGB',(m*2,m*2),'#e2d3b4'); d=ImageDraw.Draw(im)
    def C(cx,cy,r,col): d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=col)
    for i in range(3):
        for j in range(3):
            C(i*m,j*m,238,'#4d7672'); C(i*m,j*m,216,'#e2d3b4'); C(i*m,j*m,196,'#b2563c')
            for k in range(8):
                a=k*np.pi/4; p=[(i*m+np.cos(a+s)*r,j*m+np.sin(a+s)*r) for r,s in [(26,0),(104,-.27),(178,0),(104,.27)]]; d.polygon(p,fill='#ead9b6')
                p=[(i*m+np.cos(a+s)*r,j*m+np.sin(a+s)*r) for r,s in [(60,0),(104,-.11),(142,0),(104,.11)]]; d.polygon(p,fill='#4d7672')
            C(i*m,j*m,30,'#c98f3e')
    for i in range(2):
        for j in range(2):
            cx,cy=i*m+m/2,j*m+m/2
            for r,col in [(96,'#4d7672'),(76,'#e2d3b4'),(56,'#b2563c'),(22,'#ead9b6')]: d.polygon([(cx-r,cy),(cx,cy-r),(cx+r,cy),(cx,cy+r)],fill=col)
    return im.filter(ImageFilter.GaussianBlur(1.6))
t=np.asarray(tile(),float); t=t*(1+noise(n,60,60)*.030+noise(n,5,5)*.045)[...,None]; t=mix(t,hx('#b9a184'),np.clip(noise(n,9,9)*.16+noise(n,120,120)*.05,0,.4))
g=np.minimum(np.minimum((x*2)%1,1-(x*2)%1),np.minimum((y*2)%1,1-(y*2)%1))*512; t=mix(t,hx('#6d5a49'),np.clip(1-(g-1.6)/2.2,0,1)*.85); t=t*.86+hx('#e2d3b4')*.14; sv('gach',t)
# vải dệt
m=512; Y,X=np.mgrid[0:m,0:m]; a=np.sin(X*2*np.pi/8); b=np.sin(Y*2*np.pi/8); ck=((X//8+Y//8)%2)
w=np.where(ck,np.abs(np.sin(X*np.pi/8)),np.abs(np.sin(Y*np.pi/8)))
sv('vai',(232-34*(1-w)+noise(m,90,90)*6+noise(m,4,4)*5)[...,None]*np.ones(3))
# chiếu cói: sợi ngang, viền và hoa đỏ xanh
r=.5+.5*np.cos(y*2*np.pi*128); s=mix(hx('#d9bd7a'),hx('#9d7a3c'),(1-r)*.75+noise(n,14,260)*.13); s*=(1+.10*np.sin(x*2*np.pi*48))[...,None]
im=Image.new('L',(n,n),0); im2=Image.new('L',(n,n),0); d=ImageDraw.Draw(im); e=ImageDraw.Draw(im2)
for i in range(3):
    for j in range(3):
        cx,cy=i*512+(256 if j%2 else 0),j*512
        for k in range(8):
            q=k*np.pi/4; d.polygon([(cx+np.cos(q+z)*rr,cy+np.sin(q+z)*rr) for rr,z in [(20,0),(62,-.3),(96,0),(62,.3)]],fill=255)
        for k in range(4):
            q=k*np.pi/2+np.pi/4; e.polygon([(cx+np.cos(q+z)*rr,cy+np.sin(q+z)*rr) for rr,z in [(92,0),(124,-.16),(168,0),(124,.16)]],fill=255)
s=mix(s,s*np.array([.92,.40,.34]),np.asarray(im,float)/255*.85); s=mix(s,s*np.array([.42,.66,.50]),np.asarray(im2,float)/255*.85); sv('chieu',s)
# chăn hoa: nền trung tính để nhuộm màu
im=Image.new('RGB',(n,n),'#c9c9c9'); d=ImageDraw.Draw(im)
def flower(cx,cy,r,ro,cols):
    for ox in (-n,0,n):
        for oy in (-n,0,n):
            X0,Y0=cx+ox,cy+oy
            if not(-200<X0<n+200 and -200<Y0<n+200): continue
            for k in range(3):
                q=ro+k*2.1+.5; d.polygon([(X0+np.cos(q+z)*rr*r,Y0+np.sin(q+z)*rr*r) for rr,z in [(.7,0),(1.3,-.26),(1.85,0),(1.3,.26)]],fill='#8fae93')
            for lay,(sc,col) in enumerate(zip((1,.72,.42),cols)):
                for k in range(6):
                    q=ro+k*np.pi/3+lay*.5; px,py=X0+np.cos(q)*r*sc*.55,Y0+np.sin(q)*r*sc*.55; h=r*sc*.46; d.ellipse([px-h,py-h,px+h,py+h],fill=col)
            d.ellipse([X0-r*.16,Y0-r*.16,X0+r*.16,Y0+r*.16],fill='#f3d27a')
pts=[]
for _ in range(900):
    r0=rng.choice([88,64,40]); p=rng.random(2)*n
    if all(np.hypot(*(np.minimum(abs(p-q[:2]),n-abs(p-q[:2]))))>(r0+q[2])*1.25 for q in pts): pts.append((*p,r0))
for i,p in enumerate(pts): flower(p[0],p[1],p[2],rng.random()*6,[('#f6ece2','#f1c9c0','#e79a92'),('#f3b9a8','#ee9486','#d9695f'),('#ffffff','#f7e6c4','#efc98c')][i%3])
sv('hoa',np.asarray(im.filter(ImageFilter.GaussianBlur(1.4)),float)*(1+noise(n,300,300)*.03+.05*np.sin(x*2*np.pi*128)*np.sin(y*2*np.pi*128))[...,None])
# vôi tường quét chổi
sv('voi',(236+noise(n,5,3)*5+noise(n,26,12)*3+noise(n,140,60)*2.2-np.clip(noise(n,7,9)-1.5,0,1)*16)[...,None]*np.array([1,.99,.965]))
# gạch men ốp bếp
gx,gy=(x*4)%1,(y*8+0)%1; gx=((x*4+.5*(np.floor(y*8)%2))%1); q=np.minimum(np.minimum(gx,1-gx)*256,np.minimum(gy,1-gy)*128); tn=rng.random((8,4)); tv=tn[(np.floor(y*8)%8).astype(int),(np.floor(x*4+.5*(np.floor(y*8)%2))%4).astype(int)]
sv('men',mix((232+tv*14+noise(n,6,6)*3)[...,None]*np.array([1,1,.97]),hx('#a39a8c'),1-np.clip((q-3)/4,0,1)))
# tranh, áp phích, giấy: ô 4x4, mỗi ô 512
A=Image.new('RGB',(2048,2048),'#efe7d6'); F=glob.glob(R+'assets/fonts/*Bold.ttf')[0]
def ft(s): return ImageFont.truetype(F,s)
def cell(i,j,fn):
    c=Image.new('RGB',(512,512),'#efe7d6'); fn(ImageDraw.Draw(c),c); A.paste(c,(i*512,j*512))
def T(d,xy,s,z,col,a='mm'): d.text(xy,s,font=ft(z),fill=col,anchor=a)
def ball(d,c):
    d.rectangle([0,0,512,512],fill='#b3262b'); [d.polygon([(256,300),(256+900*np.cos(k*.349),300+900*np.sin(k*.349)),(256+900*np.cos(k*.349+.17),300+900*np.sin(k*.349+.17))],fill='#c93a34') for k in range(18)]
    d.ellipse([136,170,376,410],fill='#f6f1e4'); d.regular_polygon((256,290,46),5,fill='#23252b')
    for k in range(5): q=k*2*np.pi/5-np.pi/2; d.regular_polygon((256+104*np.cos(q),290+104*np.sin(q),24),5,rotation=36,fill='#23252b'); d.line([256+46*np.cos(q),290+46*np.sin(q),256+84*np.cos(q),290+84*np.sin(q)],fill='#23252b',width=5)
    T(d,(256,84),'ĐỘI BÓNG XÓM TRỌ',42,'#ffe08a'); T(d,(256,462),'VÔ ĐỊCH NGÕ 2024',36,'#fff3d6')
cell(0,0,ball)
def hills(d,c):
    d.rectangle([0,0,512,512],fill='#f2c48b'); d.ellipse([170,90,350,270],fill='#e9683c')
    for k,(b,col) in enumerate([(300,'#c98a6a'),(350,'#8c7a68'),(405,'#4f6f5e'),(455,'#2f4f45')]): d.polygon([(0,512)]+[(i,b+34*np.sin(i/70+k*1.7)+14*np.sin(i/27+k)) for i in range(0,520,8)]+[(520,512)],fill=col)
cell(1,0,hills)
def leaf(d,c):
    d.rectangle([0,0,512,512],fill='#f3ead6'); d.line([256,460,256,70],fill='#4b6b45',width=7)
    for k in range(7):
        for s in(-1,1): yy=410-k*48; q=(150-k*13); d.polygon([(256,yy),(256+s*q*.45,yy-62),(256+s*q,yy-74),(256+s*q*.62,yy-18)],fill='#5d8454' if s>0 else '#4b7048')
cell(2,0,leaf)
def fam(d,c):
    d.rectangle([0,0,512,300],fill='#a9cfe0'); d.rectangle([0,300,512,512],fill='#8fae5c'); d.polygon([(30,300),(150,170),(270,300)],fill='#b0523a'); d.rectangle([60,300,240,390],fill='#ecd9a8')
    for x0,h,col,hc in [(200,150,'#7b5a8c','#8d8a84'),(290,170,'#4d6b8a','#2a2320'),(375,120,'#d9655f','#1d1917')]: d.rounded_rectangle([x0-38,512-h,x0+38,540],24,fill=col); d.ellipse([x0-30,512-h-58,x0+30,512-h+4],fill='#e3b08a'); d.pieslice([x0-33,512-h-64,x0+33,512-h],180,360,fill=hc)
cell(3,0,fam)
def notes(d,c):
    d.rectangle([0,0,512,512],fill='#b88a55')
    for i,(a,b,col,l) in enumerate([(20,24,'#fff1a8',['Tiền phòng','mùng 5!']),(270,18,'#bfe3ff',['Vé xe về quê','29 Tết']),(30,270,'#ffd0d6',['Gọi cho mẹ','mỗi tối']),(268,262,'#d6f2c4',['Mua bánh chưng','2 cặp'])]): d.rectangle([a+6,b+8,a+226,b+226],fill='#8a6338'); d.rectangle([a,b,a+220,b+218],fill=col); [T(d,(a+110,b+84+k*50),s,27,'#3b3a44') for k,s in enumerate(l)]; d.ellipse([a+100,b+8,a+120,b+28],fill='#d4342c')
cell(0,1,notes)
def cert(d,c):
    d.rectangle([0,0,512,512],fill='#fdf6e0'); d.rectangle([22,22,490,490],outline='#c8962e',width=10); T(d,(256,120),'GIẤY KHEN',58,'#c4242c'); T(d,(256,200),'Học sinh giỏi lớp 9',32,'#3a2c28'); [d.line([110,260+k*40,402,260+k*40],fill='#a99c84',width=4) for k in range(3)]; d.ellipse([330,370,430,470],fill='#d2453d')
cell(1,1,cert)
def mapp(d,c):
    d.rectangle([0,0,512,512],fill='#e9e2cc'); d.line([(512,40),(400,150),(420,300),(512,420)],fill='#8fc0d6',width=52); d.ellipse([110,50,230,150],fill='#8fc0d6')
    r=np.random.default_rng(3)
    for k in range(14): a=r.integers(0,512,2); d.line([a[0],0,a[1],512],fill='#ffffff',width=7) if k%2 else d.line([0,a[0],512,a[1]],fill='#ffffff',width=7)
    d.line([(60,512),(180,300),(330,220),(300,0)],fill='#f0b24a',width=11); d.ellipse([236,240,268,272],fill='#d4342c'); T(d,(256,484),'BẢN ĐỒ HÀ NỘI',34,'#5b4a3a')
cell(2,1,mapp)
def carton(d,c):
    d.rectangle([0,0,512,512],fill='#d8862c'); d.rectangle([0,150,512,362],fill='#c4242c'); T(d,(256,235),'MÌ TÔM',84,'#fff3c4'); T(d,(256,315),'vị chua cay · 30 gói',34,'#fff3c4')
cell(3,1,carton)
def box(d,c):
    d.rectangle([0,0,512,512],fill='#1f8a5a'); d.rectangle([0,190,512,322],fill='#f3efe2'); T(d,(256,256),'GIAO NHANH',68,'#1f7a50')
cell(0,2,box)
def door(d,c):
    d.rectangle([0,0,512,512],fill='#f1ead8'); T(d,(256,256),'204',190,'#7a4636')
cell(1,2,door)
def cab(d,c):
    d.rectangle([0,0,512,512],fill='#fff'); 
    for k,col in enumerate(['#d64a3a','#e9a23b','#3f7dc4','#3f9d6a']): d.rectangle([0,k*128,512,k*128+128],fill=col); T(d,(256,k*128+64),['QUẦN ÁO','TẤT','GIẤY TỜ','LINH TINH'][k],50,'#fff8e6')
cell(2,2,cab)
def cal(d,c):
    d.rectangle([0,0,512,512],fill='#fbf8ef'); d.rectangle([0,0,512,104],fill='#c4242c'); T(d,(256,54),'LỊCH TẾT',48,'#ffe9b0')
cell(3,2,cal)
A=A.resize((1536,1536),Image.LANCZOS); A.save(O+'tranh.jpg',quality=90)
