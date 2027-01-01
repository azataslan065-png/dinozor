"""İri türlerin çağrı ve tehdit seslerine yapay zekâ homurtusu katmanı (AZAT 1 Ocak 2027: 'yeni daha iyi').
Çıktı ses/katmanli/; asıl sesler değişmez. Model ticari kullanıma kapalı: yayımlanacak sürümde bu klasör çıkarılır."""
import os,json,subprocess,numpy as np
from motor import *
ai=parcalar(oku('ses/yz-deneme/iri_hayvan_homurtu.ogg'),tonal=False,mn=.5,mx=1.8,adet=3)
T=json.load(open('ses/arac/turler.json'))
iri=sorted([k for k,v in T.items() if v['grup'].startswith('iri') and os.path.isdir(f'ses/turler/{k}')],key=lambda k:-T[k]['kg'])+['herrerasaurus']
ornek=[];kotu=0;n_dosya=0
for i,t in enumerate(iri):
    oran=float(np.clip(1.0*(T[t]['kg']/1050)**-.13,.75,1.12))
    os.makedirs(f'ses/katmanli/{t}',exist_ok=True)
    for j,d in enumerate(['cagri','tehdit']):
        for v in (1,2,3):
            x=oku(f'ses/turler/{t}/{d}_{v}.ogg'); n=len(x)
            r=oran*(1+.06*(v-2))
            k=kaydir(ai[(i+j+v)%len(ai)],r,[1,1.04,.94] if d=='cagri' else [.96,1.08,.9],n)
            k=temizle(suz(k,900,'lowpass',6),(45,900),1.6)[:n]; k=np.pad(k,(0,n-len(k)))
            k=duz(k*zarf(x)**1.2)*np.abs(x).max()
            y=bitir(hoparlor(x+.5*k,.15))
            yaz(y,f'ses/katmanli/{t}/{d}_{v}.ogg'); n_dosya+=1
            z=oku(f'ses/katmanli/{t}/{d}_{v}.ogg')
            if not np.isfinite(z).all() or len(z)<.1*SR or np.abs(z).max()>.99: kotu+=1
            if v==1 and d=='cagri': ornek.append((t,y))
print('tür',len(iri),iri,'dosya',n_dosya,'kusurlu',kotu)
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
W='/home/claude/ses-is/kat'; s=int(np.ceil(len(ornek)/2))
fig,ax=plt.subplots(s,2,figsize=(7.2,1.5*s),dpi=100,facecolor='#111')
for a in ax.flat: a.axis('off')
for a,(t,y) in zip(ax.flat,ornek):
    a.specgram(y,Fs=SR,NFFT=1024,noverlap=768,cmap='magma',vmin=-110,vmax=-20); a.set_ylim(0,3000); a.set_title(t.capitalize(),color='#fff',fontsize=11)
fig.tight_layout(); fig.savefig(f'{W}/iri.png',facecolor='#111')
yaz(np.concatenate([np.concatenate([y,np.zeros(int(.5*SR))]) for t,y in ornek]),f'{W}/iri.ogg')
subprocess.run(f"ffmpeg -v error -y -loop 1 -i {W}/iri.png -i {W}/iri.ogg -shortest -r 10 -vf 'scale=trunc(iw/2)*2:trunc(ih/2)*2' -c:v libx264 -pix_fmt yuv420p -c:a aac -b:a 128k {W}/iri.mp4 && ffmpeg -v error -y -i {W}/iri.png {W}/iri_kapak.jpg",shell=True,check=True)
