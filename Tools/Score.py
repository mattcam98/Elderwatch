"""Render the original four-phrase bell-road theme and short battle cues."""
import os, math, random, wave, array, subprocess, tempfile
from pathlib import Path

random.seed(81)
rate = 32000
tau = math.tau
root = Path("Game/Audio")
beat = 0.75
mix = [0.0] * (rate*48)

def voice(start, key, duration, volume, instrument):
    hz = 440 * 2**((key-69)/12)
    start = int(start*rate)
    for i in range(int(duration*rate)):
        t = i/rate
        phase = tau*hz*t
        fade = min(1,(duration-t)*7)
        if instrument == 'string':
            v = math.sin(phase + 0.26*math.sin(11*t)) + 0.36*math.sin(phase*1.999)
            v *= math.sin(math.pi*t/duration)**1.4
        elif instrument == 'bell':
            v = math.sin(phase) + 0.54*math.sin(phase*2.01) + 0.23*math.sin(phase*3.93)
            v *= min(1,t*280)*math.exp(-t*1.67)
        else:
            v = math.sin(phase) + math.exp(-t*5)*(0.43*math.sin(phase*2) + 0.18*math.sin(phase*3))
            v *= min(1,t*340)*math.exp(-t*2.92)
        mix[(start+i)%len(mix)] += v*volume*fade

def write(path):
    with wave.open(str(path),'wb') as audio:
        audio.setparams((1,2,rate,0,'NONE','NONE'))
        audio.writeframes(array.array('h',(int(31000*math.tanh(s)) for s in mix)).tobytes())

chords = [(38,45,53),(36,43,52),(34,41,50),(41,48,57),
          (38,45,53),(43,50,58),(36,43,52),(38,45,53)]
melody = [[74,77,81,79],[76,72,74],[70,72,77,74],[69,72,69],
          [74,81,84,81],[79,77,74],[72,76,79,76],[74,69,74]]
for j,(bass,fifth,third) in enumerate(chords):
    start = beat*8*j
    voice(start-0.45,bass,7.2,0.12,'string')
    voice(start-0.22,fifth,6.7,0.06,'string')
    for i,note in enumerate([bass+12,fifth+12,third+12,fifth+12,bass+12,third+12]):
        voice(start+i*beat+random.uniform(0,0.025),note,1.8,0.14 if i%2==0 else 0.09,'lute')
    for t,note in zip([0,2.5,4,5.5],melody[j]):
        voice(start+beat*t,note,3,0.075,'bell')
        voice(start+beat*t+0.38,note,2,0.02,'bell')
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp)/'theme.wav'
    write(path)
    subprocess.run([os.getenv('FFMPEG','ffmpeg'),'-loglevel','error','-y','-i',str(path),'-b:a','80k',str(root/'roads.m4a')],check=True)
mix = [0.0]*int(rate*0.17)
for i in range(len(mix)):
    t = i/rate
    mix[i] = (0.32*random.uniform(-1,1)+0.4*math.sin(tau*(440*t-960*t*t))) * math.sin(math.pi*t/0.17)**2 * math.exp(-14*t)
write(root/'spark.wav')
mix = [0.0]*int(rate*1.85)
for i,n in enumerate([50,57,62,65,69,74]):
    voice(i*0.104,n,1.3,0.16,'bell')
write(root/'reward.wav')
