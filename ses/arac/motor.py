"""Genel ses motoru: kayıt temizleme, parça seçme, perde kaydırma, katman, bitirme.
Herhangi bir projede kullanılabilir; dinozora özgü hiçbir şey içermez."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt, stft, istft, iirpeak, lfilter
from scipy.ndimage import uniform_filter
SR=44100
def oku(yol):
    r=subprocess.run(["ffmpeg","-v","error","-i",yol,"-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True)
    return np.frombuffer(r.stdout,np.float32).astype(float)
def yaz(x,yol,q=3):
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","1","-i","-","-c:a","libvorbis","-q:a",str(q),yol],input=x.astype(np.float32).tobytes(),check=True)
def suz(x,f,tip,o=4): return sosfilt(butter(o,f,tip,fs=SR,output="sos"),x)
def duz(x): return x/(np.abs(x).max()+1e-9)
def rms(x,h=.2): return x/(np.sqrt(np.mean(x**2))+1e-9)*h
def temizle(x,bant,guc=2.2):
    x=suz(x,list(bant),"bandpass",6)
    if len(x)<SR: return x
    _,_,Z=stft(x,SR,nperseg=1024,noverlap=768); M=np.abs(Z)
    G=np.clip((M-guc*np.percentile(M,30,axis=1,keepdims=True))/(M+1e-12),.015,1)
    _,y=istft(Z*uniform_filter(G,(3,3)),SR,nperseg=1024,noverlap=768); return y[:len(x)]
def parcalar(x,tonal=True,mn=.18,mx=2.2,adet=5):
    """Kayıttaki en belirgin sesleri ayıklar."""
    h=int(.02*SR)
    e=np.array([np.sqrt(np.mean(x[i:i+h]**2)) for i in range(0,len(x)-h,h)])
    esik=max(np.percentile(e,20)*3,e.max()*.10); out=[]; i=0
    while i<len(e):
        if e[i]<=esik: i+=1; continue
        j=i; sus=0
        while j<len(e) and sus<6 and (j-i)*.02<mx:
            sus=sus+1 if e[j]<esik*.6 else 0; j+=1
        p=x[max(0,i*h-h):min(len(x),(j-sus+2)*h)]
        if len(p)/SR>=mn:
            P=np.abs(np.fft.rfft(p))**2+1e-12
            ton=max(.02,1-np.exp(np.mean(np.log(P)))/P.mean()*6) if tonal else 1
            out.append((float(e[i:j].max()*ton*min(1,len(p)/SR/.5)),duz(p)))
        i=j
    if not out: out=[(1,duz(x[:int(mx*SR)]))]
    out.sort(key=lambda t:-t[0])
    return [o[1] for o in out[:adet]]
def uzat(x,n):
    """Kısa bir sesi dikişsiz geçişlerle n örneğe uzatır."""
    if len(x)>=n: return x[:n]
    k=len(x)//2; r=np.linspace(0,1,k); o=x.copy()
    while len(o)<n:
        bas=len(x)//5
        o=np.concatenate([o[:-k],o[-k:]*np.sqrt(1-r)+x[bas:bas+k]*np.sqrt(r),x[bas+k:]])
    return o[:n]
def kaydir(x,oran,egri,n):
    """Perdeyi 'oran' ile çarpar, süre boyunca 'egri' noktalarını izletir, n örnek üretir."""
    hiz=oran*np.interp(np.linspace(0,1,n),np.linspace(0,1,len(egri)),egri)
    yer=np.cumsum(hiz)
    gerek=int(yer[-1])+2
    return np.interp(yer,np.arange(gerek),uzat(x,gerek))
def uc(x,g=.008,c=.08):
    n,m=min(int(g*SR),len(x)//3),min(int(c*SR),len(x)//2); x=x.copy()
    x[:n]*=np.linspace(0,1,n); x[len(x)-m:]*=np.linspace(1,0,m)**1.5; return x
def zarf(x):
    e=np.maximum(suz(np.abs(x),18,"lowpass",2),0); return e/(e.max()+1e-9)
def govde(e,f0,egri):
    """Zarfı izleyen göğüs uğultusu (ağzı kapalı ses)."""
    n=len(e)
    f=f0*np.interp(np.linspace(0,1,n),np.linspace(0,1,len(egri)),egri)*(1+.012*np.sin(2*np.pi*5*np.arange(n)/SR))
    p=2*np.pi*np.cumsum(f)/SR
    return (np.sin(p)+.6*np.sin(2*p+.4)+.4*np.sin(3*p)+.22*np.sin(4*p)+.16*np.sin(5*p)+.1*np.sin(7*p))*e**.8
def puruz(x,hz,d,rng):
    t=np.arange(len(x))/SR; k=suz(rng.standard_normal(len(x)),6,"lowpass",2); k=duz(k)
    return x*(1-d+d*np.abs(np.sin(np.pi*hz*t+3*np.cumsum(k)/SR*8))**.7)
def nefes(e,alt,ust,rng): return suz(rng.standard_normal(len(e)),[alt,ust],"bandpass",2)*e
def tepecik(x,f,q,k):
    b,a=iirpeak(f,q,fs=SR); return x+k*lfilter(b,a,x)
def hoparlor(x,k=.55):
    """Çok pes sese üst harmonik ekler; telefon hoparlöründe de duyulur."""
    d=duz(suz(x,220,"lowpass"))*np.abs(x).max()
    h=suz(np.abs(d)+np.tanh(4*d)*.5,[190,900],"bandpass",2)
    return x+k*h
def karistir(liste):
    n=max(int(b*SR)+len(x) for x,g,b in liste); o=np.zeros(n)
    for x,g,b in liste:
        a=int(b*SR); o[a:a+len(x)]+=uc(x)*g
    return o
def bitir(x,db=-18):
    x=suz(x,30,"highpass",2); x=x-x.mean()
    nz=np.where(np.abs(x)>np.abs(x).max()*.006)[0]; x=uc(x[nz[0]:nz[-1]+1],.005,.06)
    x=x*10**(db/20)/(np.sqrt(np.mean(x**2))+1e-9)
    return np.tanh(x/.85)*.85
