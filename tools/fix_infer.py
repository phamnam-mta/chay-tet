import re,subprocess,sys
# Chạy Godot (headless), gom lỗi "Cannot infer the type", đổi ":=" thành "=" ở đúng dòng; in các lỗi còn lại.
root=sys.argv[1]
for it in range(20):
    r=subprocess.run(["timeout","60","godot","--headless","--quit-after","3"],capture_output=True,text=True,cwd=root)
    out=r.stdout+r.stderr
    errs=re.findall(r'Cannot infer the type of "(\w+)".*?\n\s+at: GDScript::reload \(res://([^:]+):(\d+)\)',out)
    fixed=0
    for var,path,line in set(errs):
        p=root+"/"+path; L=open(p).read().split("\n"); i=int(line)-1
        if ":=" in L[i]:
            L[i]=L[i].replace(" := "," = ",1); fixed+=1
            open(p,"w").write("\n".join(L))
    print("pass",it,"fixed",fixed)
    if fixed==0: break
print("\n".join(l for l in out.split("\n") if "ERROR" in l or "at:" in l or "Error" in l)[-4000:])
