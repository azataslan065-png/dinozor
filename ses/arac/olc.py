"""3 çeşidin birbirinden ne kadar farklı olduğunu ölçer (0 = aynı)."""
import sys,glob,os,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from motor import *
from scipy.signal import stft
def iz(p):
    x=oku(p); _,_,Z=stft(x,SR,nperseg=2048,noverlap=1536)
    M=np.log(np.abs(Z[2:400])+1e-5); M=M[:396].reshape(36,11,-1).mean(1)
    t=np.linspace(0,1,48); M=np.array([np.interp(t,np.linspace(0,1,M.shape[1]),r) for r in M]).ravel()
    return (M-M.mean())/(M.std()+1e-9),len(x)/SR
def fark(k):
    out=[]
    for d in ["cagri","alarm","tehdit","saldiri","aci","olum","yavru","kur"]:
        a=[iz(f"{k}/{d}_{v}.ogg") for v in (1,2,3)]
        out.append(np.mean([1-float(a[i][0]@a[j][0])/len(a[i][0]) for i,j in((0,1),(0,2),(1,2))]))
    return float(np.mean(out))
for k in sys.argv[1:]: print(k.split("/")[-2],k.split("/")[-1],round(fark(k),3))
