"""Deneme: iri türlere yapay zekâ homurtusu katmanı. Asıl sesleri değiştirmez (ses/katman-deneme/)."""
import os,sys,json,numpy as np,subprocess
from motor import *
ai=parcalar(oku('ses/yz-deneme/iri_hayvan_homurtu.ogg'),tonal=False,mn=.5,mx=1.8,adet=3)
T=json.load(open('ses/arac/turler.json'))
etci=sorted([k for k,v in T.items() if v['bes']!='ot'],key=lambda k:-T[k]['kg'])[0]
secim=['lessemsaurus','plateosaurus',etci]
os.makedirs('ses/katman-deneme',exist_ok=True); os.makedirs('/home/claude/ses-is/kat',exist_ok=True)
liste=[]
for i,t in enumerate(secim):
    for j,d in enumerate(['cagri','tehdit']):
        x=oku(f'ses/turler/{t}/{d}_1.ogg'); n=len(x)
        a=ai[(i+j)%len(ai)]
        oran={'lessemsaurus':.78,'plateosaurus':.95}.get(t,1.05)
        k=kaydir(a,oran,[1,1.04,.94] if d=='cagri' else [.96,1.08,.9],n)
        k=temizle(suz(k,900,'lowpass',6),(45,900),1.6)[:n]; k=np.pad(k,(0,n-len(k)))
        e=zarf(x)
        k=duz(k*e**1.2)*np.abs(x).max()
        y=bitir(hoparlor(x+.5*k,.15))
        yaz(y,f'ses/katman-deneme/{t}_{d}.ogg')
        liste.append((t,d,x,y))
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
W='/home/claude/ses-is/kat'
klip=[];
for s,(t,d,x,y) in enumerate(liste):
    ad=f"{t.capitalize()} · {'çağrı' if d=='cagri' else 'tehdit'}"
    for m,(v,etk) in enumerate([(x,'ESKİ'),(y,'YENİ (katmanlı)')]):
        fig,ax=plt.subplots(figsize=(7.2,4),dpi=100,facecolor='#111')
        ax.specgram(v,Fs=SR,NFFT=1024,noverlap=768,cmap='magma',vmin=-110,vmax=-20); ax.set_ylim(0,4000); ax.axis('off')
        ax.set_title(f'{ad}  —  {etk}',color='#fff',fontsize=16); fig.tight_layout()
        fig.savefig(f'{W}/{s}{m}.png',facecolor='#111'); plt.close(fig)
        yaz(np.concatenate([v,np.zeros(int(.7*SR))]),f'{W}/{s}{m}.ogg')
        subprocess.run(f"ffmpeg -v error -y -loop 1 -i {W}/{s}{m}.png -i {W}/{s}{m}.ogg -shortest -r 25 -c:v libx264 -pix_fmt yuv420p -c:a aac -b:a 128k {W}/{s}{m}.mp4",shell=True,check=True)
        klip.append(f"file '{W}/{s}{m}.mp4'")
open(f'{W}/l.txt','w').write('\n'.join(klip))
subprocess.run(f"ffmpeg -v error -y -f concat -safe 0 -i {W}/l.txt -c copy {W}/karsilastirma.mp4 && ffmpeg -v error -y -i {W}/00.png {W}/kapak.jpg",shell=True,check=True)
from PIL import Image
L=Image.new('RGB',(1440,2400),'#111')
for s in range(6):
    for m in range(2): L.paste(Image.open(f'{W}/{s}{m}.png').convert('RGB'),(m*720,s*400))
L.save(f'{W}/levha.png')
for t,d,x,y in liste:
    low=lambda v:float((np.abs(np.fft.rfft(v))**2)[np.fft.rfftfreq(len(v),1/SR)>200].sum()/(np.abs(np.fft.rfft(v))**2).sum())
    print(t,d,'sure',round(len(x)/SR,2),round(len(y)/SR,2),'tepe',round(float(np.abs(y).max()),2),'>200Hz',round(low(x),2),'->',round(low(y),2),'benzerlik',round(float(np.corrcoef(x[:min(len(x),len(y))],y[:min(len(x),len(y))])[0,1]),2))
