"""The instruments of the band that plays Moonlit Beacon. Standard library only.

A village band on a paper night: zithers of silk (gayageum, geomungo), a bamboo flute
(daegeum), the two-string fiddle (haegeum), reed pipes (piri, taepyeongso) and the farmers'
percussion (janggu, buk, jing, kkwaenggwari), with a temple block, wind bells and what lives
in the grass. Everything is computed here, nothing is sampled, so there is no licence to keep.

`Score` lays them on a circle: what rings past the last bar comes back in the first, which is
why a loop has no seam. `build_combat_audio.py` writes the pieces and the effects with it.
"""

from __future__ import annotations

import math

RATE = 22050
TAU = 2.0 * math.pi
Wave = list


class Dice:
    """Noise and small human unevenness from a fixed seed, the same on every machine."""

    def __init__(self, seed: int) -> None:
        self.state = (seed * 2654435761 + 12345) & 0x7FFFFFFF

    def noise(self) -> float:
        self.state = (1103515245 * self.state + 12345) & 0x7FFFFFFF
        return self.state / 1073741823.5 - 1.0


def hertz(semitones_from_a4: float) -> float:
    return 440.0 * 2.0 ** (semitones_from_a4 / 12.0)


def silence(seconds: float) -> Wave:
    return [0.0] * int(seconds * RATE)


def lay(under: Wave, over: Wave, at: float = 0.0, gain: float = 1.0) -> Wave:
    """Mix `over` into `under` at a second; what does not fit is cut."""
    start = int(at * RATE)
    stop = min(len(over), len(under) - start)
    for i in range(max(stop, 0)):
        under[start + i] += over[i] * gain
    return under


def level(wave: Wave, peak: float = 1.0) -> Wave:
    loudest = max(max(wave), -min(wave), 1e-9)
    gain = peak / loudest
    return [one * gain for one in wave]


def closed(wave: Wave, seconds: float = 0.012) -> Wave:
    """Let the end run out to nothing."""
    width = min(int(seconds * RATE), len(wave))
    for i in range(width):
        wave[-1 - i] *= i / width
    return wave


def mellow(wave: Wave, amount: float) -> Wave:
    """One-pole low pass; `amount` near 1 leaves all of it, near 0 only the low end."""
    last = 0.0
    out = []
    for one in wave:
        last += amount * (one - last)
        out.append(last)
    return out


def airy(wave: Wave, amount: float) -> Wave:
    """What `mellow` takes away."""
    low = mellow(wave, amount)
    return [one - under for one, under in zip(wave, low)]


def band(wave: Wave, freq: float, narrow: float) -> Wave:
    """A resonance: a body of wood or skin answering at `freq`."""
    turn = TAU * freq / RATE
    alpha = math.sin(turn) / (2.0 * narrow)
    scale = 1.0 / (1.0 + alpha)
    b = alpha * scale
    a1 = -2.0 * math.cos(turn) * scale
    a2 = (1.0 - alpha) * scale
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in wave:
        y = b * (x - x2) - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def hiss(seconds: float, fade: float, seed: int) -> Wave:
    dice = Dice(seed)
    drop = math.exp(-fade / RATE)
    gain = 1.0
    out = []
    for _ in range(int(seconds * RATE)):
        out.append(dice.noise() * gain)
        gain *= drop
    return out


def partials(seconds: float, parts: list, rise: float = 0.0008) -> Wave:
    """Struck metal, wood or skin: `(hertz, loudness, fading per second)` each."""
    total = int(seconds * RATE)
    out = [0.0] * total
    for freq, loud, fade in parts:
        if freq > 9800.0:
            continue
        # A rotating pair instead of a sine per sample.
        c, s = math.cos(TAU * freq / RATE), math.sin(TAU * freq / RATE)
        drop = math.exp(-fade / RATE)
        x, y = loud, 0.0
        for i in range(total):
            out[i] += y
            x, y = (x * c - y * s) * drop, (x * s + y * c) * drop
    head = max(int(rise * RATE), 1)
    for i in range(min(head, total)):
        out[i] *= i / head
    return out


def slide(low: float, high: float, seconds: float, bend: float = 1.0, second: float = 0.2,
          fade: float = 1.4) -> Wave:
    """One voice that slides from one pitch to another and runs out."""
    total = int(seconds * RATE)
    out = []
    turn = 0.0
    for i in range(total):
        pos = i / total
        turn += TAU * (low + (high - low) * pos ** bend) / RATE
        out.append((math.sin(turn) + second * math.sin(2.0 * turn)) * min(1.0, i / 60.0)
                   * (1.0 - pos) ** fade)
    return out


def rush(seconds: float, start: float, stop: float, seed: int, peak: float = 0.5) -> Wave:
    """Air: noise through a gap that opens or closes. `start` and `stop` run 0 to 1."""
    dice = Dice(seed)
    total = int(seconds * RATE)
    low = under = 0.0
    out = []
    for i in range(total):
        pos = i / total
        gap = 0.02 + 0.5 * (start + (stop - start) * pos) ** 2
        low += gap * (dice.noise() - low)
        under += gap * 0.25 * (low - under)
        swell = pos / peak if pos < peak else (1.0 - pos) / (1.0 - peak)
        out.append((low - under) * swell * swell * (3.0 - 2.0 * swell))
    return out


# --- silk strings -------------------------------------------------------------

def _string(freq: float, seconds: float, soft: float, keep: float, seed: int,
            nail: float) -> tuple:
    """A plucked string (Karplus and Strong) at the nearest whole period, and its real pitch."""
    period = max(int(round(RATE / freq - 0.5)), 2)
    dice = Dice(seed)
    ring = []
    last = 0.0
    for _ in range(period + 1):
        last += soft * (dice.noise() - last)
        ring.append(last)
    middle = math.fsum(ring) / len(ring)
    ring = [one - middle for one in ring]
    # Where the finger plucks: overtones with a knot there stay quiet.
    knot = max(int(period * nail), 1)
    ring = [ring[i] - 0.85 * ring[i - knot] for i in range(len(ring))]
    loud = max(max(ring), -min(ring), 1e-9)
    out = [one / loud for one in ring]
    total = int(seconds * RATE * 1.13) + period + 4
    hold = keep ** (period / RATE)
    here, there = 0.55 * hold, 0.45 * hold
    for i in range(len(out), total):
        out.append(here * out[i - period] + there * out[i - period - 1])
    return out, RATE / (period + 0.45)


def zither(freq: float, seconds: float, seed: int = 1, soft: float = 0.55, keep: float = 0.12,
           nail: float = 0.13, shake: float = 0.0, press: float = 0.0, wood: float = 0.25,
           body: float = 260.0) -> Wave:
    """Gayageum. `shake` is the left hand's vibrato in semitones, `press` a pitch pushed up to."""
    raw, own = _string(freq, seconds, soft, keep, seed, nail)
    total = int(seconds * RATE)
    out = []
    at = 0.0
    last = len(raw) - 2
    rate = freq / own
    for block in range(0, total, 64):
        t = block / RATE
        bend = 0.0
        if shake:
            bend += shake * min(max(t - 0.16, 0.0) * 4.0, 1.0) * math.sin(TAU * 5.2 * t)
        if press:
            bend -= press * math.exp(-t * 26.0)
        speed = rate * 2.0 ** (bend / 12.0) if bend else rate
        for _ in range(min(64, total - block)):
            if at >= last:
                out.append(0.0)
                continue
            whole = int(at)
            part = at - whole
            out.append(raw[whole] + (raw[whole + 1] - raw[whole]) * part)
            at += speed
    if wood:
        lay(out, partials(0.09, [(body, 1.0, 55.0), (body * 2.3, 0.5, 80.0)]), 0.0, wood)
    return closed(out, 0.03)


def geomungo(freq: float, seconds: float, seed: int = 1, shake: float = 0.0) -> Wave:
    """The low zither, struck with a bamboo stick that also hits the board."""
    out = zither(freq, seconds, seed, 0.36, 0.10, 0.08, shake, 0.0, 0.5, 170.0)
    lay(out, band(hiss(0.05, 90.0, seed + 7), 1500.0, 1.2), 0.0, 1.1)
    return out


# --- wind and bow -------------------------------------------------------------

#: overtones, attack, release, vibrato (semitones, hertz), breath, scoop from below (semitones)
VOICES = {
    "daegeum": ((1.0, 0.42, 0.30, 0.10, 0.07, 0.03), 0.07, 0.10, 0.34, 4.9, 0.05, 0.5),
    "haegeum": ((1.0, 0.74, 0.62, 0.52, 0.30, 0.26, 0.15, 0.10, 0.06, 0.04), 0.05, 0.07, 0.42, 5.7, 0.025, 1.1),
    "piri": ((0.8, 1.0, 0.75, 0.62, 0.40, 0.22, 0.14, 0.08, 0.04), 0.035, 0.06, 0.40, 5.3, 0.04, 0.8),
    "taepyeongso": ((0.7, 0.9, 1.0, 0.72, 0.55, 0.36, 0.22, 0.12, 0.06), 0.02, 0.05, 0.30, 5.9, 0.03, 0.6),
}
_tables: dict = {}


def _table(voice: str, freq: float) -> Wave:
    parts = VOICES[voice][0]
    count = max(1, min(len(parts), int(9000.0 / freq)))
    key = (voice, count)
    if key not in _tables:
        table = [math.fsum(parts[n] * math.sin(TAU * (n + 1) * i / 1024.0 + 0.7 * n * n)
                           for n in range(count)) for i in range(1025)]
        loud = max(max(table), -min(table))
        _tables[key] = [one / loud for one in table]
    return _tables[key]


def blown(voice: str, freq: float, seconds: float, seed: int = 1, come: float = 0.0,
          loud: float = 1.0, shake: float = 1.0, tail: float = 0.0) -> Wave:
    """One held note. `come` is where it slides in from, `tail` where it falls to (semitones)."""
    _parts, attack, release, deep, fast, breath, scoop = VOICES[voice]
    table = _table(voice, freq * 1.06)
    dice = Dice(seed)
    total = int((seconds + release) * RATE)
    from_below = come if come else -scoop
    haste = 22.0 if come else 34.0
    turn = wind = gain = 0.0
    out = []
    for block in range(0, total, 48):
        t = block / RATE
        bend = from_below * math.exp(-t * haste)
        bend += shake * deep * min(max(t - 0.20, 0.0) * 2.6, 1.0) * math.sin(TAU * fast * t)
        if tail and t > seconds * 0.6:
            bend += tail * ((t - seconds * 0.6) / (seconds * 0.4 + release)) ** 1.6
        step = freq * 2.0 ** (bend / 12.0) / RATE * 1024.0
        after = (block + 48) / RATE
        goal = min(after / attack, 1.0) * (0.86 + 0.14 * math.sin(math.pi * min(after / seconds, 1.0)))
        if after > seconds:
            goal *= max(1.0 - (after - seconds) / release, 0.0)
        slope = (goal - gain) / 48.0
        for _ in range(min(48, total - block)):
            gain += slope
            turn += step
            if turn >= 1024.0:
                turn -= 1024.0
            wind += 0.35 * (dice.noise() - wind)
            whole = int(turn)
            tone = table[whole] + (table[whole + 1] - table[whole]) * (turn - whole)
            out.append((tone + wind * breath * (1.0 + 2.0 * math.exp(-t * 18.0))) * gain * loud)
    return out


# --- skin, brass and wood -------------------------------------------------------

def gung(seed: int = 1) -> Wave:
    """The low, open skin of the janggu."""
    out = silence(0.42)
    turn = 0.0
    for i in range(len(out)):
        t = i / RATE
        turn += TAU * (96.0 + 46.0 * math.exp(-t * 34.0)) / RATE
        out[i] = (math.sin(turn) + 0.32 * math.sin(2.02 * turn) * math.exp(-t * 9.0)) * math.exp(-t * 10.5)
    lay(out, mellow(hiss(0.03, 130.0, seed), 0.25), 0.0, 0.9)
    return closed(out)


def deok(seed: int = 2, soft: bool = False) -> Wave:
    """The tight skin, whipped with a bamboo stick."""
    out = silence(0.16 if not soft else 0.09)
    lay(out, band(hiss(0.12, 42.0 if not soft else 80.0, seed), 1150.0, 1.1), 0.0, 1.7)
    lay(out, partials(0.09, [(392.0, 0.6, 42.0), (655.0, 0.34, 60.0)]), 0.0, 0.8)
    lay(out, airy(hiss(0.012, 380.0, seed + 3), 0.4), 0.0, 0.8)
    return closed(level(out, 0.9 if not soft else 0.5))


def roll(cell: float, seed: int = 3) -> Wave:
    """Deo-reo-reo-reo: the stick let bounce."""
    out = silence(cell * 2.0 + 0.1)
    for n in range(5):
        lay(out, deok(seed + n, True), cell * 2.0 * (1.0 - (1.0 - n / 5.0) ** 1.12), 1.0 - 0.13 * n)
    return out


def buk(seed: int = 4, soft: bool = False) -> Wave:
    """The barrel drum of the march."""
    out = silence(0.36)
    turn = 0.0
    for i in range(len(out)):
        t = i / RATE
        turn += TAU * (118.0 + 60.0 * math.exp(-t * 40.0)) / RATE
        out[i] = (math.sin(turn) + 0.45 * math.sin(1.59 * turn) * math.exp(-t * 16.0)) * math.exp(-t * 13.0)
    lay(out, band(hiss(0.05, 70.0, seed), 420.0, 0.9), 0.0, 1.0)
    return closed(level(out, 0.6 if soft else 1.0))


def rim(seed: int = 5) -> Wave:
    out = partials(0.07, [(910.0, 1.0, 70.0), (1460.0, 0.6, 90.0), (2330.0, 0.3, 120.0)])
    return closed(lay(out, hiss(0.01, 400.0, seed), 0.0, 0.3))


def jing(seconds: float = 3.0, base: float = 176.0) -> Wave:
    """The great gong: it swells after the blow and its pitch waves."""
    out = partials(seconds, [
        (base, 1.0, 1.15), (base * 1.006, 0.7, 1.05), (base * 2.0, 0.55, 1.7), (base * 2.013, 0.35, 1.6),
        (base * 2.74, 0.34, 2.6), (base * 3.61, 0.20, 3.4), (base * 5.2, 0.10, 6.0), (base * 6.9, 0.05, 9.0)], 0.02)
    return closed(level(out), 0.3)


def kkwaenggwari(held: bool = False, seed: int = 6) -> Wave:
    """The small brass gong that leads; `held` is a hand laid against its back."""
    fade = 34.0 if held else 8.5
    out = partials(0.1 if held else 0.42, [
        (612.0, 0.8, fade), (921.0, 0.55, fade * 1.1), (1287.0, 0.8, fade * 1.3), (1301.0, 0.4, fade * 1.2),
        (1874.0, 0.42, fade * 1.7), (2590.0, 0.30, fade * 2.3), (3480.0, 0.16, fade * 3.2)])
    lay(out, airy(hiss(0.012, 420.0, seed), 0.5), 0.0, 0.35)
    return closed(level(out, 0.55 if held else 0.9), 0.02)


def moktak(freq: float = 610.0) -> Wave:
    """The temple block."""
    return closed(partials(0.16, [(freq, 1.0, 30.0), (freq * 1.72, 0.32, 52.0), (freq * 2.9, 0.12, 90.0)]))


def wind_bell(freq: float = 1760.0, seconds: float = 1.4) -> Wave:
    """The little bell under a temple roof."""
    return closed(partials(seconds, [
        (freq, 1.0, 3.6 / seconds * 1.4), (freq * 1.003, 0.5, 3.2 / seconds * 1.4), (freq * 2.71, 0.34, 8.0 / seconds),
        (freq * 4.9, 0.12, 15.0 / seconds)]), 0.05)


def bak(seed: int = 8) -> Wave:
    """Six slats of wood let fall together."""
    out = silence(0.2)
    for n in range(6):
        lay(out, partials(0.06, [(1180.0 + 130.0 * n, 0.8, 85.0), (2450.0 + 210.0 * n, 0.4, 130.0)]),
            0.006 * n * (1.0 - 0.07 * n), 0.5 + 0.1 * n)
        lay(out, hiss(0.008, 500.0, seed + n), 0.006 * n, 0.25)
    return closed(level(out))


# --- the night round about ------------------------------------------------------

def cricket(seed: int = 9) -> Wave:
    out = silence(0.36)
    for n in range(4):
        chirp = partials(0.055, [(4210.0, 1.0, 30.0), (4330.0, 0.4, 30.0)], 0.012)
        lay(out, chirp, 0.07 * n + 0.004 * (seed % 3), 0.6 + 0.12 * n)
    return closed(out)


def croak(base: float = 47.0, seconds: float = 0.32, seed: int = 10) -> Wave:
    """A frog: a row of little pops in a round mouth."""
    out = silence(seconds + 0.06)
    dice = Dice(seed)
    t = 0.0
    while t < seconds:
        pos = t / seconds
        mouth = 430.0 + 520.0 * math.sin(math.pi * min(pos * 1.25, 1.0))
        lay(out, partials(0.03, [(mouth, 1.0, 160.0), (mouth * 2.1, 0.4, 210.0)]), t,
            math.sin(math.pi * (0.12 + 0.86 * pos)) * (0.92 + 0.08 * dice.noise()))
        t += 1.0 / (base * (1.0 + 0.35 * pos))
    return closed(level(out))


def snip(seed: int = 11) -> Wave:
    """Scissors through thick paper."""
    out = silence(0.12)
    lay(out, airy(hiss(0.05, 60.0, seed), 0.55), 0.0, 0.7)
    lay(out, partials(0.07, [(3120.0, 0.5, 70.0), (4670.0, 0.34, 90.0)]), 0.0, 0.6)
    lay(out, partials(0.06, [(2280.0, 0.6, 85.0), (5210.0, 0.3, 120.0)]), 0.045, 0.8)
    lay(out, airy(hiss(0.02, 220.0, seed + 1), 0.6), 0.045, 0.8)
    return closed(level(out))


# --- a piece of music -------------------------------------------------------------

#: Bright: sol la do re mi. Dark: la do re mi sol.
PYEONG = (0, 2, 5, 7, 9)
GYEMYEON = (0, 3, 5, 7, 10)
_STEPS = "0123456789abcdef"

DRUMS = {
    # janggu
    "O": lambda c: [(gung(), 1.0), (deok(), 0.62)],
    "o": lambda c: [(gung(), 0.86)],
    "x": lambda c: [(deok(), 0.72)],
    "t": lambda c: [(deok(12, True), 0.7)],
    "r": lambda c: [(roll(c), 0.8)],
    # buk
    "B": lambda c: [(buk(), 1.0)],
    "b": lambda c: [(buk(14, True), 0.9)],
    "i": lambda c: [(rim(), 0.5)],
    # brass and wood
    "K": lambda c: [(kkwaenggwari(), 1.5)],
    "k": lambda c: [(kkwaenggwari(True), 1.5)],
    "J": lambda c: [(jing(), 1.0)],
    "m": lambda c: [(moktak(), 0.9)],
    "n": lambda c: [(moktak(486.0), 0.9)],
    "w": lambda c: [(wind_bell(1975.0), 0.7)],
    "v": lambda c: [(wind_bell(2637.0, 1.1), 0.5)],
    "z": lambda c: [(cricket(), 0.6)],
    "q": lambda c: [(croak(), 0.8)],
    "Q": lambda c: [(croak(34.0, 0.4, 21), 0.9)],
    "*": lambda c: [(bak(), 0.9)],
}


class Score:
    """Bars of equal cells on a circle.

    A line is one string per bar, one letter per cell. In a tune a letter is a step of the scale
    counted from `base`, `-` holds, `.` rests; after a letter `^` slides in from the step above,
    `_` from the step below, and `~` lets the end fall.
    """

    def __init__(self, bars: int, cells: int, cell: float, seed: int) -> None:
        self.bars, self.cells, self.cell = bars, cells, cell
        self.size = int(round(bars * cells * cell * RATE))
        self.dry = [0.0] * self.size
        self.wet = [0.0] * self.size
        self.dice = Dice(seed)
        self.seed = seed
        self._kit: dict = {}

    def _drop(self, wave: Wave, at: float, gain: float, room: float) -> None:
        size = self.size
        start = (int(at * RATE) + 70) % size
        dry, wet = self.dry, self.wet
        send = gain * room
        for first in range(0, len(wave), size):
            piece = wave[first:first + size]
            head = min(len(piece), size - start)
            for offset, part in ((start, piece[:head]), (0, piece[head:])):
                for i, one in enumerate(part, offset):
                    dry[i] += one * gain
                    wet[i] += one * send

    def _late(self, much: float = 0.006) -> float:
        return much * (self.dice.noise() + 1.0) * 0.5

    def beat(self, line: list, gain: float = 1.0, room: float = 0.12) -> None:
        for bar, text in enumerate(line):
            text = text.replace(" ", "")
            if not text:
                continue
            assert len(text) == self.cells, (bar, text, len(text))
            for cell, mark in enumerate(text):
                if mark == ".":
                    continue
                if mark not in self._kit:
                    self._kit[mark] = DRUMS[mark](self.cell)
                hand = gain * (1.0 + 0.10 * self.dice.noise()) * (1.0 if cell % 3 == 0 or cell == 0 else 0.9)
                at = (bar * self.cells + cell) * self.cell + self._late()
                for wave, loud in self._kit[mark]:
                    self._drop(wave, at, loud * hand, room)

    def _notes(self, line: list) -> list:
        """`(first cell, cells, step, marks)` of every note; a hold may cross a bar line."""
        notes: list = []
        at = 0
        for bar, text in enumerate(line):
            text = text.replace(" ", "")
            if not text:
                at = (bar + 1) * self.cells
                continue
            for mark in text:
                if mark in "^_~":
                    notes[-1][3] += mark
                    continue
                if mark == "-":
                    notes[-1][1] += 1
                elif mark != ".":
                    notes.append([at, 1, _STEPS.index(mark), ""])
                at += 1
            assert at == (bar + 1) * self.cells, (bar, text, at)
        return notes

    def tune(self, voice: str, line: list, base: float, scale: tuple, gain: float,
             room: float = 0.25, ring: float = 0.0, gap: float = 0.94) -> None:
        """`base` is step 0 in semitones from A4. `ring` lets a string sound past its cells."""
        pitch = lambda step: base + scale[step % len(scale)] + 12 * (step // len(scale))  # noqa: E731
        last = None
        for number, (at, cells, step, marks) in enumerate(self._notes(line)):
            seconds = cells * self.cell
            here = pitch(step)
            seed = self.seed * 131 + number * 17
            hand = gain * (1.0 + 0.07 * self.dice.noise()) * (1.0 if at % 3 == 0 else 0.92)
            # A plucked string is over at once and a pipe is not: bring them to one table.
            hand *= 0.86 if voice in VOICES else 1.0 if voice == "geomungo" else 1.6
            held = seconds > 0.42
            if voice in VOICES:
                come = 0.0
                if "^" in marks:
                    come = pitch(step + 1) - here
                elif "_" in marks:
                    come = pitch(step - 1) - here
                elif last is not None and last[0] == at and abs(last[1] - here) <= 5 and voice == "haegeum":
                    come = (last[1] - here) * 0.8
                wave = blown(voice, hertz(here), seconds * gap, seed, come, 1.0, 1.0 if held else 0.3,
                             -3.0 if "~" in marks else 0.0)
            elif voice == "geomungo":
                wave = geomungo(hertz(here), max(seconds, 0.3) + ring, seed, 0.25 if held else 0.0)
            else:
                wave = zither(hertz(here), max(seconds, 0.3) + ring, seed, shake=0.32 if held else 0.0,
                              press=(here - pitch(step - 1)) if "_" in marks else 0.0)
            self._drop(wave, at * self.cell + self._late(0.008), hand, room)
            last = (at + cells, here)

    def finish(self, room: float = 0.5) -> Wave:
        """Add the yard the band plays in: four echoes run twice round the circle, so it is full
        when the loop begins."""
        size = self.size
        tail = [0.0] * size
        for delay, back in ((1187, 0.76), (1423, 0.73), (1667, 0.70), (1913, 0.66)):
            ring = [0.0] * delay
            at = 0
            low = 0.0
            for lap in range(2):
                for i, one in enumerate(self.wet):
                    old = ring[at]
                    low += 0.42 * (old - low)
                    ring[at] = one + low * back
                    at += 1
                    if at == delay:
                        at = 0
                    if lap:
                        tail[i] += old
        out = [one + echo * room * 0.25 for one, echo in zip(self.dry, tail)]
        # Nothing below what a small speaker can move.
        low = 0.0
        for i, one in enumerate(out):
            low += 0.011 * (one - low)
            out[i] = one - low
        # A soft knee instead of a hard peak: a drum on top of the band does not push it down.
        loud = sorted(abs(one) for one in out[::37])[int(size / 37 * 0.985)]
        out = [math.tanh(one / loud * 0.62) for one in out]
        width = 40
        for i in range(width):
            gain = 0.5 - 0.5 * math.cos(math.pi * i / width)
            out[i] *= gain
            out[-1 - i] *= gain
        return out
