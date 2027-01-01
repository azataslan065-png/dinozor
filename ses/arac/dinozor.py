"""Dinozor tarifleri. Kullanım: python3 dinozor.py <ham kayıt klasörü> <çıktı klasörü> [tür ...]"""
import sys, os, json, zlib, numpy as np
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from motor import *
BURA=os.path.dirname(os.path.abspath(__file__))
TURLER=json.load(open(f"{BURA}/turler.json",encoding="utf8"))
DAV=["cagri","alarm","tehdit","saldiri","aci","olum","yavru","kur"]
# kayıt: (temizleme bandı, temizleme gücü, tonal mı)
KAYIT={"kaz_tisla":((500,8000),1.8,False),"kaz_tisla2":((500,8000),1.8,False),"devekusu":((80,6000),1.5,False),
 "kumru":((250,2500),2.5,True),"guvercin":((200,3000),2.5,True),"baykus":((150,1500),2.5,True),
 "sahin":((1100,5500),3.5,True),"kirlangic":((1500,8000),3.0,True)}
# davranış -> 3 farklı yapı. Hece: (başlangıç sn, süre sn, perde çarpanı, perde eğrisi)
YAPI={
 "cagri":[[(0,1.5,1,[.85,1.15,1.05,.8])],[(0,.6,1.12,[.9,1.2]),(.85,1.0,.9,[1.1,1,.75])],[(0,.28,1,[.9,1.1]),(.4,.28,1.08,[.9,1.15]),(.8,.9,.95,[1,1.25,.8])]],
 "alarm":[[(0,.16,1.1,[1,1.15]),(.24,.16,1.1,[1,1.15]),(.48,.16,1.1,[1,1.15])],[(0,.42,1,[1.35,.8]),(.55,.42,.96,[1.35,.8])],[(0,.1,1.25,[1]),(.15,.1,1.2,[1]),(.3,.1,1.15,[1]),(.45,.1,1.1,[1]),(.62,.35,1,[.9,1.3])]],
 "tehdit":[[(0,1.6,1,[1,1.05,.9])],[(0,.55,.92,[.85,1.1]),(.8,1.3,.88,[1.1,1,.85])],[(0,2.1,.84,[.9,.95,1.2,.8])]],
 "saldiri":[[(0,.6,1.1,[.8,1.5,.9])],[(0,.22,1.2,[1,1.3]),(.3,.6,1.05,[1.4,1,.7])],[(0,.95,.9,[.7,1.1,1.45,1])]],
 "aci":[[(0,.45,1.25,[1.3,1.5,.85])],[(0,.25,1.35,[1.4,1.1]),(.36,.5,1.2,[1.3,.75])],[(0,.9,1.15,[1.1,1.4,1,1.25,.7])]],
 "olum":[[(0,1.4,.95,[1.25,1,.7,.5]),(1.6,.8,.7,[.9,.6])],[(0,.5,1.15,[1.3,.9]),(.75,.6,.9,[1.1,.75]),(1.6,1.1,.7,[1,.55])],[(0,2.4,.85,[1.4,1.15,.95,.7,.45])]],
 "yavru":[[(0,.13,1,[1,1.25]),(.3,.13,1.06,[1,1.25])],[(0,.3,.95,[.85,1.35,1])],[(0,.09,1.1,[1]),(.16,.09,1.16,[1]),(.32,.09,1.05,[1]),(.55,.2,.95,[1.2,.9])]],
 "kur":[[(0,.55,1,[.95,1.1,1]),(.75,.55,1,[.95,1.1,1]),(1.5,.8,.92,[1,1.18,.9])],[(0,1.5,.9,[.8,1.2,.85,1.2,.85])],[(0,.25,1.15,[1]),(.35,.25,1,[1]),(.7,.25,1.15,[1]),(1.05,.7,.88,[1,1.15,.95])]],
}
def aile(t):
    k,b=t["kg"],t["bes"]
    if b=="et": return "kucuk_et" if k<50 else "orta_et"
    return "kucuk_ot" if k<100 else ("orta_ot" if k<700 else "iri_ot")
SEC={ # davranış -> ana kayıt (etçil, küçük otçul, iri otçul)
 "cagri":("sahin","kumru","baykus"),"alarm":("kirlangic","kirlangic","devekusu"),"tehdit":("kaz_tisla2","kaz_tisla2","kaz_tisla2"),
 "saldiri":("sahin","guvercin","guvercin"),"aci":("kirlangic","guvercin","guvercin"),"olum":("sahin","guvercin","baykus"),
 "yavru":("kirlangic","kirlangic","kumru"),"kur":("kumru","kumru","kumru")}
P={}
def hazirla(ham):
    for ad,(bant,guc,tonal) in KAYIT.items():
        x=oku(f"{ham}/{ad}.mp3"); P[ad]=parcalar(temizle(x,bant,guc) if ad!="devekusu" else suz(x,list(bant),"bandpass"),tonal)
def sozum(anahtar): return np.random.default_rng(zlib.crc32(anahtar.encode()))
def yap(tk,d,v):
    t=TURLER[tk]; a=aile(t); kg=t["kg"]; kim=sozum(tk); rng=sozum(f"{tk}/{d}/{v}")
    # türün sabit kimliği: perde, tempo, boğaz tınısı, titreşim
    sapma=kim.uniform(.92,1.09); tempo=kim.uniform(.88,1.14); tini=kim.uniform(0,1); titres=kim.uniform(18,38)
    iri=a in("orta_ot","iri_ot"); et=a.endswith("et")
    oran=float(np.clip(.82*(kg/20)**-.16,.5,1.4))*sapma
    if iri: oran=float(np.clip(.4*(kg/1000)**-.14,.3,.62))*sapma
    f0=float(np.clip(66*(kg/1000)**-.27,38,140))*sapma
    ana=SEC[d][0 if et else (2 if iri else 1)]
    if d=="yavru": oran=float(np.clip(oran*2.1,.85,1.6)); f0*=2.6
    if d=="kur" and not iri: oran*=1.3
    boyut=float(np.clip((kg/50)**.08,.8,1.3))*(.6 if d=="yavru" else 1)
    liste=[]
    for i,(bas,sure,pm,egri) in enumerate(YAPI[d][v]):
        n=int(sure*tempo*boyut*SR)
        src=P[ana][(v*2+i//2+int(tini*5))%len(P[ana])]
        x=kaydir(src,oran*pm,egri,n)
        e=zarf(x)
        if d in("tehdit","aci","olum","saldiri") or sure>.6:  # uzun seslerde hece zarfı
            e=uc(e**.5,.05 if d!="saldiri" else .012,sure*.35)
            x=x*(.35+.65*uc(np.ones(n),.04,sure*.3))
        x=rms(uc(x,.01,min(.12,sure*.4)))
        if iri:
            g=rms(uc(govde(e,f0*pm,egri),.03,sure*.35))
            x=suz(x,1100 if d!="yavru" else 4000,"lowpass")*(.55 if d!="tehdit" else .8)+g
        elif a=="kucuk_ot": x=suz(x,4500,"lowpass",2)
        if a=="orta_et": x=x+rms(govde(e,f0*1.5*pm,egri))*(.5 if d in("tehdit","saldiri","kur") else .22)
        if d=="tehdit":
            x=puruz(x,titres,.6,rng)
            g=puruz(rms(uc(govde(e,(f0 if iri or a=="orta_et" else 125*oran)*pm,egri),.06,sure*.3)),titres,.75,rng)
            x=x*.8+g*(.5 if et else .8)
        if d=="saldiri":
            h=P["kaz_tisla"][0]; x=puruz(x,titres*1.25,.55,rng)
            if i==0: liste.append((rms(kaydir(h,oran*1.5,[1,.9],int(.4*SR))),.55,0))
            bas+=.08
        if d in("aci","olum"): x=x+rms(nefes(e,350,2200 if iri else 3800,rng))*(.16 if d=="aci" else .22)
        guc=1 if d!="olum" else [1,.75,.5][min(i,2)]
        liste.append((x,guc,bas*tempo*max(.75,boyut)))
    x=karistir(liste)
    if d=="olum": x=x*np.linspace(1,.4,len(x))
    x=tepecik(x,(350+tini*500) if iri else (1600+tini*2200),3,.9)
    if iri: x=suz(hoparlor(suz(x,2800 if d!="yavru" else 6000,"lowpass",2),2.4 if f0<80 else 1.4),65,"highpass",3)
    else: x=suz(x,9000,"lowpass",2)
    return bitir(x)
def is_(g):
    tk,cikti=g; rapor=[]
    os.makedirs(f"{cikti}/{tk}",exist_ok=True)
    for d in DAV:
        for v in range(3):
            x=yap(tk,d,v); yaz(x,f"{cikti}/{tk}/{d}_{v+1}.ogg")
            F=np.abs(np.fft.rfft(x))**2; fr=np.fft.rfftfreq(len(x),1/SR)
            rapor.append(dict(tur=tk,d=d,v=v+1,sn=round(len(x)/SR,2),tepe=round(float(np.abs(x).max()),3),
              ust200=round(float(F[fr>200].sum()/F.sum()),3),gecerli=bool(np.isfinite(x).all())))
    return rapor
if __name__=="__main__":
    ham,cikti=sys.argv[1],sys.argv[2]; sec=sys.argv[3:] or list(TURLER)
    hazirla(ham); os.makedirs(cikti,exist_ok=True)
    with Pool(os.cpu_count()) as h: R=sum(h.map(is_,[(t,cikti) for t in sec]),[])
    json.dump(R,open(f"{cikti}/rapor.json","w"))
    s=[r["sn"] for r in R]
    print(len(R),"ses | süre",min(s),"-",max(s),"sn | tepe en çok",max(r["tepe"] for r in R),"| bozuk",sum(not r["gecerli"] for r in R),"| 200 Hz üstü enerji en az",min(r["ust200"] for r in R))
