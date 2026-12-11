"""Generates the app's short chiptune sound effects into assets/sfx/.

Run from the project root:  python tool/generate_sfx.py
Standard library only. Tweak the note lists below and re-run.
"""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "sfx"


def freq(note: str) -> float:
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    semis = names[note[0]] + (1 if "#" in note else 0)
    octave = int(note[-1])
    return 440.0 * 2 ** ((semis + (octave - 4) * 12) / 12)


def tone(note: str, ms: int, wave_kind: str = "square", volume: float = 0.5) -> list[float]:
    n = int(RATE * ms / 1000)
    f = freq(note)
    out = []
    for i in range(n):
        phase = (i * f / RATE) % 1.0
        if wave_kind == "square":
            s = 1.0 if phase < 0.5 else -1.0
        elif wave_kind == "triangle":
            s = 4 * abs(phase - 0.5) - 1
        else:
            s = math.sin(2 * math.pi * phase)
        attack = min(1.0, i / (RATE * 0.004))
        release = min(1.0, (n - i) / (RATE * 0.03))
        out.append(s * volume * attack * release)
    return out


def rest(ms: int) -> list[float]:
    return [0.0] * int(RATE * ms / 1000)


def seq(*notes, kind="square", volume=0.4) -> list[float]:
    samples: list[float] = []
    for note, ms in notes:
        samples += rest(ms) if note == "-" else tone(note, ms, kind, volume)
    return samples


SOUNDS = {
    "correct": seq(("C5", 70), ("E5", 70), ("G5", 70), ("C6", 160)),
    "weak": seq(("G4", 120), ("A4", 90), ("G4", 160), kind="triangle", volume=0.6),
    "wrong": seq(("E3", 150), ("C3", 260), volume=0.3),
    "streak": seq(("C5", 45), ("D5", 45), ("E5", 45), ("G5", 45), ("A5", 45), ("C6", 45), ("E6", 180)),
    "won": seq(("C5", 100), ("E5", 100), ("G5", 100), ("-", 40), ("E5", 90), ("C6", 320)),
    "lost": seq(("G4", 150), ("F4", 150), ("E4", 150), ("D4", 300), kind="triangle", volume=0.6),
    "buy": seq(("A5", 50), ("D6", 50), ("A6", 220), kind="sine", volume=0.6),
    "rankup": seq(
        ("G4", 90), ("C5", 90), ("E5", 90), ("G5", 90), ("-", 30),
        ("E5", 80), ("G5", 80), ("C6", 120), ("-", 30), ("C6", 70), ("E6", 70), ("G6", 360),
    ),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
        print(f"{name}.wav  {len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    main()
