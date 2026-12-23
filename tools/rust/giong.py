"""Giọng thu sẵn cho bản Rust.
python3 tools/rust/giong.py voice.json   ghi lại rust/data/giong.txt: tên, số giây, gói (gói theo người nói, bản web tải khi cần)
python3 tools/rust/giong.py --web <đích>  ghi các gói giọng và cảnh nhìn gần cho bản web"""
import os,sys,json,struct,subprocess,shutil
G=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
V=os.path.join(G,'assets','voice'); T=os.path.join(G,'rust','data','giong.txt')
def pack(fs):
    d=[open(os.path.join(V,f+'.mp3'),'rb').read() for f in fs]; o=4+24*len(fs); h=struct.pack('<I',len(fs))
    for f,b in zip(fs,d): h+=bytes.fromhex(f)+struct.pack('<II',o,len(b)); o+=len(b)
    return h+b''.join(d)
if sys.argv[1]=='--web':
    out=sys.argv[2]; os.makedirs(out,exist_ok=True); p={}
    for l in open(T):
        a=l.split(); p.setdefault(a[2],[]).append(a[0])
    for k,fs in p.items(): open(os.path.join(out,f'giong_{k}.wasm'),'wb').write(pack(sorted(fs)))
    D=os.path.join(G,'rust','data')
    for d in ['canh','tieng']:
        for f in os.listdir(os.path.join(D,d)): shutil.copy(os.path.join(D,d,f),os.path.join(out,f'{d}_{f}'+('' if f.endswith('.jpg') else '.wasm')))
    print(len(p),'gói giọng')
else:
    old={l.split()[0]:l.split()[1] for l in open(T)}; n=0; sz={}; o=[]
    for x in json.load(open(sys.argv[1])):
        f=x['file'][:-4]; q=os.path.join(V,x['file'])
        if not os.path.exists(q): continue
        if f not in old: old[f]='%.2f'%float(subprocess.run(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',q],capture_output=True,text=True).stdout)
        k=x['voice']; sz[k]=sz.get(k,0)+os.path.getsize(q); o.append(f"{f} {old[f]} {k}{'%02d'%(sz[k]//900000) if k=='narr' else ''}")
    open(T,'w').write('\n'.join(sorted(o))+'\n'); print(len(o))
