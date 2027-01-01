import numpy as np, subprocess, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from PIL import Image, ImageDraw
C="/home/claude/ses-is/cikti"; SR=44100
DAV=[("cagri","Çağrı"),("alarm","Alarm"),("tehdit","Tehdit"),("saldiri","Saldırı"),("aci","Acı"),("olum","Ölüm"),("yavru","Yavru"),("kur","Kur")]
def oku(p): return np.frombuffer(subprocess.run(["ffmpeg","-v","error","-i",p,"-ac","1","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True).stdout,np.float32)
for t,ad in [("coelophysis","Coelophysis (küçük etçil)"),("plateosaurus","Plateosaurus (iri otçul)")]:
    fig,ax=plt.subplots(8,3,figsize=(7.2,11),dpi=100,facecolor="#111")
    fig.subplots_adjust(left=.11,right=.99,top=.93,bottom=.01,wspace=.04,hspace=.08)
    fig.suptitle(ad+" · 8 davranış × 3 ses",color="w",fontsize=14)
    ses=[]
    for i,(d,n) in enumerate(DAV):
        for v in range(3):
            x=oku(f"{C}/{t}/{d}_{v+1}.ogg"); a=ax[i,v]
            a.specgram(x+1e-9,NFFT=2048,Fs=SR,noverlap=1792,cmap="magma",vmin=-110,vmax=-30)
            a.set_ylim(30,10000); a.set_yscale("symlog",linthresh=500); a.set_xticks([]); a.set_yticks([])
            a.text(.03,.95,f"{v+1} · {len(x)/SR:.1f} sn",transform=a.transAxes,va="top",color="w",fontsize=8)
            if v==0: a.set_ylabel(n,color="w",rotation=0,ha="right",va="center",fontsize=11)
            ses.append((x,a))
    fig.canvas.draw()
    png=f"{C}/{t}.png"; fig.savefig(png,facecolor="#111")
    kutu=[]; H=fig.canvas.get_width_height()[1]
    for x,a in ses:
        b=a.get_window_extent(); kutu.append((int(b.x0),int(H-b.y1),int(b.x1),int(H-b.y0)))
    plt.close(fig)
    ara=np.zeros(int(.45*SR),np.float32)
    tum=np.concatenate([np.concatenate([x,ara]) for x,_ in ses]); tum.tofile("/tmp/tum.f32")
    im=Image.open(png).convert("RGB"); W,Hh=im.size; fps=12
    p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{Hh}","-r",str(fps),"-i","-","-f","f32le","-ar",str(SR),"-ac","1","-i","/tmp/tum.f32","-c:v","libx264","-pix_fmt","yuv420p","-crf","26","-c:a","aac","-b:a","160k","-shortest",f"{C}/{t}.mp4"],stdin=subprocess.PIPE)
    bas=np.cumsum([0]+[(len(x)+len(ara))/SR for x,_ in ses])
    for k in range(int(len(tum)/SR*fps)):
        s=k/fps; j=min(int(np.searchsorted(bas,s,side="right"))-1,23); f=im.copy(); d=ImageDraw.Draw(f)
        x0,y0,x1,y1=kutu[j]; d.rectangle((x0,y0,x1-1,y1-1),outline=(80,255,160),width=3)
        q=min(1,(s-bas[j])/(len(ses[j][0])/SR)); X=x0+q*(x1-x0-2); d.line((X,y0,X,y1),fill=(255,255,255),width=2)
        p.stdin.write(f.tobytes())
    p.stdin.close(); p.wait()
    subprocess.run(["ffmpeg","-v","error","-y","-ss","1","-i",f"{C}/{t}.mp4","-frames:v","1",f"{C}/{t}_kapak.jpg"],check=True)
    print(t,round(len(tum)/SR,1),"sn")
