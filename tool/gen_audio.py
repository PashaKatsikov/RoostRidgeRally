#!/usr/bin/env python3
"""Procedurally synthesizes every sound effect and music loop used by the
game. Everything here is generated from scratch with pure math (sine waves,
noise and simple envelopes) -- no samples, loops or copyrighted material of
any kind are used, so the output is fully royalty-free and safe to ship.

Run:  python3 tool/gen_audio.py
Output: assets/audio/*.wav
"""
import math
import os
import wave

import numpy as np

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")

# ---------------------------------------------------------------------------
# Low level synthesis helpers
# ---------------------------------------------------------------------------

C4 = 261.6255653005986
SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note_freq(letter: str, octave: int) -> float:
    n = SEMITONES[letter] + (octave - 4) * 12
    return C4 * (2 ** (n / 12))


def env_pluck(n, sr=SR, attack=0.004, decay=0.28):
    t = np.arange(n) / sr
    e = np.exp(-t / decay)
    a_n = max(1, int(attack * sr))
    if a_n > 1:
        e[:a_n] *= np.linspace(0, 1, a_n)
    return e


def tone(freq_hz, duration, harmonics=(1, 2, 3, 4), amps=(1.0, 0.5, 0.25, 0.12),
         decay=0.3, attack=0.004, sr=SR):
    n = int(duration * sr)
    t = np.arange(n) / sr
    w = np.zeros(n)
    for h, a in zip(harmonics, amps):
        w += a * np.sin(2 * np.pi * freq_hz * h * t)
    w *= env_pluck(n, sr, attack=attack, decay=decay)
    return w / sum(amps)


def sweep(f0, f1, duration, harmonics=(1, 2), amps=(1.0, 0.3), decay=0.4, sr=SR):
    n = int(duration * sr)
    t = np.arange(n) / sr
    freq_t = f0 * (f1 / f0) ** (t / duration)
    phase = 2 * np.pi * np.cumsum(freq_t) / sr
    w = np.zeros(n)
    for h, a in zip(harmonics, amps):
        w += a * np.sin(phase * h)
    w *= env_pluck(n, sr, attack=0.01, decay=decay)
    return w / sum(amps)


def click(duration=0.045, sr=SR, tone_hz=1400, amount=0.5):
    n = int(duration * sr)
    t = np.arange(n) / sr
    noise = np.random.uniform(-1, 1, n)
    beep = np.sin(2 * np.pi * tone_hz * t)
    mix = noise * (1 - amount) + beep * amount
    env = np.exp(-t / 0.018)
    return mix * env


def kick(duration=0.16, sr=SR, amp=0.9):
    n = int(duration * sr)
    t = np.arange(n) / sr
    freq_env = 95 * np.exp(-t * 16) + 42
    phase = 2 * np.pi * np.cumsum(freq_env) / sr
    w = np.sin(phase)
    env = np.exp(-t / 0.09)
    return w * env * amp


def whoosh(duration=0.28, sr=SR):
    n = int(duration * sr)
    t = np.arange(n) / sr
    noise = np.random.uniform(-1, 1, n)
    # Cheap low-pass via moving average so it sounds like air, not static.
    kernel = np.ones(24) / 24
    noise = np.convolve(noise, kernel, mode="same")
    env = np.sin(np.pi * t / duration) ** 1.4
    return noise * env


def mix_at(buffer, sound, start_time, sr=SR, gain=1.0):
    start = int(start_time * sr)
    end = start + len(sound)
    if end > len(buffer):
        sound = sound[: len(buffer) - start]
        end = len(buffer)
    buffer[start:end] += sound * gain


def normalize(buf, peak=0.92):
    m = np.max(np.abs(buf)) if len(buf) else 0
    if m > 1e-6:
        buf = buf / m * peak
    return buf


def save_wav(name, buf, sr=SR):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    buf = np.clip(buf, -1.0, 1.0)
    pcm = (buf * 32767).astype(np.int16)
    with wave.open(path, "w") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(sr)
        f.writeframes(pcm.tobytes())
    print(f"wrote {path}  ({len(buf) / sr:.2f}s)")


# ---------------------------------------------------------------------------
# Sound effects
# ---------------------------------------------------------------------------

def gen_sfx():
    # Tap / feed peck.
    n = int(0.14 * SR)
    buf = np.zeros(n)
    mix_at(buf, tone(note_freq("E", 5), 0.11, decay=0.05, harmonics=(1, 2), amps=(1, 0.4)), 0)
    mix_at(buf, click(0.03, tone_hz=2200, amount=0.3), 0, gain=0.5)
    save_wav("tap.wav", normalize(buf, 0.8))

    # Soft UI button.
    buf = click(0.05, tone_hz=900, amount=0.55)
    save_wav("button.wav", normalize(buf, 0.6))

    # Coin / reward chime (two ascending bright notes).
    n = int(0.42 * SR)
    buf = np.zeros(n)
    mix_at(buf, tone(note_freq("C", 6), 0.22, decay=0.16), 0.0)
    mix_at(buf, tone(note_freq("E", 6), 0.26, decay=0.2), 0.09, gain=0.9)
    save_wav("coin.wav", normalize(buf))

    # Stat upgrade whoosh-up.
    buf = sweep(note_freq("A", 4), note_freq("A", 5), 0.32, decay=0.3)
    save_wav("upgrade.wav", normalize(buf, 0.85))

    # Chest opening: air whoosh + sparkle arpeggio.
    n = int(0.75 * SR)
    buf = np.zeros(n)
    mix_at(buf, whoosh(0.28), 0.0, gain=0.7)
    mix_at(buf, tone(note_freq("C", 6), 0.18, decay=0.14), 0.22)
    mix_at(buf, tone(note_freq("E", 6), 0.18, decay=0.14), 0.32)
    mix_at(buf, tone(note_freq("G", 6), 0.26, decay=0.2), 0.42, gain=1.0)
    save_wav("chest_open.wav", normalize(buf))

    # Race start horn (two-tone, hornish odd harmonics).
    n = int(0.5 * SR)
    buf = np.zeros(n)
    mix_at(buf, tone(note_freq("G", 4), 0.22, harmonics=(1, 3, 5), amps=(1, 0.5, 0.3), decay=0.18), 0.0)
    mix_at(buf, tone(note_freq("C", 5), 0.28, harmonics=(1, 3, 5), amps=(1, 0.5, 0.3), decay=0.24), 0.16)
    save_wav("race_start.wav", normalize(buf))

    # Victory fanfare.
    n = int(1.05 * SR)
    buf = np.zeros(n)
    mix_at(buf, kick(0.12, amp=0.6), 0.0)
    notes = [("C", 5, 0.0), ("E", 5, 0.12), ("G", 5, 0.24), ("C", 6, 0.38)]
    for letter, octave, t0 in notes:
        dur = 0.55 if t0 == 0.38 else 0.22
        mix_at(buf, tone(note_freq(letter, octave), dur, decay=0.35), t0)
    save_wav("win.wav", normalize(buf))

    # Achievement unlock ding.
    n = int(0.5 * SR)
    buf = np.zeros(n)
    mix_at(buf, tone(note_freq("G", 5), 0.18, decay=0.14), 0.0)
    mix_at(buf, tone(note_freq("C", 6), 0.32, decay=0.24), 0.1, gain=1.0)
    save_wav("achievement.wav", normalize(buf))

    # Wheel tick (segment pass) -- very short, used lightly.
    buf = click(0.03, tone_hz=1800, amount=0.4)
    save_wav("tick.wav", normalize(buf, 0.5))


# ---------------------------------------------------------------------------
# Music
# ---------------------------------------------------------------------------

def render_track(bpm, bars, melody, bass, kick_beats, hat_beats,
                  beats_per_bar=4, melody_gain=0.5, bass_gain=0.55,
                  kick_gain=0.5, hat_gain=0.18, tone_kwargs=None,
                  bass_kwargs=None):
    """melody / bass: list per bar of (letter_or_None, octave, beats)."""
    beat_dur = 60.0 / bpm
    total_beats = bars * beats_per_bar
    total_dur = total_beats * beat_dur + 1.0  # tail room for decay
    buf = np.zeros(int(total_dur * SR))
    tone_kwargs = tone_kwargs or {}
    bass_kwargs = bass_kwargs or {}

    t = 0.0
    for bar in melody:
        for letter, octave, beats in bar:
            dur = beats * beat_dur
            if letter is not None:
                snd = tone(note_freq(letter, octave), dur * 0.98, **tone_kwargs)
                mix_at(buf, snd, t, gain=melody_gain)
            t += dur

    t = 0.0
    for bar in bass:
        for letter, octave, beats in bar:
            dur = beats * beat_dur
            if letter is not None:
                snd = tone(note_freq(letter, octave), dur * 0.98, **bass_kwargs)
                mix_at(buf, snd, t, gain=bass_gain)
            t += dur

    for b in kick_beats:
        mix_at(buf, kick(0.15), b * beat_dur, gain=kick_gain)
    for b in hat_beats:
        mix_at(buf, click(0.04, tone_hz=3200, amount=0.25), b * beat_dur, gain=hat_gain)

    loop_len = int(total_beats * beat_dur * SR)
    return buf[:loop_len]


def gen_menu_music():
    mel_tone = dict(harmonics=(1, 2, 3, 4), amps=(1.0, 0.45, 0.22, 0.1), decay=0.5, attack=0.006)
    bass_tone = dict(harmonics=(1, 2), amps=(1.0, 0.25), decay=0.9, attack=0.01)

    melody = [
        [("C", 5, 1), ("E", 5, 0.5), ("D", 5, 0.5), ("C", 5, 1), ("G", 4, 1)],
        [("A", 4, 1), ("C", 5, 0.5), ("B", 4, 0.5), ("A", 4, 1), ("G", 4, 1)],
        [("E", 5, 1), ("D", 5, 0.5), ("C", 5, 0.5), ("D", 5, 1), ("E", 5, 1)],
        [("C", 5, 1.5), (None, 0, 0.5), ("G", 4, 1), (None, 0, 1)],
    ]
    bass = [
        [("C", 3, 4)],
        [("G", 3, 4)],
        [("A", 3, 4)],
        [("F", 3, 4)],
    ]
    kicks = [0, 8]
    hats = [4, 6, 12, 14]

    buf = render_track(
        bpm=110, bars=4, melody=melody, bass=bass,
        kick_beats=kicks, hat_beats=hats,
        tone_kwargs=mel_tone, bass_kwargs=bass_tone,
        melody_gain=0.42, bass_gain=0.5, kick_gain=0.4, hat_gain=0.12,
    )
    save_wav("menu_music.wav", normalize(buf, 0.75))


def gen_race_music():
    mel_tone = dict(harmonics=(1, 2, 3), amps=(1.0, 0.5, 0.25), decay=0.22, attack=0.003)
    bass_tone = dict(harmonics=(1, 2), amps=(1.0, 0.3), decay=0.16, attack=0.004)

    melody = [
        [("E", 5, 0.5), ("G", 5, 0.5), ("E", 5, 0.5), ("C", 5, 0.5), ("D", 5, 0.5), ("E", 5, 0.5), ("G", 5, 1)],
        [("A", 5, 0.5), ("G", 5, 0.5), ("E", 5, 0.5), ("D", 5, 0.5), ("C", 5, 0.5), ("D", 5, 0.5), ("E", 5, 1)],
        [("G", 5, 0.5), ("E", 5, 0.5), ("D", 5, 0.5), ("C", 5, 0.5), ("B", 4, 0.5), ("C", 5, 0.5), ("D", 5, 1)],
        [("C", 5, 0.5), ("E", 5, 0.5), ("G", 5, 0.5), ("C", 6, 0.5), (None, 0, 2)],
    ]
    # Galloping root-fifth eighths under a I-V-vi-IV progression.
    bass = [
        [("C", 3, 0.5), ("G", 3, 0.5)] * 4,
        [("G", 3, 0.5), ("D", 4, 0.5)] * 4,
        [("A", 3, 0.5), ("E", 4, 0.5)] * 4,
        [("F", 3, 0.5), ("C", 4, 0.5)] * 4,
    ]
    kicks = list(range(0, 16))
    hats = [i + 0.5 for i in range(0, 16)]

    buf = render_track(
        bpm=140, bars=4, melody=melody, bass=bass,
        kick_beats=kicks, hat_beats=hats,
        tone_kwargs=mel_tone, bass_kwargs=bass_tone,
        melody_gain=0.4, bass_gain=0.42, kick_gain=0.22, hat_gain=0.08,
    )
    save_wav("race_music.wav", normalize(buf, 0.78))


if __name__ == "__main__":
    np.random.seed(7)
    gen_sfx()
    gen_menu_music()
    gen_race_music()
    print("done")
