"""Sintetiza los tonos de notificación (WAV 44,1 kHz mono)."""
import math, struct, wave, os

SR = 44100
out = 'android/app/src/main/res/raw'
os.makedirs(out, exist_ok=True)

def bell(freq, dur, start, buf, amp=1.0, decay=3.2):
    """Campana: parciales inarmónicos con caída exponencial."""
    partials = [(1, 1.0), (2.0, .55), (2.76, .35), (5.4, .18), (8.93, .08)]
    s0 = int(start * SR)
    for i in range(int(dur * SR)):
        t = i / SR
        env = math.exp(-decay * t) * min(1, t * 400)  # ataque de 2,5 ms
        v = sum(a * math.sin(2 * math.pi * freq * m * t) * math.exp(-m * .6 * t)
                for m, a in partials)
        if s0 + i < len(buf):
            buf[s0 + i] += amp * env * v

def save(name, buf):
    peak = max(abs(x) for x in buf) or 1
    with wave.open(f'{out}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * 0.89 * 32767)) for x in buf))

# Recordatorios: arpegio ascendente (mi - sol# - si - mi)
b = [0.0] * int(1.6 * SR)
for k, (f, t) in enumerate([(659.3, 0), (830.6, .13), (987.8, .26), (1318.5, .39)]):
    bell(f, 1.6 - t, t, b, amp=.8 + .1 * k, decay=3.5)
save('gym_chime', b)

# Fin del descanso: campana de ring doble, grave y metálica
b = [0.0] * int(2.0 * SR)
for t in (0, .32):
    bell(880, 2.0 - t, t, b, decay=2.2)
    bell(1174.7, 2.0 - t, t, b, amp=.5, decay=2.6)
save('rest_bell', b)

open(f'{out}/keep.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<resources xmlns:tools="http://schemas.android.com/tools"\n'
    '    tools:keep="@raw/gym_chime,@raw/rest_bell,@drawable/ic_stat_gym" />\n')
print('ok')
