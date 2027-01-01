import re,json
s=open("../mu2/kaynak/src/cag/dinolar.js",encoding="utf8").read()
T={k:dict(ad=a.replace("\\'","'"),grup=g,boy=float(L),kg=float(kg),bes=b) for k,a,g,L,kg,b in
   re.findall(r"(\w+):D\('((?:\\'|[^'])*)','(\w+)',([\d.]+),([\d.]+),'(\w+)'",s)}
json.dump(T,open("turler.json","w"),ensure_ascii=False,indent=1)
print(len(T)); print(" ".join(f"{k}:{v['bes']}:{v['kg']:g}" for k,v in T.items()))
