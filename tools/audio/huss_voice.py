"""The recorded HUSS: measure the take, render the crowd's voices from it, write the game's data.

    python tools/audio/huss_voice.py build     measure, render the crowd file, report, write the module
    python tools/audio/huss_voice.py module    write the module only (after recording an uploaded id)

The plan is assets/audio/voice.json: which recording, which crowd voices (pitch and formant shifts,
tone) and the Roblox ids once uploaded. The recording and everything rendered from it live in
assets/audio/_local/, which Git ignores: they are not ours to redistribute (assets/SOURCES.md).

Output:
  StarterPlayerScripts/Client/VoiceTakes.luau   generated; never edit by hand
  assets/audio/_local/<crowd file>               the crowd's voices, one after another, to upload
  assets/audio/_local/report/                    pictures of what was measured

A word is measured, never cut by the clock: its vowel nucleus is the loudest stretch, its beat is
where it first comes within 6 dB of that (where a listener hears the word land), and the cut between
two words is the quietest moment between one word's hiss and the next one's breath.

A crowd voice is the same performance said by a different person: Rubber Band (in ffmpeg) moves the
pitch, and the formants separately (resample by the formant ratio, then restore the duration and set
the pitch with formants preserved), then a little tone. Timing is left exactly as performed: the
game gives each voice its own looseness.

Needs numpy and ffmpeg built with librubberband (the gyan.dev full build has it).
"""

import hashlib
import json
import struct
import subprocess
import sys
import wave
import zlib
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
PLAN = ROOT / "assets" / "audio" / "voice.json"
LOCAL = ROOT / "assets" / "audio" / "_local"
REPORT = LOCAL / "report"
MODULE = ROOT / "StarterPlayerScripts" / "Client" / "VoiceTakes.luau"
SR = 44100
WORDS = 3  # Config.TRIPLE_EVERY: HUSS HUSS HUSS

TONES = {
    "none": [],
    "nasal": ["highpass=f=220", "equalizer=f=1300:t=q:w=1.2:g=5"],
    "chest": ["equalizer=f=190:t=q:w=0.9:g=3", "lowpass=f=7500"],
    "dark": ["lowpass=f=5200", "equalizer=f=320:t=q:w=1:g=2"],
    "bright": ["highpass=f=170", "equalizer=f=3000:t=q:w=1.2:g=3"],
    "thin": ["highpass=f=320", "equalizer=f=1900:t=q:w=1:g=2.5"],
    "rough": ["volume=1.8", "asoftclip=type=tanh", "lowpass=f=9000"],
}


# --- audio in and out ---------------------------------------------------------------------------------
def decode(path: Path) -> np.ndarray:
    """Any file ffmpeg reads, as mono float at SR."""
    out = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(out, dtype="<f4").astype(np.float64)


def ffmpeg_filter(x: np.ndarray, chain: list) -> np.ndarray:
    if not chain:
        return x.copy()
    out = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
         "-af", ",".join(chain), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        input=x.astype("<f4").tobytes(), check=True, capture_output=True,
    ).stdout
    return np.frombuffer(out, dtype="<f4").astype(np.float64)


def to_pcm(x: np.ndarray) -> np.ndarray:
    return np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")


def write_pcm(path: Path, pcm: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.astype("<i2").tobytes())


def write_wav(path: Path, x: np.ndarray) -> None:
    write_pcm(path, to_pcm(x))


def read_pcm(path: Path) -> np.ndarray:
    """A file this tool wrote (16-bit mono at SR), exactly as stored."""
    with wave.open(str(path), "rb") as w:
        assert w.getsampwidth() == 2 and w.getnchannels() == 1 and w.getframerate() == SR
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").copy()


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


# --- measuring -----------------------------------------------------------------------------------------
HOP = 0.001


def envelope(x: np.ndarray, window: float = 0.008) -> np.ndarray:
    hop, win = int(SR * HOP), int(SR * window)
    pad = np.concatenate([np.zeros(win // 2), x, np.zeros(win)])
    count = len(x) // hop + 1
    idx = np.arange(win)[None, :] + hop * np.arange(count)[:, None]
    return 10 * np.log10((pad[idx] ** 2).mean(axis=1) + 1e-12)


def pitch_of(x: np.ndarray, start: float, length: float = 0.05) -> float:
    """Median fundamental (Hz) over a stretch of vowel, by autocorrelation."""
    win = int(SR * 0.03)
    values = []
    for t in np.arange(start, start + length, 0.005):
        a = int(t * SR)
        seg = x[a:a + win]
        if len(seg) < win:
            break
        seg = seg - seg.mean()
        ac = np.fft.irfft(np.abs(np.fft.rfft(seg, 2 * win)) ** 2)[:win]
        if ac[0] <= 0:
            continue
        ac = ac / ac[0]
        lo, hi = int(SR / 700), int(SR / 70)
        lag = lo + int(np.argmax(ac[lo:hi]))
        if ac[lag] > 0.4:
            values.append(SR / lag)
    return float(np.median(values)) if values else 0.0


def measure(x: np.ndarray, label: str) -> list:
    """The three words of a take: start, beat, stop (seconds into x), and how loud each is."""
    db = envelope(x)
    t = np.arange(len(db)) * HOP
    smooth = np.convolve(db, np.ones(15) / 15, mode="same")
    top = smooth.max()
    peaks = []
    for i in np.argsort(-smooth):
        if smooth[i] < top - 8:
            break
        if all(abs(t[i] - t[j]) > 0.12 for j in peaks):
            peaks.append(int(i))
        if len(peaks) == WORDS:
            break
    if len(peaks) < WORDS:
        raise SystemExit(f"{label}: found {len(peaks)} words, expected {WORDS} (HUSS HUSS HUSS)")
    peaks.sort()
    floor = float(np.percentile(db, 10))
    cuts = []
    for a, b in zip(peaks, peaks[1:]):
        lo, hi = a + int(0.08 / HOP), b - int(0.004 / HOP)
        cuts.append(lo + int(np.argmin(db[lo:hi])))
    first = int(np.argmax(db > floor + 12))
    start0 = max(0, first - int(0.008 / HOP))
    last = peaks[-1]
    after = np.nonzero(db[last:] < floor + 8)[0]
    end = min(len(db) - 1, last + (int(after[0]) if len(after) else len(db) - last - 1) + int(0.015 / HOP))
    bounds = [start0] + cuts + [end]
    words = []
    for k in range(WORDS):
        a, b = bounds[k], bounds[k + 1]
        peak = a + int(np.argmax(db[a:b]))
        beat = a + int(np.argmax(db[a:peak + 1] >= db[peak] - 6))
        words.append({
            "start": t[a], "beat": t[beat], "stop": min(t[b], len(x) / SR), "peak": float(db[peak]),
            "hz": pitch_of(x, t[beat] + 0.005),
        })
    return words


def measure_one(y: np.ndarray, label: str) -> dict:
    """One word (a shout): its start, beat and stop, as `measure` finds them for three."""
    db = envelope(y)
    t = np.arange(len(db)) * HOP
    floor = float(np.percentile(db, 10))
    peak = int(np.argmax(db))
    if db[peak] < floor + 15:
        raise SystemExit(f"{label}: no word found")
    first = int(np.argmax(db > floor + 12))
    start = max(0, first - int(0.008 / HOP))
    beat = start + int(np.argmax(db[start:peak + 1] >= db[peak] - 6))
    after = np.nonzero(db[peak:] < floor + 8)[0]
    stop = min(len(db) - 1, peak + (int(after[0]) if len(after) else len(db) - peak - 1) + int(0.015 / HOP))
    return {"start": t[start], "beat": t[beat], "stop": min(t[stop], len(y) / SR), "peak": float(db[peak]),
            "hz": pitch_of(y, t[beat] + 0.005)}


def active_rms(x: np.ndarray) -> float:
    db = envelope(x, 0.02)
    hop = int(SR * HOP)
    loud = db > db.max() - 20
    frames = [x[i * hop:i * hop + int(SR * 0.02)] for i in np.nonzero(loud)[0]]
    return float(np.sqrt(np.mean(np.concatenate(frames) ** 2)))


# --- rendering ------------------------------------------------------------------------------------------
def render(x: np.ndarray, voice: dict) -> np.ndarray:
    """The take said by another person: pitch and formants moved separately, then its tone."""
    pitch, formant = 2 ** (voice.get("pitch", 0) / 12), 2 ** (voice.get("formant", 0) / 12)
    # `tempo` > 1 says it faster, < 1 drawn out: a person's own pace (or a shout, held).
    pace = voice.get("tempo", 1)
    pad = np.concatenate([np.zeros(int(SR * 0.1)), x, np.zeros(int(SR * 0.25))])
    chain = []
    if abs(formant - 1) > 1e-6:
        rate = int(round(SR * formant))
        formant = rate / SR
        chain += [f"asetrate={rate}", f"aresample={SR}:resampler=soxr:precision=28"]
    tempo, shift = pace / formant, pitch / formant
    if abs(tempo - 1) > 1e-6 or abs(shift - 1) > 1e-6:
        chain.append(
            f"rubberband=tempo={tempo:.6f}:pitch={shift:.6f}:formant=preserved:pitchq=quality"
            # mixed transients and a short window smear the least between words (measured on the
            # bass voice: +0.5 dB over the take in the gaps, against +1.9 dB for the defaults)
            f":transients={voice.get('transients', 'mixed')}:window={voice.get('window', 'short')}"
        )
    chain += TONES[voice.get("tone", "none")]
    y = ffmpeg_filter(pad, chain)
    # Back to where the take began (the padding comes off, itself scaled by the pace), level matched.
    y = y[int(SR * 0.1 / pace):]
    y = y[: int(len(x) / pace) + int(SR * 0.06)]
    fade = int(SR * 0.004)
    y[:fade] *= np.linspace(0, 1, fade)
    y[-fade:] *= np.linspace(1, 0, fade)
    return y


def build_crowd(x: np.ndarray, plan: dict) -> tuple:
    crowd = plan["crowd"]
    gap = np.zeros(int(SR * crowd.get("gap", 0.3)))
    reference = active_rms(x)
    parts, offsets, rendered = [gap], [], []
    cursor = len(gap)
    for voice in crowd["voices"]:
        y = render(x, voice)
        y *= reference / max(active_rms(y), 1e-9) * voice.get("gain", 1)
        offsets.append(cursor / SR)
        rendered.append(y)
        parts += [y, gap]
        cursor += len(y) + len(gap)
    atlas = np.concatenate(parts)
    peak = np.abs(atlas).max()
    if peak > 0.97:
        atlas *= 0.97 / peak
        rendered = [y * 0.97 / peak for y in rendered]
    return atlas, offsets, rendered


def build_more(x: np.ndarray, plan: dict, player: list, base: np.ndarray) -> tuple:
    """The second crowd file: the first (`base`, its 16-bit samples exactly as uploaded, so its
    voices stay where they are), then more people, then shouts (the big word, drawn out). Returns
    the file's samples, and for the new voices and the shouts their offsets and renders."""
    more = plan["crowd2"]
    gap = int(SR * plan["crowd"].get("gap", 0.3))
    reference = active_rms(x)
    added, cursor = [], len(base) + gap
    voices, shouts = [], []
    for voice in more["voices"]:
        y = render(x, voice)
        y *= reference / max(active_rms(y), 1e-9) * voice.get("gain", 1)
        voices.append((cursor / SR, y))
        added.append((cursor, y))
        cursor += len(y) + gap
    big = player[2]
    word = x[int(big["start"] * SR):int(big["stop"] * SR)]
    for shout in more.get("shouts", []):
        spec = dict(shout, tempo=1 / shout.get("stretch", 1.6), transients=shout.get("transients", "crisp"))
        y = render(word, spec)
        y *= reference / max(active_rms(y), 1e-9) * shout.get("gain", 1)
        shouts.append((cursor / SR, y))
        added.append((cursor, y))
        cursor += len(y) + gap
    peak = max(np.abs(y).max() for _, y in added)
    scale = min(1.0, 0.97 / peak)
    tail = np.zeros(cursor - len(base))
    for at, y in added:
        tail[at - len(base):at - len(base) + len(y)] = y * scale
    voices = [(o, y * scale) for o, y in voices]
    shouts = [(o, y * scale) for o, y in shouts]
    return np.concatenate([base, to_pcm(tail)]), voices, shouts


# --- pictures --------------------------------------------------------------------------------------------
def write_png(path: Path, rgb: np.ndarray) -> None:
    h, w, _ = rgb.shape
    raw = b"".join(b"\x00" + rgb[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def picture(path: Path, x: np.ndarray, marks: list, width: int = 1600, height: int = 260) -> None:
    """The level (dB, -70 to 0) over time; cyan = a word starts, yellow = its beat, red = it stops."""
    db = envelope(x)
    img = np.zeros((height, width, 3), np.uint8)
    img[:, :] = (14, 16, 30)
    for level in (-60, -40, -20):
        y = int((-level) / 70 * (height - 1))
        img[y, :] = (40, 44, 70)
    cols = np.linspace(0, len(db) - 1, width).astype(int)
    for cx, i in enumerate(cols):
        lo = cols[cx - 1] if cx else i
        v = db[lo:i + 1].max() if i >= lo else db[i]
        h = int(np.clip((v + 70) / 70, 0, 1) * (height - 1))
        img[height - h:, cx] = (200, 205, 225)
    seconds = len(x) / SR
    for t, color in marks:
        cx = int(np.clip(t / seconds * (width - 1), 0, width - 1))
        img[:, cx] = color
    write_png(path, img)


CYAN, YELLOW, RED = (60, 220, 255), (255, 210, 60), (255, 70, 70)


def marks_of(words: list, offset: float = 0.0) -> list:
    out = []
    for w in words:
        out += [(offset + w["start"], CYAN), (offset + w["beat"], YELLOW), (offset + w["stop"], RED)]
    return out


# --- the module ------------------------------------------------------------------------------------------
def lua_words(words: list, offset: float = 0.0) -> str:
    items = [f"{{ start = {offset + w['start']:.3f}, beat = {offset + w['beat']:.3f}, stop = {offset + w['stop']:.3f} }}" for w in words]
    return "{ " + ", ".join(items) + " }"


def write_module(plan: dict, player: list, crowd: list, more: list | None = None, shouts: list | None = None) -> None:
    def asset(entry):
        return f'"rbxassetid://{entry["asset"]}"' if entry.get("asset") else "nil"

    def voice_line(voice, offset, words):
        return (
            f"\t\t\t{{ name = \"{voice['name']}\", pitch = {voice.get('pitch', 0)}, formant = {voice.get('formant', 0)}, "
            f"tempo = {voice.get('tempo', 1)}, words = {lua_words(words, offset)} }},"
        )

    lines = [
        "-- GENERATED by tools/audio/huss_voice.py from assets/audio/voice.json and the recording it names.",
        "-- Do not edit by hand: change the plan or the recording and run `python tools/audio/huss_voice.py build`.",
        "--",
        "-- The recorded HUSS, as measured. Each word is a slice of an uploaded recording, in seconds into it:",
        "-- where it starts, its beat (the vowel: where a listener hears the word land) and where it stops.",
        "-- `asset` is nil until the file is uploaded and its id written into voice.json.",
        "-- Source: " + plan["source"]["note"],
        "return {",
        "\tplayer = {",
        f"\t\tasset = {asset(plan['player'])},",
        f"\t\twords = {lua_words(player)},",
        "\t},",
        "\tcrowd = {",
        f"\t\tasset = {asset(plan['crowd'])},",
        "\t\tvoices = {",
    ]
    for voice, (offset, words) in zip(plan["crowd"]["voices"], crowd):
        lines.append(voice_line(voice, offset, words))
    lines += ["\t\t},", "\t},"]
    if more is not None and "crowd2" in plan:
        lines += [
            "\t-- The second crowd file begins with the first, sample for sample: the voices above are",
            "\t-- at the same places in it. Then more people, then shouts (the big word, drawn out).",
            "\tcrowd2 = {",
            f"\t\tasset = {asset(plan['crowd2'])},",
            "\t\tvoices = {",
        ]
        for voice, (offset, words) in zip(plan["crowd2"]["voices"], more):
            lines.append(voice_line(voice, offset, words))
        lines += ["\t\t},", "\t\tshouts = {"]
        for shout, (offset, word) in zip(plan["crowd2"].get("shouts", []), shouts or []):
            lines.append(
                f"\t\t\t{{ name = \"{shout['name']}\", pitch = {shout.get('pitch', 0)}, stretch = {shout.get('stretch', 1.6)}, "
                f"word = {lua_words([word], offset)[2:-2]} }},"
            )
        lines += ["\t\t},", "\t},"]
    lines += ["}", ""]
    MODULE.write_bytes("\n".join(lines).encode("utf-8"))


# --- commands ------------------------------------------------------------------------------------------
def main() -> None:
    command = sys.argv[1] if len(sys.argv) > 1 else "build"
    plan = json.loads(PLAN.read_text(encoding="utf-8"))
    source = LOCAL / plan["source"]["file"]
    if not source.exists():
        raise SystemExit(f"missing {source}: the recording is kept locally (assets/SOURCES.md says where it came from)")
    x = decode(source)
    player = measure(x, "the take")
    crowd_file = LOCAL / plan["crowd"]["file"]

    measured_path = REPORT / "measured.json"
    measured = json.loads(measured_path.read_text(encoding="utf-8")) if measured_path.exists() else {}
    uploaded = plan["crowd"].get("sha256")
    frozen = bool(plan["crowd"].get("asset")) and uploaded == (sha256(crowd_file) if crowd_file.exists() else None)
    more = shouts = None

    def describe(voice, o, words):
        hz = "/".join(f"{w['hz']:.0f}" for w in words)
        beats = " ".join(f"{(w['beat'] - w['start']) * 1000:.0f}" for w in words)
        print(f"  {voice['name']:<7} pitch {voice.get('pitch', 0):+5.1f} formant {voice.get('formant', 0):+5.1f} "
              f"tempo {voice.get('tempo', 1):.2f} {voice.get('tone', 'none'):<6} at {o:.3f}s | {hz} Hz | beats +{beats} ms")

    if command == "build":
        REPORT.mkdir(parents=True, exist_ok=True)
        picture(REPORT / "take.png", x, marks_of(player))
        print(f"take: {source.name} {len(x) / SR:.3f}s, peak {20 * np.log10(np.abs(x).max()):.1f} dBFS, sha256 {sha256(source)[:12]}")
        for k, w in enumerate(player, 1):
            print(f"  word {k}: {w['start']:.3f}-{w['stop']:.3f}s, beat {w['beat']:.3f} (+{(w['beat'] - w['start']) * 1000:.0f} ms), "
                  f"peak {w['peak']:.1f} dB, {w['hz']:.0f} Hz")
        if frozen and "crowd" in measured:
            # Uploaded: the crowd file is never rendered again (its slices are what the game plays).
            crowd = [tuple(entry) for entry in measured["crowd"]]
            print(f"crowd: {crowd_file.name} is uploaded; kept as it is")
        else:
            atlas, offsets, rendered = build_crowd(x, plan)
            write_wav(crowd_file, atlas)
            crowd = [(o, measure(y, v["name"])) for o, y, v in zip(offsets, rendered, plan["crowd"]["voices"])]
            marks = []
            for o, words in crowd:
                marks += marks_of(words, o)
            picture(REPORT / "crowd.png", atlas, marks, width=2400)
            print(f"crowd: {crowd_file.name} {len(atlas) / SR:.2f}s, sha256 {sha256(crowd_file)[:12]}")
            for voice, (o, words) in zip(plan["crowd"]["voices"], crowd):
                describe(voice, o, words)
            if plan["crowd"].get("asset"):
                print("WARNING: the crowd file differs from the one uploaded: upload it again and record the new id")
        if "crowd2" in plan:
            more_file = LOCAL / plan["crowd2"]["file"]
            pcm, voices, shout_renders = build_more(x, plan, player, read_pcm(crowd_file))
            write_pcm(more_file, pcm)
            more = [(o, measure(y, v["name"])) for (o, y), v in zip(voices, plan["crowd2"]["voices"])]
            shouts = [(o, measure_one(y, s["name"])) for (o, y), s in zip(shout_renders, plan["crowd2"].get("shouts", []))]
            print(f"crowd2: {more_file.name} {len(pcm) / SR:.2f}s (begins with {crowd_file.name}), sha256 {sha256(more_file)[:12]}")
            for voice, (o, words) in zip(plan["crowd2"]["voices"], more):
                describe(voice, o, words)
            for shout, (o, w) in zip(plan["crowd2"].get("shouts", []), shouts):
                print(f"  {shout['name']:<11} at {o:.3f}s | {w['stop'] - w['start']:.3f}s long, beat +{(w['beat'] - w['start']) * 1000:.0f} ms, {w['hz']:.0f} Hz")
            subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", f"{len(read_pcm(crowd_file)) / SR:.3f}",
                            "-i", str(more_file), "-lavfi",
                            "showspectrumpic=s=2400x520:mode=combined:color=intensity:scale=log:fscale=lin:stop=8000:legend=1",
                            str(REPORT / "crowd2_spectrum.png")], check=True)
            if plan["crowd2"].get("asset") and plan["crowd2"].get("sha256") != sha256(more_file):
                print("WARNING: crowd2 differs from the one uploaded: upload it again and record the new id")
        measured.update({"player": player, "crowd": crowd})
        if more is not None:
            measured.update({"crowd2": more, "shouts": shouts})
        measured_path.write_text(json.dumps(measured, indent=1), encoding="utf-8")
    else:
        # What the last build measured (nothing is rendered again, so the slices hold).
        player, crowd = measured["player"], [tuple(entry) for entry in measured["crowd"]]
        if "crowd2" in measured:
            more = [tuple(entry) for entry in measured["crowd2"]]
            shouts = [tuple(entry) for entry in measured["shouts"]]
        if plan["crowd"].get("asset") and not frozen:
            raise SystemExit("the crowd file differs from the one uploaded: upload it again and record the new id")
        if "crowd2" in plan and plan["crowd2"].get("asset"):
            if plan["crowd2"].get("sha256") != sha256(LOCAL / plan["crowd2"]["file"]):
                raise SystemExit("crowd2 differs from the one uploaded: upload it again and record the new id")
    write_module(plan, player, crowd, more, shouts)
    print(f"wrote {MODULE.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
