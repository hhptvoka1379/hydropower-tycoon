# Makes the placeholder sounds in ../audio. Standard library only.
import math, random, struct, wave, os
R = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'audio')
random.seed(4)

def save(name, s):
    peak = max(abs(x) for x in s) or 1
    with wave.open(os.path.join(OUT, name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * 26000)) for x in s))

def band(n, lo, hi):
    a = b = 0.0; ka = 1 - math.exp(-2 * math.pi * hi / R); kb = 1 - math.exp(-2 * math.pi * lo / R); out = []
    for _ in range(n):
        x = random.uniform(-1, 1); a += ka * (x - a); b += kb * (a - b); out.append(a - b)
    return out

def loop(s, fade):
    n = len(s) - fade
    return [s[i] * (i / fade) + s[n + i] * (1 - i / fade) if i < fade else s[i] for i in range(n)]

def stream():
    n = R * 7; s = [x * 0.5 for x in band(n, 250, 1400)]
    for _ in range(420):                       # bubbles
        at, f, d = random.randrange(n - 3000), random.uniform(380, 1100), random.randrange(500, 1900)
        g = random.uniform(.03, .16)
        for i in range(d): s[at + i] += g * math.sin(2 * math.pi * f * (1 + i / d * .35) * i / R) * math.sin(math.pi * i / d) ** 2
    return loop(s, R)

def rush():
    n = R * 5; lo, hi = band(n, 40, 420), band(n, 600, 3800)
    return loop([a * 1.6 + b * .7 for a, b in zip(lo, hi)], R)

def bell():
    n = int(R * 3.6); part = [(1, 1, 1.4), (2, .6, 1.1), (2.4, .5, .9), (3, .35, .7), (4.5, .2, .4), (.5, .5, 2)]
    return [sum(g * math.sin(2 * math.pi * 262 * r * i / R) * math.exp(-i / R / d) for r, g, d in part) for i in range(n)]

def knock(f, d):
    b = band(int(R * d), 80, 900)
    return [(math.sin(2 * math.pi * f * i / R) + b[i] * 2) * math.exp(-i / R * 22) for i in range(int(R * d))]

def rustle():
    n = int(R * .5); return [x * math.sin(math.pi * i / n) * (.4 + .6 * random.random()) for i, x in enumerate(band(n, 1500, 6000))]

save('stream.wav', stream()); save('rush.wav', rush()); save('bell.wav', bell())
save('knock.wav', knock(120, .35)); save('step.wav', knock(70, .2)); save('rustle.wav', rustle())
