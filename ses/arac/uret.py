import numpy as np, soundfile as sf, subprocess, os, json, zlib
from scipy.signal import butter, sosfilt, resample_poly
from fractions import Fraction
SR=44100; H="/home/claude/ses-is/ham"; C="/home/claude/ses-is/cikti"
def oku(n):
    r=subprocess.run(["ffmpeg","-v","error","-i",f"{H}/{n}.mp3","-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True)
    return np.frombuffer(r.stdout,np.float32).astype(float)
def flt(x,f,t,o=4): return sosfilt(butter(o,f,t,fs=SR,output="sos"),x)
from scipy.signal import stft, istft
BANT={"kaz_tisla":(500,9000),"kaz_tisla2":(500,9000),"devekusu":(80,6000),"kumru":(250,2500),"guvercin":(200,3000),"baykus":(150,1500),"sahin":(1100,7000),"kirlangic":(1500,9000)}
def temizle(x,ad):
    x=flt(x,list(BANT[ad]),"bandpass",6)
    if len(x)<SR: return x
    _,_,Z=stft(x,SR,nperseg=1024,noverlap=768); M=np.abs(Z)
    n=np.percentile(M,25,axis=1,keepdims=True)
    G=np.clip((M-2.2*n)/(M+1e-12),.03,1)
    from scipy.ndimage import uniform_filter
    _,y=istft(Z*uniform_filter(G,(3,3)),SR,nperseg=1024,noverlap=768); return y[:len(x)]
def olaylar(x,ad,mn=0.18,mx=2.2):
    h=int(.02*SR)
    e=np.array([np.sqrt(np.mean(x[i:i+h]**2)) for i in range(0,len(x)-h,h)])
    esik=max(np.percentile(e,20)*3,e.max()*.10)
    out=[]; i=0
    while i<len(e):
        if e[i]>esik:
            j=i; sus=0
            while j<len(e) and sus<6 and (j-i)*.02<mx:
                sus=sus+1 if e[j]<esik*.6 else 0; j+=1
            a,b=max(0,i*h-h),min(len(x),(j-sus+2)*h); p=x[a:b]
            if (b-a)/SR>=mn:
                P=np.abs(np.fft.rfft(p))**2+1e-12
                duz=np.exp(np.mean(np.log(P)))/P.mean()
                ton=1 if "tisla" in ad else max(.02,1-duz*6)
                out.append((float(e[i:j].max()*ton*min(1,(b-a)/SR/.5)),p.copy()))
            i=j
        else: i+=1
    if not out: out=[(1,x[:int(mx*SR)].copy())]
    out.sort(key=lambda t:-t[0])
    return [o[1]/(np.abs(o[1]).max()+1e-9) for o in out[:4]]
def uzat(x,sn):  # kısa tıslamayı yumuşak geçişle uzat
    while len(x)<sn*SR:
        k=len(x)//2; r=np.linspace(0,1,k)
        x=np.concatenate([x[:-k],x[-k:]*np.sqrt(1-r)+x[len(x)//5:len(x)//5+k]*np.sqrt(r),x[len(x)//5+k:]])
    return x
def perde(x,r):  # r<1: daha pes ve daha uzun
    f=Fraction(1/r).limit_denominator(60); return resample_poly(x,f.numerator,f.denominator)
def uc(x,g=.008,c=.08):
    n,m=min(int(g*SR),len(x)//3),min(int(c*SR),len(x)//2); x=x.copy()
    x[:n]*=np.linspace(0,1,n); x[-m:]*=np.linspace(1,0,m)**1.5; return x
def zarf(x):
    return np.maximum(flt(np.abs(x),18,"lowpass",2),0)
def boy(x,sn):
    n=int(sn*SR)
    return uc(x[:n],.008,min(.25,sn*.35)) if len(x)>n else x
def karistir(parcalar):
    n=max(int(b*SR)+len(x) for x,g,b in parcalar); o=np.zeros(n)
    for x,g,b in parcalar:
        a=int(b*SR); o[a:a+len(x)]+=uc(x)*g
    return o
def rms1(x): return x/(np.sqrt(np.mean(x**2))+1e-9)*.2
def puruz(x,hz,d,rng):  # boğaz titreşimi
    t=np.arange(len(x))/SR; k=flt(rng.standard_normal(len(x)),6,"lowpass",2); k/=np.abs(k).max()+1e-9
    return x*(1-d+d*np.abs(np.sin(np.pi*hz*t+3*np.cumsum(k)/SR*8))**.7)
def govde(x,f0,egri,rng):  # ağzı kapalı alçak uğultu: kaydın zarfını izleyen göğüs sesi
    n=len(x); e=zarf(x); e/=e.max()+1e-9
    f=f0*np.interp(np.linspace(0,1,n),np.linspace(0,1,len(egri)),egri)*(1+.012*np.sin(2*np.pi*5*np.arange(n)/SR))
    p=2*np.pi*np.cumsum(f)/SR
    s=np.sin(p)+.5*np.sin(2*p+.4)+.28*np.sin(3*p)+.14*np.sin(5*p)
    return s*e**.8
def nefes(x,lo,hi,rng):
    e=zarf(x); e/=e.max()+1e-9
    return flt(rng.standard_normal(len(x)),[lo,hi],"bandpass",2)*e
def bitir(x,tepe_rms=-18):
    x=flt(x,28,"highpass",2); x=x-x.mean()
    nz=np.where(np.abs(x)>np.abs(x).max()*.006)[0]; x=x[nz[0]:nz[-1]+1]
    x=uc(x,.005,.06)
    x*=10**(tepe_rms/20)/(np.sqrt(np.mean(x**2))+1e-9)
    return np.tanh(x/.85)*.85
S={n:olaylar(temizle(oku(n),n),n) for n in ["kaz_tisla","kaz_tisla2","devekusu","kumru","guvercin","baykus","sahin","kirlangic"]}
print({k:len(v) for k,v in S.items()})
def al(ad,i): return S[ad][i%len(S[ad])].copy()
TUR={
 "coelophysis":dict(ad="Coelophysis (küçük etçil)",ses=.78,agir=False),
 "plateosaurus":dict(ad="Plateosaurus (iri otçul)",ses=.36,agir=True)}
DAV=["cagri","alarm","tehdit","saldiri","aci","olum","yavru","kur"]
def yap(t,d,v):
    p=TUR[t]; rng=np.random.default_rng(zlib.crc32(f"{t}/{d}/{v}".encode()))
    r=p["ses"]*[1.0,.92,1.09][v]; A=p["agir"]
    if not A:  # küçük, çevik: şahin, kırlangıç, kaz
        if d=="cagri":
            a=perde(al("sahin",v),r); b=perde(al("sahin",v+1),r*1.06); x=karistir([(a,1,0),(b,.65,len(a)/SR*.8)]); x=boy(x,1.6)
        elif d=="alarm":
            k=boy(perde(al("kirlangic",v),r*.9),.22); x=karistir([(perde(k,1+.04*i),1-.08*i,i*(.2+.02*v)) for i in range(3+v)])
        elif d=="tehdit":
            h=boy(uzat(perde(al("kaz_tisla2",v),r*.9),[1.3,1.6,1.1][v]),[1.3,1.6,1.1][v]); g=puruz(govde(h,120*r,[1,.9,.95,.8],rng),28,.7,rng); x=rms1(h)+rms1(g)*.45
        elif d=="saldiri":
            a=boy(perde(al("sahin",v+2),r*.85),.7); h=boy(perde(al("kaz_tisla",v),r),.5); x=karistir([(rms1(h),.7,0),(rms1(puruz(a,38,.55,rng)),1,.12)])
        elif d=="aci":
            a=boy(perde(al("kirlangic",v+2),r*.8),.55); x=karistir([(a,1,0),(perde(a,.86)[:int(.3*SR)],.6,len(a)/SR+.05*v)])
        elif d=="olum":
            a=boy(perde(al("sahin",v),r*.7),.9); b=boy(perde(al("kirlangic",v+3),r*.6),.7); n=boy(perde(al("kaz_tisla2",v),r*.7),1.0)
            x=karistir([(a,1,0),(b,.55,len(a)/SR*.85),(flt(n,2500,"lowpass"),.35,len(a)/SR+.35)]); x*=np.linspace(1,.35,len(x))
        elif d=="yavru":
            k=boy(perde(al("kirlangic",v+1),1.22+.08*v),.13); x=karistir([(perde(k,1+.07*(i%2)),.9,i*.24) for i in range(2+v)])
        else:
            k=boy(perde(al("kumru",v),r*1.25),.5); x=karistir([(k,1,i*.55) for i in range(2+(v%2))]); x=flt(x,3500,"lowpass")
    else:  # iri otçul: ağzı kapalı, pes; kumru, güvercin, baykuş, devekuşu
        f=[62,56,68][v]
        def ug(kay,i,sn,egri,rr=1.0):
            a=boy(perde(al(kay,i),r*rr),sn); g=govde(a,f,egri,rng); return rms1(flt(a,900,"lowpass"))*.8+rms1(g)
        if d=="cagri":
            a=ug("baykus",v,2.2,[.85,1.1,1,.82]); b=ug("kumru",v,1.6,[1,1.05,.8]); x=karistir([(a,1,0),(b,.75,len(a)/SR*.82)])
        elif d=="alarm":
            a=boy(perde(al("devekusu",0),r*1.5*[1,.93,1.07][v]),.5); g=govde(a,f*1.7,[1.2,.9],rng); k=rms1(a)+rms1(g)*.8
            x=karistir([(k,1-.1*i,i*(.46+.03*v)) for i in range(2+(v>0))])
        elif d=="tehdit":
            h=boy(uzat(perde(al("kaz_tisla2",v),r*1.15),[2.0,2.4,1.7][v]),[2.0,2.4,1.7][v]); g=puruz(govde(h,f*.85,[.9,1,1.05,.85],rng),22,.8,rng); x=rms1(g)+rms1(h)*.55
        elif d=="saldiri":
            a=ug("guvercin",v,1.1,[.8,1.5,1.2,.75],1.15); n=boy(perde(al("devekusu",0),r*1.3),.6); x=karistir([(rms1(n),.8,0),(puruz(a,31,.65,rng),1,.1)])
        elif d=="aci":
            a=ug("guvercin",v+2,1.0,[1.5,2.1,1.2],1.5); x=a+rms1(nefes(a,400,1800,rng))*.18
        elif d=="olum":
            a=ug("baykus",v+2,2.0,[1.3,1,.7,.5]); n=boy(perde(al("kaz_tisla2",v),r*.8),1.6); x=karistir([(a,1,0),(flt(rms1(n),900,"lowpass"),.5,len(a)/SR*.75)]); x*=np.linspace(1,.3,len(x))
        elif d=="yavru":
            k=boy(perde(al("kumru",v+1),1.35+.1*v),.3); x=karistir([(k,1,i*.38) for i in range(2+v%2)])
        else:
            g=ug("kumru",v,1.0,[1,1.12,1,.95]); x=karistir([(g,.7+.15*i,i*(.95+.08*v)) for i in range(3)])
        x=flt(x,2600 if d!="yavru" else 6000,"lowpass",2)
    return bitir(x)
rapor=[]
for t in TUR:
    os.makedirs(f"{C}/{t}",exist_ok=True)
    for d in DAV:
        for v in range(3):
            x=yap(t,d,v); w=f"{C}/{t}/{d}_{v+1}.wav"; sf.write(w,x,SR)
            subprocess.run(["ffmpeg","-v","error","-y","-i",w,"-c:a","libvorbis","-q:a","4",w[:-4]+".ogg"],check=True); os.remove(w)
            F=np.abs(np.fft.rfft(x)); fr=np.fft.rfftfreq(len(x),1/SR)
            rapor.append(dict(tur=t,d=d,v=v+1,sn=round(len(x)/SR,2),agirlik=int((F*fr).sum()/F.sum()),tepe=round(float(np.abs(x).max()),2)))
json.dump(rapor,open(f"{C}/rapor.json","w"))
for r in rapor:
    if r["v"]==1: print(r["tur"][:5],r["d"],r["sn"],"sn",r["agirlik"],"Hz")
print(len(rapor),"ses;",sum(os.path.getsize(f"{C}/{r['tur']}/{r['d']}_{r['v']}.ogg") for r in rapor)//1024,"KB; kısa(<0.15):",[r for r in rapor if r["sn"]<.15])
