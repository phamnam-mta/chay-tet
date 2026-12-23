# Chất liệu đường phố, tự vẽ: tường vữa, vỉa hè, nhựa đường (R G: độ nghiêng bề mặt, B: sáng tối, 128 là giữ nguyên) và chùm lá.
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
O=os.path.dirname(os.path.abspath(__file__))+'/../../assets/pho/'; rng=np.random.default_rng(11); n=1024
y,x=np.mgrid[0:n,0:n]/n
def noise(fx,fy,p=1.0):
    w=np.fft.fft2(rng.standard_normal((n,n))); a=np.abs(np.fft.fftfreq(n))*n; X,Y=np.meshgrid(a,a)
    r=np.fft.ifft2(w*np.exp(-((X/fx)**2+(Y/fy)**2)**p)).real; r-=r.mean(); return r/(r.std()+1e-9)
def ss(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def lap(v,s):   # làm mờ khít mép
    f=np.fft.fftfreq(n)*n; X,Y=np.meshgrid(f,f); return np.fft.ifft2(np.fft.fft2(v)*np.exp(-(X*X+Y*Y)*2*(np.pi*s/n)**2)).real
def crack(k,w,wig=.02):  # vết nứt: mép giữa các ô Voronoi, bẻ cong
    P=rng.random((k,2)); wx=x+noise(6,6)*wig+noise(30,30)*wig*.25; wy=y+noise(6,6)*wig+noise(30,30)*wig*.25
    d1=np.full((n,n),9.); d2=d1.copy()
    for p in P:
        dx=np.abs((wx-p[0]+.5)%1-.5); dy=np.abs((wy-p[1]+.5)%1-.5); d=np.hypot(dx,dy)
        d2=np.where(d<d1,d1,np.minimum(d2,d)); d1=np.minimum(d1,d)
    return 1-ss(0,w,d2-d1)
def save(name,h,b,k):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    l=np.sqrt(dx*dx+dy*dy+1); a=np.stack([.5-.5*dx/l,.5+.5*dy/l,np.clip(b,0,1)],-1)
    Image.fromarray((a*255).round().astype('uint8')).save(O+name+'.jpg',quality=93,subsampling=0)
# tường: vữa trát tay, vết nứt chân chim, mảng sơn bong lộ vữa
g=noise(260,260); tr=noise(14,9); big=noise(3,3)
cr=crack(9,.006)*ss(.1,.9,noise(3,3)); pe=ss(1.25,1.4,noise(7,7)+noise(40,40)*.22+noise(150,150)*.06)
h=g*.05+noise(90,90)*.07+tr*.16-cr*.5-pe*.75
b=.5+g*.014+noise(60,60)*.012+big*.03+tr*.012-cr*.17-pe*.075+(ss(.02,.5,lap(pe,3)-pe*.5))*-.03
save('tuong',h,b,1.6)
# vỉa hè 3,2 m: gạch 40 cm, mặt mỗi viên có bốn ô vát, viên cập kênh, mạch đất
T=8; u=x*T; v=y*T; i=u.astype(int); j=v.astype(int); fu=u-i; fv=v-j
r=rng.random((T,T)); tx=(rng.random((T,T))-.5); ty=(rng.random((T,T))-.5); red=rng.random((T,T))<0
e=np.minimum(np.minimum(fu,1-fu),np.minimum(fv,1-fv)); seam=1-ss(.012,.04,e+noise(50,50)*.004)
su=np.abs((fu*2)%1-.5); sv=np.abs((fv*2)%1-.5); sq=np.maximum(su,sv); gro=ss(.38,.44,sq)*(1-ss(.0,.05,e*0+.0))
ring=ss(.20,.225,np.hypot(su,sv))*(1-ss(.265,.29,np.hypot(su,sv)))
h=-seam*1.6-gro*.42-ring*.22+(tx[j,i]*(fu-.5)+ty[j,i]*(fv-.5))*2.2+noise(200,200)*.07
bc=crack(26,.004,.01)*(r[j,i]<.16); h-=bc*.8
sp=ss(2.3,2.6,noise(60,60))
b=.5+(r[j,i]-.5)*.16-seam*.22-gro*.07-ring*.04-bc*.16+noise(180,180)*.018+noise(8,8)*.03-sp*.12-(1-ss(0,.16,e))*.05
save('via',h,b,1.5)
# nhựa đường 4 m: đá dăm, đường nứt, vệt nhựa trám
st=noise(330,330); st2=noise(150,150); cr=crack(7,.0045,.03)*ss(-.1,.5,noise(4,4)); tar=crack(3,.010,.05)*ss(.3,.7,noise(2,2))
al=crack(150,.0025,.004)*ss(1.2,1.7,noise(5,5))
h=ss(-.2,1.6,st)*.42+st2*.06-cr*.8-al*.6
b=.47+ss(.7,2.2,st)*.17-ss(.6,2.,-st)*.10+st2*.014+noise(5,5)*.028-cr*.2-al*.17-tar*.12
save('nhua',h,b,1.5)
# chùm lá: bốn kiểu, mỗi kiểu một ô
S=1024; im=Image.new('RGBA',(S,S),(70,84,44,0))
def leaf(d,cx,cy,a,L,W,c):
    ax=np.array([np.cos(a),np.sin(a)]); ay=np.array([-ax[1],ax[0]]); t=np.linspace(0,1,9); w=np.sin(t**.85*np.pi)*W
    P=np.array([cx,cy])+np.outer(t*L,ax); up=P+w[:,None]*ay; dn=P-w[:,None]*ay
    d.polygon([tuple(p) for p in np.vstack([up,P[::-1]])],fill=tuple(int(q*1.10) for q in c)+(255,)); d.polygon([tuple(p) for p in np.vstack([dn,P[::-1]])],fill=tuple(int(q*.86) for q in c)+(255,))
    d.line([tuple(P[0]),tuple(P[-1])],fill=tuple(min(255,int(q*1.28)) for q in c)+(255,),width=2)
for q in range(4):
    m=S//2; c=Image.new('RGBA',(m,m),(96,112,62,0)); d=ImageDraw.Draw(c)
    for k in range(6):       # cành nhỏ
        a=rng.random()*6.28; d.line([(m/2,m/2),(m/2+np.cos(a)*m*.33,m/2+np.sin(a)*m*.33)],fill=(92,76,52,255),width=4)
    N=[46,40,52,44][q]
    for k in range(N):
        f=(k+1)/N; rr=(1-f)**.6*m*.33; a=rng.random()*6.28; L=m*rng.uniform(.13,.19); W=L*rng.uniform(.20,.27)
        g=.62+.42*f+rng.uniform(-.08,.08); col=np.array([128,150,74])*g*np.array([rng.uniform(.9,1.15),1,rng.uniform(.8,1.1)])
        leaf(d,m/2+np.cos(a)*rr,m/2+np.sin(a)*rr,a+rng.uniform(-.8,.8),L,W,np.clip(col,0,190))
    im.paste(c,((q%2)*m,(q//2)*m))
im=im.resize((512,512),Image.LANCZOS); a=np.asarray(im).copy()
# màu loang ra ngoài mép để không viền sáng khi thu nhỏ
al=a[...,3:4]/255.; bl=np.asarray(Image.fromarray(np.clip(a[...,:3]*al,0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(9)),float); ba=np.asarray(Image.fromarray((al[...,0]*255).astype('uint8')).filter(ImageFilter.GaussianBlur(9)),float)[...,None]/255
a[...,:3]=np.where(al>.6,a[...,:3],np.clip(bl/np.maximum(ba,.05),0,200)); Image.fromarray(a).save(O+'la.png')
