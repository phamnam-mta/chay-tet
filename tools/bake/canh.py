# Chất liệu thêm cho các cảnh quán xá, nhà quê: gạch vỉa hè, gạch đỏ, rơm rạ và các biển hiệu.
import numpy as np, os
src=open(os.path.dirname(os.path.abspath(__file__))+'/tex.py').read().split("n=1024; y,x=")[0]; exec(src)
def sv(n,a,q=88): Image.fromarray(np.clip(a,0,255).astype('uint8')).resize((768,768),Image.LANCZOS).save(O+n+'.jpg',quality=q)
n=1024; y,x=np.mgrid[0:n,0:n]/n
def tiles(nx,ny,off,gap):
    r=np.floor(y*ny); fx=(x*nx+off*(r%2))%1; fy=(y*ny)%1
    id=(np.floor(x*nx+off*(r%2))%nx+r*nx).astype(int); e=np.minimum(np.minimum(fx,1-fx)/nx,np.minimum(fy,1-fy)/ny)*n
    return id,np.clip((e-gap)/3,0,1),fx,fy
# gạch vỉa hè hoa vuông, xám hồng
id,m,fx,fy=tiles(5,5,0,2.5); t=rng.random(64)[id%64]
c=mix(hx('#b9b0a4'),hx('#a9988a'),t); g=np.maximum(abs(((fx*3)%1)-.5),abs(((fy*3)%1)-.5)); c*=(1-.16*np.clip((g-.42)/.05,0,1))[...,None]
c*=(1+noise(n,7,7)*.05+noise(n,60,60)*.035)[...,None]; c=mix(c,hx('#6f675e'),np.clip(noise(n,9,9)*.18-.05,0,.4)); c=mix(hx('#5c554d'),c,m); sv('via',c)
# gạch đỏ xây mộc
id,m,fx,fy=tiles(4,13,.5,3); t=rng.random(97)[id%97]; c=mix(hx('#b0603f'),hx('#8a4630'),t); c=mix(c,hx('#cf8a5e'),np.clip(t*3-2.3,0,1)); c*=(1+noise(n,50,50)*.07+noise(n,8,8)*.05)[...,None]; c=mix(hx('#b7a48c'),c,m); sv('do',c)
# rơm rạ, lá cọ lợp
c=mix(hx('#b08a4e'),hx('#6f5230'),.5+noise(n,150,5)*.28); c=mix(c,hx('#dcbd7c'),np.clip(noise(n,240,7)*.4-.2,0,1)); c*=(.72+.4*((y*6)%1))[...,None]; sv('rom',c)
# đất nện, nền xi măng cũ
c=(212+noise(n,5,5)*9+noise(n,40,40)*6+noise(n,160,160)*5)[...,None]*np.array([1,.985,.95]); k=np.clip(noise(n,30,30)-2.6,0,1)[...,None]; c=c*(1-k*.4); sv('nen',c)
# biển hiệu
A=Image.new('RGB',(2048,2048),'#f0e6cf'); F=R+'assets/fonts/'; import glob as G; F=G.glob(F+'*Bold.ttf')[0]
d=ImageDraw.Draw(A)
def T(xy,s,z,col,a='mm',st=0,sc='#000'): d.text(xy,s,font=ImageFont.truetype(F,z),fill=col,anchor=a,stroke_width=st,stroke_fill=sc)
def bien(y0,h,bg,edge,s,z,col,sub,sc):
    d.rectangle([0,y0,2048,y0+h],fill=edge); d.rectangle([14,y0+14,2034,y0+h-14],fill=bg); T((1024,y0+h*.44),s,z,col,st=6,sc=sc); T((1024,y0+h*.82),sub,44,'#fff6dc')
bien(0,320,'#b8232a','#f0c04a','PHỞ BÒ BÀ LỢI',158,'#ffe9a8','Gia truyền · Tái · Chín · Nạm · Gầu','#7a1016')
bien(320,320,'#1f6f4a','#e8d28a','LẨU DÊ ĐẦU NGÕ',152,'#fff1c4','Lẩu dê · Dê tái chanh · Bia hơi lạnh','#0f4028')
bien(640,320,'#c4342c','#ffd98a','CƠM BỤI CÔ TẤM',152,'#fff3d0','Cơm canh nóng · Suất 30.000đ · Mang về','#7a1a14')
def bang(x0,y0,w,h,title,rows,bg='#fdf6e2',hd='#b8232a'):
    d.rectangle([x0,y0,x0+w,y0+h],fill='#8a5a34'); d.rectangle([x0+10,y0+10,x0+w-10,y0+h-10],fill=bg); d.rectangle([x0+10,y0+10,x0+w-10,y0+86],fill=hd); T((x0+w/2,y0+48),title,46,'#ffe9b0')
    for i,(a,b) in enumerate(rows): yy=y0+130+i*(h-160)/len(rows); T((x0+34,yy),a,33,'#2c2622','lm'); T((x0+w-34,yy),b,33,'#b8232a','rm'); d.line([x0+34,yy+26,x0+w-34,yy+26],fill='#d8c8a0',width=2)
bang(0,960,512,560,'THỰC ĐƠN',[('Phở tái','35k'),('Phở chín','35k'),('Phở nạm gầu','40k'),('Quẩy','3k'),('Trứng trần','5k'),('Trà đá','3k')])
bang(512,960,512,560,'MÓN HÔM NAY',[('Thịt kho tàu','30k'),('Đậu sốt cà','25k'),('Cá rán','30k'),('Trứng ốp','25k'),('Rau muống','10k'),('Canh chua','0đ')],hd='#1f5f8a')
bang(1024,960,512,560,'GIÁ LẨU',[('Lẩu nhỏ','250k'),('Lẩu to','350k'),('Dê tái chanh','150k'),('Lạc luộc','20k'),('Bia hơi','12k'),('Bún thêm','10k')],hd='#1f6f4a')
# lịch, chữ phúc, chúc mừng năm mới, trà đá, bia
d.rectangle([1536,960,2048,1520],fill='#c4242c'); d.ellipse([1636,1010,1948,1322],outline='#f3cf72',width=14); T((1792,1166),'TẾT',150,'#ffe08a'); T((1792,1400),'SUM VẦY',80,'#ffe9b0'); [d.ellipse([1560+i*60,1470,1580+i*60,1490],fill='#f3cf72') for i in range(8)]
d.rectangle([0,1520,1024,1784],fill='#c4242c'); T((512,1652),'CHÚC MỪNG NĂM MỚI',78,'#ffe08a',st=3,sc='#7a1016')
d.rectangle([1024,1520,1536,1784],fill='#2f6fa8'); T((1280,1620),'TRÀ ĐÁ',120,'#fff6dc'); T((1280,1724),'nhân trần · kẹo lạc · hướng dương',28,'#d8ecff')
d.rectangle([1536,1520,2048,1784],fill='#e0a21c'); T((1792,1640),'BIA HƠI',110,'#7a2a10'); T((1792,1736),'uống có chừng, đừng lái xe',32,'#5a2410')
d.rectangle([0,1784,512,2048],fill='#d9c08a'); 
for i in range(9): d.rectangle([20+i*54,1800,62+i*54,2032],fill=['#c9483a','#e2b04a','#4d7f9a','#5f8f5a','#e8dcc0'][i%5]); d.rectangle([26+i*54,1850,56+i*54,1890],fill='#fff3d6')
d.rectangle([512,1784,1024,2048],fill='#e9e2cc'); d.polygon([(512,2048),(640,1880),(760,1980),(880,1850),(1024,2000),(1024,2048)],fill='#5f8a6a'); d.ellipse([860,1810,930,1880],fill='#e9683c'); d.rectangle([520,1792,1016,2040],outline='#9a6a3c',width=10)
d.rectangle([1024,1784,1536,2048],fill='#8fbcd4'); d.rectangle([1024,1960,1536,2048],fill='#6f9a4a'); [ (d.rectangle([1090+i*110,2048-h,1150+i*110,2048],fill=c), d.ellipse([1090+i*110,2048-h-52,1150+i*110,2048-h+8],fill='#e3b08a'), d.pieslice([1086+i*110,2048-h-60,1154+i*110,2048-h+6],180,360,fill=hc)) for i,(h,c,hc) in enumerate([(120,'#7b5a8c','#8d8a84'),(140,'#54616b','#6a665f'),(105,'#e8711a','#1d1917'),(80,'#e8607a','#1d1917')])]; d.rectangle([1032,1792,1528,2040],outline='#8a5a34',width=10)
d.rectangle([1536,1784,2048,2048],fill='#f7f2e4'); T((1792,1850),'CẤM ĐỖ XE',64,'#c4242c'); T((1792,1940),'TRƯỚC CỬA',64,'#c4242c'); d.rectangle([1546,1794,2038,2038],outline='#c4242c',width=8)
A.resize((1536,1536),Image.LANCZOS).save(O+'bien.jpg',quality=90)
