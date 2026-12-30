# levels, pitch and length of the SuperCollider clips -> 16 bit clips for the page
import numpy as np,glob,os,sys
from scipy.io import wavfile
PK={'tick':.5,'tock':.42,'ratchet':.4,'gong':.42}
for f in sorted(glob.glob('sc/clips/*.wav')):
    n=os.path.basename(f)[:-4]; sr,x=wavfile.read(f); x=x.astype('f8'); assert np.isfinite(x).all() and abs(x).max()>1e-4,n
    x=x-x.mean() if 'gong' not in n else x; i=np.argmax(abs(x)>abs(x).max()*.02); x=x[max(0,i-24):]; pk=abs(x).max(); x*=PK[n[:-1]]/pk; F=int(.01*sr); x[-F:]*=np.linspace(1,0,F)
    S=abs(np.fft.rfft(x*np.hanning(len(x)))); fr=np.fft.rfftfreq(len(x),1/sr); e=np.convolve(x*x,np.ones(480)/480,'same'); on=np.nonzero(e>e.max()*1e-3)[0]
    print(n,'raw peak %.3f'%pk,'start ms %.2f'%(np.argmax(abs(x)>.02*PK[n[:-1]])/sr*1000),'strongest Hz %.0f'%fr[S.argmax()],'centroid %.0f'%((S*S*fr).sum()/(S*S).sum()),'-30dB after s %.2f'%(on[-1]/sr))
    wavfile.write(f'snd/clips/{n}.wav',sr,np.round(x*32767).astype('i2'))
