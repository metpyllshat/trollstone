#!/usr/bin/env python3
"""generate_audio.py — синтез всей музыки, SFX и карточных заглушек для Trollstone.

Ничего не скачивается: всё считается из синусов, шума и огибающих и пишется
в OGG/Vorbis через libsndfile (pysoundfile).

Запуск (из корня проекта):
    .venv/bin/python tools/generate_audio.py

Что генерируется:
    assets/audio/music/menu.ogg        зацикленная тема меню
    assets/audio/music/battle.ogg      зацикленная тема боя
    assets/audio/sfx/<name>.ogg        summon, legendary, death, attack, damage,
                                       heal, burn, click, end_turn
    assets/audio/cards/<id>.ogg        уникальная заглушка на каждую карту

Идентификаторы карт берутся из scripts/game_data.gd и scripts/data/card_rules.gd.
"""
from __future__ import annotations

import math
import re
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

SR = 22050
ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"


# ---------------------------------------------------------------- утилиты ----
def env(n: int, attack: float, decay: float, sr: int = SR) -> np.ndarray:
    a = max(1, int(attack * sr))
    d = max(1, int(decay * sr))
    out = np.zeros(n, dtype=np.float64)
    out[: min(a, n)] = np.linspace(0.0, 1.0, min(a, n))
    if a < n:
        tail = np.exp(-np.linspace(0.0, 5.0, min(d, n - a)))
        out[a : a + len(tail)] = tail
    return out


def phase(freq, dur: float, sr: int = SR) -> np.ndarray:
    t = np.arange(int(dur * sr), dtype=np.float64) / sr
    return np.sin(2 * np.pi * freq * t)


def bell(freq: float, dur: float = 0.5, amp: float = 0.4) -> np.ndarray:
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    sig = np.zeros_like(t)
    for mult, weight in ((1.0, 1.0), (2.01, 0.42), (3.02, 0.2), (4.07, 0.1)):
        sig += weight * np.sin(2 * np.pi * freq * mult * t)
    return amp * sig * np.exp(-t * 4.2) / 1.7


def noise(n: int, rng: np.random.Generator, smooth: int = 1) -> np.ndarray:
    raw = rng.normal(0.0, 1.0, n)
    if smooth > 1:
        kernel = np.ones(smooth) / smooth
        raw = np.convolve(raw, kernel, mode="same")
    return raw


def sweep(f0: float, f1: float, dur: float, amp: float = 0.4) -> np.ndarray:
    t = np.arange(int(dur * SR), dtype=np.float64) / SR
    freq = np.linspace(f0, f1, len(t))
    phase_acc = 2 * np.pi * np.cumsum(freq) / SR
    return amp * np.sin(phase_acc) * np.exp(-t * 2.6)


def fit(sig: np.ndarray, n: int) -> np.ndarray:
    """Дополняет/обрезает сигнал до длины n — чтобы складывать слои без ошибок."""
    if len(sig) >= n:
        return sig[:n]
    return np.concatenate([sig, np.zeros(n - len(sig))])


def normalize(sig: np.ndarray, peak: float = 0.72) -> np.ndarray:
    m = float(np.max(np.abs(sig))) if sig.size else 0.0
    if m < 1e-9:
        return sig
    return sig / m * peak


def stereo(sig: np.ndarray, width: float = 0.0) -> np.ndarray:
    if width <= 0:
        return np.stack([sig, sig], axis=1)
    delay = max(1, int(0.006 * SR))
    left = sig
    right = np.concatenate([np.zeros(delay), sig[:-delay]]) * (1.0 - width * 0.15)
    return np.stack([left, right], axis=1)


def write(path: Path, data: np.ndarray, peak: float = 0.72) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if data.ndim == 1:
        data = stereo(data)
    data = np.tanh(normalize(data, peak) * 1.15) * 0.92   # мягкий лимитер
    sf.write(str(path), data.astype(np.float32), SR, format="OGG", subtype="VORBIS")
    print(f"  {path.relative_to(ROOT)}  ({path.stat().st_size // 1024} КБ)")


def note(semitone: int, base: float = 220.0) -> float:
    return base * (2.0 ** (semitone / 12.0))


# ---------------------------------------------------------------- музыка ----
def music_menu() -> np.ndarray:
    """Тёмная таверна: медленные аккорды + арпеджио + винил."""
    bpm = 74.0
    beat = 60.0 / bpm
    bars = 8
    total = int(bars * 4 * beat * SR)
    rng = np.random.default_rng(1351)
    mix = np.zeros(total)

    # Am - F - C - G, по два такта на аккорд
    chords = [
        [0, 3, 7, 12],      # Am
        [-4, 0, 5, 8],      # F
        [3, 7, 12, 15],     # C
        [-2, 2, 7, 10],     # G
    ]
    for bar in range(bars):
        chord = chords[(bar // 2) % 4]
        start = int(bar * 4 * beat * SR)
        length = int(4 * beat * SR)
        pad = np.zeros(length)
        t = np.arange(length) / SR
        for idx, semi in enumerate(chord):
            f = note(semi, 110.0)
            pad += np.sin(2 * np.pi * f * t + idx) * (0.22 / (1 + idx * 0.35))
            pad += 0.05 * np.sin(2 * np.pi * f * 2.0 * t)
        fade = np.minimum(1.0, np.minimum(np.arange(length) / (0.35 * SR), (length - np.arange(length)) / (0.5 * SR)))
        mix[start : start + length] += pad * fade * 0.5

    # арпеджио: восьмые ноты по аккорду
    for eighth in range(bars * 8):
        bar = eighth // 8
        chord = chords[(bar // 2) % 4]
        semi = chord[eighth % len(chord)] + 12
        start = int(eighth * beat * 0.5 * SR)
        tone = bell(note(semi, 220.0), 0.42, 0.16)
        end = min(total, start + len(tone))
        mix[start:end] += tone[: end - start]

    # «винил»: тихий шум + редкие щелчки
    mix += noise(total, rng, 40) * 0.012
    for _ in range(14):
        pos = rng.integers(0, total - 400)
        mix[pos : pos + 300] += noise(300, rng, 6) * 0.05

    # хвост в начало для бесшовного цикла
    tail = int(0.5 * SR)
    mix[:tail] += mix[-tail:] * 0.5
    return stereo(mix, 0.25)


def music_battle() -> np.ndarray:
    """Бой: пульсирующий бас, бочка, хэты, тревожный рифф."""
    bpm = 108.0
    beat = 60.0 / bpm
    bars = 8
    total = int(bars * 4 * beat * SR)
    rng = np.random.default_rng(2024)
    mix = np.zeros(total)

    bass_line = [0, 0, 7, 0, 5, 0, 7, 3]
    for eighth in range(bars * 4 * 2):
        semi = bass_line[eighth % len(bass_line)]
        start = int(eighth * beat * 0.5 * SR)
        if start >= total:
            break
        f = note(semi, 55.0)
        dur = beat * 0.45
        sig = sweep(f, f * 0.98, dur, 0.5)
        end = min(total, start + len(sig))
        mix[start:end] += sig[: end - start] * 0.9

    # бочка на каждую долю
    for b in range(bars * 4):
        start = int(b * beat * SR)
        kick = sweep(120.0, 48.0, 0.16, 0.55)
        end = min(total, start + len(kick))
        mix[start:end] += kick[: end - start]

    # хэты на восьмые
    for i in range(bars * 8):
        start = int(i * beat * 0.5 * SR)
        hat = noise(int(0.05 * SR), rng, 2) * np.exp(-np.linspace(0, 6, int(0.05 * SR))) * 0.12
        end = min(total, start + len(hat))
        mix[start:end] += hat[: end - start]

    # тревожный рифф в верхнем регистре (каждый второй такт)
    riff = [12, 15, 17, 15]
    for bar in range(bars):
        if bar % 2:
            continue
        for i, semi in enumerate(riff):
            start = int((bar * 4 + i * 2) * beat * 0.5 * SR)
            tone = bell(note(semi, 220.0), 0.5, 0.13)
            end = min(total, start + len(tone))
            mix[start:end] += tone[: end - start]

    tail = int(0.4 * SR)
    mix[:tail] += mix[-tail:] * 0.5
    return stereo(mix, 0.3)


# ------------------------------------------------------------------ SFX -----
def sfx() -> dict[str, np.ndarray]:
    rng = np.random.default_rng(77)
    out: dict[str, np.ndarray] = {}

    # призыв: восходящий шум + звон
    rise = noise(int(0.34 * SR), rng, 3) * np.linspace(0.05, 0.5, int(0.34 * SR))
    rise += sweep(240.0, 720.0, 0.34, 0.25)
    chime = bell(note(19, 220.0), 0.55, 0.3)
    buf = np.zeros(int(0.8 * SR))
    buf[: len(rise)] += rise
    buf[int(0.16 * SR) : int(0.16 * SR) + len(chime)] += chime
    out["summon"] = buf

    # легендарка: гонг + восходящее сияние
    gong = np.zeros(int(1.6 * SR))
    for mult, weight in ((1.0, 0.6), (2.4, 0.3), (3.9, 0.18), (5.4, 0.1)):
        gong += weight * np.sin(2 * np.pi * 98.0 * mult * np.arange(len(gong)) / SR)
    gong *= np.exp(-np.arange(len(gong)) / SR * 1.9)
    shimmer = np.zeros(int(1.6 * SR))
    for i, semi in enumerate([24, 28, 31, 36]):
        tone = bell(note(semi, 220.0), 1.2, 0.12)
        start = int((0.18 + 0.12 * i) * SR)
        shimmer[start : start + len(tone)] += tone[: len(shimmer) - start]
    rise = sweep(300.0, 1400.0, 1.4, 0.12)
    n = len(gong)
    out["legendary"] = fit(gong * 0.9, n) + fit(shimmer, n) + fit(rise, n)

    # смерть: падение + глухой удар
    fall = sweep(420.0, 90.0, 0.6, 0.4) * np.linspace(1.0, 0.2, int(0.6 * SR))
    thud = sweep(90.0, 40.0, 0.35, 0.4)
    dust = noise(int(0.6 * SR), rng, 8) * np.exp(-np.linspace(0, 5, int(0.6 * SR))) * 0.16
    buf = np.zeros(int(0.9 * SR))
    buf[: len(fall)] += fall + dust
    buf[int(0.22 * SR) : int(0.22 * SR) + len(thud)] += thud
    out["death"] = buf

    # атака: резкий росчерк
    slash = noise(int(0.18 * SR), rng, 2) * np.exp(-np.linspace(0, 9, int(0.18 * SR)))
    n = len(slash)
    out["attack"] = fit(slash * 0.55, n) + fit(sweep(900.0, 220.0, 0.14, 0.25), n)

    # урон: удар
    n = int(0.22 * SR)
    out["damage"] = fit(sweep(180.0, 60.0, 0.22, 0.6), n) + fit(noise(int(0.12 * SR), rng, 4) * 0.2, n)

    # лечение: восходящее арпеджио колокольчиков
    heal = np.zeros(int(0.85 * SR))
    for i, semi in enumerate([12, 16, 19, 24]):
        tone = bell(note(semi, 220.0), 0.6, 0.2)
        start = int(0.09 * i * SR)
        heal[start : start + len(tone)] += tone[: len(heal) - start]
    out["heal"] = heal

    # сгорание: треск + шум
    crackle = np.zeros(int(0.9 * SR))
    for _ in range(48):
        pos = rng.integers(0, len(crackle) - 500)
        burst = noise(500, rng, 2) * np.exp(-np.linspace(0, 8, 500)) * rng.uniform(0.05, 0.22)
        crackle[pos : pos + 500] += burst
    crackle += noise(len(crackle), rng, 30) * np.linspace(0.25, 0.0, len(crackle))
    out["burn"] = crackle

    # клик кнопки
    click = np.zeros(int(0.07 * SR))
    click[:] = noise(len(click), rng, 2) * np.exp(-np.linspace(0, 14, len(click))) * 0.5
    click += np.sin(2 * np.pi * 1400 * np.arange(len(click)) / SR) * np.exp(-np.linspace(0, 20, len(click))) * 0.25
    out["click"] = click

    # конец хода: два тона
    end = np.zeros(int(0.7 * SR))
    first = bell(note(16, 220.0), 0.5, 0.28)
    second = bell(note(23, 220.0), 0.5, 0.26)
    end[: len(first)] += first
    end[int(0.18 * SR) : int(0.18 * SR) + len(second)] += second
    out["end_turn"] = end

    return out


# ------------------------------------------------------------ карты ---------
def card_ids() -> list[str]:
    ids: list[str] = []
    for rel in ("scripts/game_data.gd", "scripts/data/card_rules.gd"):
        text = (ROOT / rel).read_text(encoding="utf-8")
        for match in re.finditer(r'"id"\s*:\s*"([a-z0-9_]+)"', text):
            ids.append(match.group(1))
    seen, ordered = set(), []
    for card_id in ids:
        if card_id not in seen:
            seen.add(card_id)
            ordered.append(card_id)
    return ordered


def fnv(text: str) -> int:
    h = 2166136261
    for ch in text.encode("utf-8"):
        h = (h ^ ch) * 16777619 & 0xFFFFFFFF
    return h


def card_stub(card_id: str) -> np.ndarray:
    """Короткий уникальный тон: пентатоника от хеша id, колокольчик."""
    h = fnv(card_id)
    scale = [0, 3, 5, 7, 10]
    semitone = scale[h % len(scale)] + 12 * (1 + (h >> 8) % 2)
    freq = note(semitone, 220.0) * (1.0 + ((h >> 4) % 5) * 0.003)
    dur = 0.36 + ((h >> 12) % 5) * 0.05
    tone = bell(freq, dur, 0.55)
    # лёгкая «текстура» карты — второй тон квинтой тише
    tone = tone + fit(bell(freq * 1.5, dur * 0.8, 0.18), len(tone))
    return tone


# ------------------------------------------------------------ main ----------
def main() -> int:
    print("Музыка:")
    write(AUDIO / "music" / "menu.ogg", music_menu(), 0.62)
    write(AUDIO / "music" / "battle.ogg", music_battle(), 0.66)

    print("SFX:")
    for name, data in sfx().items():
        write(AUDIO / "sfx" / f"{name}.ogg", data, 0.8)

    ids = card_ids()
    print(f"Заглушки карт: {len(ids)}")
    for card_id in ids:
        write(AUDIO / "cards" / f"{card_id}.ogg", card_stub(card_id), 0.55)

    print(f"Готово: {len(ids)} карточек, 2 трека, 9 SFX")
    return 0


if __name__ == "__main__":
    sys.exit(main())
