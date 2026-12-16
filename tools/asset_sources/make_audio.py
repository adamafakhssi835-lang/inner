"""Procedurally synthesized original audio for THE LAST FRAME (no third-party samples)."""
import os, wave, math
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
rng = np.random.default_rng(1974)

def write_wav(name, data, sr=SR, stereo=False):
    data = np.clip(data, -1.0, 1.0)
    pcm = (data * 32767).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())
    print(name, os.path.getsize(path), "bytes", f"{len(data)/sr:.2f}s")

def lowpass(x, alpha):
    # one-pole lowpass
    y = np.empty_like(x); acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc); y[i] = acc
    return y

def lowpass_fast(x, cutoff, sr=SR):
    # FFT brick-ish lowpass with smooth rolloff
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    H = 1.0 / (1.0 + (f / cutoff) ** 4)
    return np.fft.irfft(X * H, n=len(x))

def bandpass_fast(x, lo, hi, sr=SR, order=4):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    H = 1.0 / (1.0 + (f / hi) ** order * 0 + (lo / np.maximum(f, 1e-6)) ** order * 0 + (f / hi) ** order)
    H *= 1.0 / (1.0 + (lo / np.maximum(f, 1e-6)) ** order)
    return np.fft.irfft(X * H, n=len(x))

def loopify(x, fade_s=1.0, sr=SR):
    n = len(x); fn = int(fade_s * sr)
    y = x.copy()
    ramp = np.linspace(0, 1, fn)
    y[:fn] = x[:fn] * ramp + x[n - fn:] * (1 - ramp)
    return y[: n - fn]

def norm(x, peak=0.8):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak

def make_ambience():
    dur = 22.0; n = int(dur * SR)
    white = rng.normal(0, 1, n)
    room = lowpass_fast(white, 180) * 0.9
    t = np.arange(n) / SR
    # slow breathing modulation
    swell = 0.75 + 0.25 * np.sin(t * 0.55) * np.sin(t * 0.23 + 1.0)
    room = room * swell
    # add very low hum (old wiring)
    hum = 0.05 * np.sin(2 * math.pi * 50 * t) + 0.025 * np.sin(2 * math.pi * 100 * t + 0.4)
    # occasional distant creaks: soft resonant burst
    creaks = np.zeros(n)
    for ct in [4.2, 11.8, 17.3]:
        m = int(0.45 * SR); i0 = int(ct * SR)
        tt = np.arange(m) / SR
        f = 220 + 90 * np.sin(tt * 30) * np.exp(-tt * 3)
        env = np.exp(-tt * 9) * np.clip(tt * 80, 0, 1)
        creaks[i0:i0 + m] += 0.09 * env * np.sin(2 * math.pi * f * tt) * (0.6 + 0.4 * rng.normal(0, 1, m))
    x = room + hum + lowpass_fast(creaks, 900)
    x = norm(loopify(x, 2.0), 0.55)
    write_wav("ambience_room.wav", x)

def make_wind():
    dur = 18.0; n = int(dur * SR)
    t = np.arange(n) / SR
    white = rng.normal(0, 1, n)
    base = bandpass_fast(white, 180, 900, order=2)
    gust = 0.45 + 0.35 * np.sin(t * 0.41 + 0.3) + 0.2 * np.sin(t * 0.17 + 2.0) + 0.15 * np.sin(t * 0.93)
    gust = np.clip(gust, 0.05, 1.2)
    x = base * gust
    # faint whistle
    wh = np.sin(2 * math.pi * (620 + 120 * np.sin(t * 0.31)) * t) * (0.5 + 0.5 * np.sin(t * 0.27 + 1)) * 0.035
    wh = wh * np.clip(np.sin(t * 0.2), 0, 1)
    x = x + wh
    x = norm(loopify(x, 2.5), 0.5)
    write_wav("wind_outside.wav", x)

def make_shutter():
    n = int(0.32 * SR); t = np.arange(n) / SR
    # mechanical: two clicks + body thump + tiny ring
    def click(at, amp, pitch=1.0):
        m = int(0.035 * SR); tt = np.arange(m) / SR
        c = rng.normal(0, 1, m) * np.exp(-tt * 190 * pitch)
        c = lowpass_fast(c, 5200 * pitch) * amp
        out = np.zeros(n); i0 = int(at * SR); out[i0:i0 + m] = c[: len(out[i0:i0 + m])]
        return out
    x = click(0.00, 0.9, 1.25) + click(0.055, 0.75, 0.95) + click(0.12, 0.35, 0.7)
    thump = np.sin(2 * math.pi * 95 * t) * np.exp(-t * 38) * 0.5
    ring = np.sin(2 * math.pi * 2700 * t) * np.exp(-t * 60) * 0.05
    x = x + thump + ring
    write_wav("shutter.wav", norm(x, 0.9))

def make_steps():
    for i in range(4):
        n = int(0.34 * SR); t = np.arange(n) / SR
        thud = np.sin(2 * math.pi * (68 + 10 * i) * t) * np.exp(-t * 26) * 0.8
        noise = rng.normal(0, 1, n) * np.exp(-t * 55)
        noise = lowpass_fast(noise, 500 + 150 * i) * 0.55
        creak = np.zeros(n)
        if i in (1, 3):
            m = int(0.2 * SR); tt = np.arange(m) / SR
            f = 340 + 140 * np.sin(tt * 40 + i)
            creak[:m] = np.sin(2 * math.pi * f * tt) * np.exp(-tt * 12) * np.clip(tt * 60, 0, 1) * 0.12
        x = thud + noise + creak
        write_wav("step_wood_%d.wav" % (i + 1), norm(x, 0.62))

def make_paper():
    n = int(0.55 * SR); t = np.arange(n) / SR
    bursts = np.zeros(n)
    for at, ln, amp in [(0.0, 0.12, 1.0), (0.11, 0.09, 0.7), (0.21, 0.16, 0.9), (0.38, 0.1, 0.5)]:
        m = int(ln * SR); tt = np.arange(m) / SR
        b = rng.normal(0, 1, m) * np.sin(np.pi * tt / ln) ** 1.5 * amp
        i0 = int(at * SR); bursts[i0:i0 + m] += b[: len(bursts[i0:i0 + m])]
    x = bandpass_fast(bursts, 1400, 6500, order=2)
    write_wav("pickup_paper.wav", norm(x, 0.5))

def make_door():
    n = int(1.9 * SR); t = np.arange(n) / SR
    # stick-slip creak: pitch rises then falls
    f = 130 + 110 * (1 - np.exp(-t * 5)) - 40 * np.exp(-((t - 1.0) ** 2) * 6)
    gate = (0.5 + 0.5 * np.sign(np.sin(2 * math.pi * (3.0 + 6 * np.exp(-t * 2)) * t)))
    gate = lowpass_fast(gate, 60)
    creak = np.sin(2 * math.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4 * math.pi * np.cumsum(f) / SR)
    creak = creak * (0.35 + 0.65 * np.clip(gate, 0, 1)) * np.exp(-t * 1.2) * np.clip(t * 14, 0, 1)
    creak = bandpass_fast(creak, 180, 2400, order=2) * 0.8
    latch = np.zeros(n); m = int(0.08 * SR); tt = np.arange(m) / SR
    latch[:m] = lowpass_fast(rng.normal(0, 1, m) * np.exp(-tt * 70), 900) * 1.0
    thunk = np.sin(2 * math.pi * 62 * t) * np.exp(-t * 16) * 0.55
    x = creak * 0.7 + latch + thunk
    write_wav("door_open.wav", norm(x, 0.8))

def make_cue():
    # restrained two-note discovery cue: soft felt-piano like tones with long decays
    n = int(2.8 * SR); t = np.arange(n) / SR
    def tone(freq, at, amp, decay=2.2):
        tt = np.maximum(t - at, 0)
        env = np.exp(-tt * decay) * np.clip((t - at) * 90, 0, 1)
        return amp * env * (np.sin(2 * math.pi * freq * tt) + 0.32 * np.sin(2 * math.pi * freq * 2.0 * tt) * np.exp(-tt * 3) + 0.12 * np.sin(2 * math.pi * freq * 3.0 * tt) * np.exp(-tt * 7))
    x = tone(146.83, 0.0, 0.55, 2.0)      # D3
    x += tone(220.0, 0.42, 0.48, 2.0)     # A3
    x += tone(277.18, 0.84, 0.42, 1.8)    # C#4
    # airy high shimmer, very quiet
    x += bandpass_fast(rng.normal(0, 1, n), 2500, 5000, order=2) * np.exp(-t * 1.4) * 0.012
    write_wav("discovery_cue.wav", norm(x, 0.72))

def make_clock_tick():
    n = int(0.09 * SR); t = np.arange(n) / SR
    x = (np.sin(2 * math.pi * 1800 * t) * np.exp(-t * 140) + 0.6 * rng.normal(0, 1, n) * np.exp(-t * 260))
    x = bandpass_fast(x, 600, 4200, order=2)
    write_wav("clock_tick.wav", norm(x, 0.45))

def make_ui():
    n = int(0.07 * SR); t = np.arange(n) / SR
    x = np.sin(2 * math.pi * 900 * t) * np.exp(-t * 90) * 0.5 + rng.normal(0, 1, n) * np.exp(-t * 200) * 0.25
    write_wav("ui_click.wav", norm(lowpass_fast(x, 3500), 0.4))
    n = int(0.22 * SR); t = np.arange(n) / SR
    x = bandpass_fast(rng.normal(0, 1, n), 500, 1800, order=2) * np.exp(-t * 18) * np.clip(t * 60, 0, 1)
    write_wav("ui_open.wav", norm(x, 0.35))

def make_knock():
    n = int(1.3 * SR); t = np.arange(n) / SR
    x = np.zeros(n)
    for at, amp in [(0.05, 0.9), (0.34, 1.0), (0.63, 0.85)]:
        m = int(0.25 * SR); tt = np.arange(m) / SR
        k = np.sin(2 * math.pi * 85 * tt) * np.exp(-tt * 30) * 0.8 + lowpass_fast(rng.normal(0, 1, m), 380) * np.exp(-tt * 70) * 0.7
        i0 = int(at * SR); x[i0:i0 + m] += k * amp
    write_wav("knock.wav", norm(x, 0.72))

def make_whoosh():
    n = int(0.6 * SR); t = np.arange(n) / SR
    x = bandpass_fast(rng.normal(0, 1, n), 300, 1400, order=2) * np.sin(np.pi * t / 0.6) ** 2
    write_wav("photo_reveal.wav", norm(x, 0.35))

def make_paper_rattle():
    n = int(0.4 * SR); t = np.arange(n) / SR
    b = rng.normal(0, 1, n) * (0.6 + 0.4 * np.sin(t * 70)) * np.sin(np.pi * t / 0.4)
    x = bandpass_fast(b, 900, 5000, order=2)
    write_wav("paper_rattle.wav", norm(x, 0.4))

make_ambience(); make_wind(); make_shutter(); make_steps(); make_paper(); make_door(); make_cue(); make_clock_tick(); make_ui(); make_knock(); make_whoosh(); make_paper_rattle()


# --- Chapter 01 cues (all original, synthesized) -----------------------------

def make_capture_cue():
    """Quiet two-note confirmation when a key exposure is taken."""
    n = int(0.9 * SR); t = np.arange(n) / SR
    x = np.zeros(n)
    for at, f, amp in [(0.0, 392.0, 0.5), (0.16, 523.25, 0.42)]:
        m = int(0.6 * SR); tt = np.arange(m) / SR
        tone = np.sin(2 * math.pi * f * tt) + 0.35 * np.sin(2 * math.pi * f * 2.01 * tt) * np.exp(-tt * 9)
        env = np.exp(-tt * 5.5) * np.clip(tt * 90, 0, 1)
        i0 = int(at * SR); x[i0:i0 + m] += tone * env * amp
    write_wav("capture_cue.wav", norm(lowpass_fast(x, 2600), 0.42))

def make_whisper_swell():
    """Low airy swell when the hidden passage reveals itself. No voice."""
    n = int(2.6 * SR); t = np.arange(n) / SR
    noise = rng.normal(0, 1, n)
    air = bandpass_fast(noise, 220, 1100, order=2)
    shape = np.sin(np.pi * t / 2.6) ** 1.6
    drift = 0.6 + 0.4 * np.sin(t * 2.1)
    x = air * shape * drift * 0.8
    low = np.sin(2 * math.pi * 58 * t) * shape * 0.25
    write_wav("whisper_swell.wav", norm(x + low, 0.5))

def make_latch():
    """Small iron latch / hook sliding back on the hidden wall panel."""
    n = int(0.7 * SR); t = np.arange(n) / SR
    x = np.zeros(n)
    m = int(0.09 * SR); tt = np.arange(m) / SR
    click = lowpass_fast(rng.normal(0, 1, m) * np.exp(-tt * 60), 2800) * 0.9
    x[:m] += click
    scrape = bandpass_fast(rng.normal(0, 1, n), 600, 2400, order=2) * np.exp(-t * 9) * np.clip(t * 30, 0, 1) * 0.35
    thunk = np.sin(2 * math.pi * 74 * t) * np.exp(-((t - 0.34) ** 2) * 900) * 0.8
    write_wav("latch.wav", norm(x + scrape + thunk, 0.62))

def make_recorder_click():
    """Mechanical play click for the archive recorder."""
    n = int(0.28 * SR); t = np.arange(n) / SR
    x = np.zeros(n)
    for at, amp, f in [(0.0, 0.8, 1.2), (0.07, 0.5, 0.9)]:
        m = int(0.03 * SR); tt = np.arange(m) / SR
        c = lowpass_fast(rng.normal(0, 1, m) * np.exp(-tt * 170 * f), 4200) * amp
        i0 = int(at * SR); x[i0:i0 + m] += c
    x += np.sin(2 * math.pi * 120 * t) * np.exp(-t * 40) * 0.35
    write_wav("recorder_click.wav", norm(x, 0.55))

make_capture_cue(); make_whisper_swell(); make_latch(); make_recorder_click()
