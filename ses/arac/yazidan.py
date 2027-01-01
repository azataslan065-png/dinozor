import time,torch,soundfile as sf,numpy as np
from diffusers import AudioLDMPipeline
torch.set_num_threads(2); t=time.time()
p=AudioLDMPipeline.from_pretrained("cvssp/audioldm-l-full",torch_dtype=torch.float32)
print("yuklendi",round(time.time()-t),flush=True)
IS=[("timsah_bogurme","an alligator bellowing loudly, deep rumbling roar, close recording"),
("timsah_tislama","a crocodile hissing aggressively, close recording"),
("devekusu_gum","an ostrich booming call, very deep low pitched hoot, close recording"),
("iri_hayvan_homurtu","a huge animal grunting and growling deeply, close recording"),
("kasuar","a cassowary making a deep throaty rumble, close recording")]
for ad,m in IS:
    t=time.time()
    a=p(m,negative_prompt="low quality, music, speech, wind noise",num_inference_steps=100,audio_length_in_s=5.0,num_waveforms_per_prompt=1,guidance_scale=2.5,generator=torch.Generator().manual_seed(7)).audios
    sf.write(f"out/{ad}.wav",a[0],16000)   # en yüksek CLAP puanlı olan ilk sıradadır
    print(ad,round(time.time()-t),flush=True)
