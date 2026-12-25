# X-ASR follows Chinese and English mixed in one sentence and is small and quick; "voice.py --setup" downloads it once, when the user turns voice on.
# One JSON command per line in, one JSON answer per line out. The microphone is open only while a "listen" is running.
import json, os, queue, re, sys, threading, time

sys.stdout.reconfigure(encoding="utf-8")
RATE, BLOCK = 16000, 1600
HINT = "把这个 clip 剪短两秒，然后 subtitle 放大一点。Background music 小声一点，加 transition 和 fade out，title 换成黄色，B-roll 不要，zoom in 那个 product，delete 掉，undo 刚刚那个，save 起来。字幕、标题、转场、音乐、滤镜、第一段、version、CapCut、Zako。"
SPOKEN = ("zh", "en", "ms")  # mixed freely; which one a sentence is mostly in is decided from the sound
MODEL = "sherpa-onnx-x-asr-480ms-streaming-zipformer-transducer-zh-en-punct-int8-2026-06-05"  # Apache-2.0
HOME = os.path.join(os.path.expanduser("~"), ".zako-capcut", "speech")
RELEASE = "https://github.com/k2-fsa/sherpa-onnx/releases/download/"
PACKS = {
    "mix": (MODEL, "asr-models/", "fa5f63d618e5a01526e275a358bb7772e403f84808a4769fba52cffd8160bf74"),
    "en": ("sherpa-onnx-nemo-parakeet_tdt_ctc_110m-en-36000-int8", "asr-models/", "17f945007b52ccd8b7200ffc7c5652e9e8e961dfdf479cefcabd06cf5703630b"),
    "say": ("kokoro-multi-lang-v1_0", "tts-models/", "60703707bc05ccd48d60e1eb723f38b07d6e474795a0b6a588d7220400e0f7a4"),
}
VAD = ("silero_vad.onnx", "asr-models/", "9e2449e1087496d8d4caba907f23e0bd3f78d91fa552479bb9c23ac09cbb1fd6")
SPEAKERS = {"xiaoxiao": (47, 3), "xiaobei": (45, 2), "yunxi": (50, 16), "yunyang": (52, 11)}
commands, cancelled, closing, finished, ending = queue.Queue(), set(), threading.Event(), 0, threading.Lock()
SIGN = sys.argv[1] if len(sys.argv) > 1 else ""
models, talker, mouth = {}, None, threading.Lock()

def answer(**k):
    sys.stdout.write(json.dumps(k, ensure_ascii=False) + "\n"); sys.stdout.flush()

def ready(pack="mix"):
    return os.path.isfile(os.path.join(HOME, PACKS[pack][0], "ready"))

def threads():
    return 4 if (os.cpu_count() or 1) >= 8 else 2

def xasr():
    import sherpa_onnx
    f = lambda name: os.path.join(HOME, MODEL, name)
    return (sherpa_onnx.OnlineRecognizer.from_transducer(tokens=f("tokens.txt"), encoder=f("encoder.int8.onnx"), decoder=f("decoder.onnx"), joiner=f("joiner.int8.onnx"), num_threads=threads(), decoding_method="modified_beam_search"), "X-ASR on cpu")

def english():
    import sherpa_onnx
    d = os.path.join(HOME, PACKS["en"][0])
    return (sherpa_onnx.OfflineRecognizer.from_nemo_ctc(model=os.path.join(d, "model.int8.onnx"), tokens=os.path.join(d, "tokens.txt"), num_threads=threads()), "Parakeet on cpu")

def voices():
    import sherpa_onnx as s
    d = os.path.join(HOME, PACKS["say"][0]); f = lambda *n: os.path.join(d, *n)
    m = s.OfflineTtsModelConfig(num_threads=max(2, min(6, (os.cpu_count() or 4) // 2)), kokoro=s.OfflineTtsKokoroModelConfig(model=f("model.onnx"), voices=f("voices.bin"), tokens=f("tokens.txt"), data_dir=f("espeak-ng-data"), dict_dir=f("dict"), lexicon=f("lexicon-us-en.txt") + "," + f("lexicon-zh.txt")))
    return s.OfflineTts(s.OfflineTtsConfig(model=m, rule_fsts=",".join(f(n + "-zh.fst") for n in ("phone", "date", "number")), max_num_sentences=1))

def sentences(text):
    """Pieces to speak one after the other, so that the first is heard while the next is still being made."""
    return [p.strip() for p in re.split(r"(?<=[。！？!?；])|(?<=[.])\s+", text) if re.search(r"\w", p)]

def say(id, text, speaker, file=None, speed=1.08):
    """Speaks with a natural voice. Stops at once when the user closes the sign or the server takes it back. With file: into a sound file, for the tests."""
    global talker
    import numpy as np
    if talker is None:
        talker = voices()
    mixed, plain = SPEAKERS.get(speaker, SPEAKERS["xiaoxiao"])
    sid = mixed if re.search(r"[\u4e00-\u9fff]", text) else plain
    made, over = queue.Queue(), threading.Event()
    halt = lambda: over.is_set() or closing.is_set() or id in cancelled or (not file and os.path.exists(SIGN + ".stop"))

    def make():
        try:
            for part in sentences(re.sub(r"(?<=[A-Za-z])-(?=[A-Za-z])", " ", text)):
                if halt():
                    break
                with mouth:  # it can make only one thing at a time; a sentence that nobody wants any more may still be ending
                    a = talker.generate(part, sid=sid, speed=speed)
                made.put(np.concatenate([np.clip(np.array(a.samples, dtype="float32"), -1, 1), np.zeros(int(a.sample_rate * 0.12), "float32")]))
            made.put(None)
        except Exception as e:
            made.put(e)
    threading.Thread(target=make, daemon=True).start()
    whole, out = [], None
    try:
        while True:
            try:
                part = made.get(timeout=0.1)
            except queue.Empty:
                if halt():
                    return {"stopped": True}
                continue
            if isinstance(part, Exception):
                raise part
            if part is None:
                break
            if file:
                whole.append(part); continue
            if out is None:
                import sounddevice as sd
                out = sd.OutputStream(samplerate=talker.sample_rate, channels=1, dtype="float32"); out.start()
            for i in range(0, len(part), 2400):
                if halt():
                    out.abort(); return {"stopped": True}
                out.write(part[i:i + 2400].reshape(-1, 1))
        if out is not None:
            out.stop()  # waits until the last word is out
        if file:
            import wave
            with wave.open(file, "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(talker.sample_rate); w.writeframes((np.concatenate(whole) * 32767).astype("int16").tobytes())
        return {"said": True}
    finally:
        over.set()
        if out is not None:
            out.close()

def load(pack="mix"):
    """The recognisers to use: the one for the chosen language if it is here, and Whisper next to it when that is here too and quick. Together they mishear less."""
    if pack != "en" or not ready("en"):
        pack = "mix"
    if pack in models:
        return models[pack]
    found = []
    if not os.environ.get("CAPCUT_WHISPER") and ready(pack):
        try:
            found.append(english() if pack == "en" else xasr())
        except Exception:
            pass  # a damaged download or a missing package: Whisper still works
    try:
        found.append(whisper(["large-v3-turbo"], ["cuda"]) if found else whisper(None))
    except Exception:
        if not found:
            raise
    models[pack] = found
    return found

def whisper(names, devices=("cuda", "cpu")):
    # The graphics card's library often comes with PyTorch and is not found by itself.
    import importlib.util
    torch = importlib.util.find_spec("torch")
    lib = os.path.join(os.path.dirname(torch.origin), "lib") if torch and torch.origin else ""
    if os.path.isdir(lib):
        os.add_dll_directory(lib); os.environ["PATH"] = lib + os.pathsep + os.environ.get("PATH", "")
    from faster_whisper import WhisperModel
    problem = None
    for name in names or ([os.environ["CAPCUT_WHISPER"]] if os.environ.get("CAPCUT_WHISPER") else ["large-v3-turbo", "small", "medium"]):
        for device, kind in (("cuda", "int8_float16"), ("cpu", "int8")):
            if device not in devices:
                continue
            try:
                m = WhisperModel(name, device=device, compute_type=kind, local_files_only=True)
                list(m.transcribe(__import__("numpy").zeros(RATE, "float32"), language="en")[0])  # a missing graphics library only shows here
                return (m, f"{name} on {device}")
            except Exception as e:
                problem = e
    raise RuntimeError(f"No speech model found on this computer. Turning voice off and on again in capcut_settings downloads it ({str(problem)[:120]})")

vad = None

def speaking(audio):
    """Where in the sound somebody speaks: [{"start", "end"}] in samples."""
    global vad
    model = os.path.join(HOME, VAD[0])
    if os.path.isfile(model):
        import sherpa_onnx, numpy as np
        if vad is None:
            c = sherpa_onnx.VadModelConfig()
            c.silero_vad.model, c.silero_vad.threshold, c.silero_vad.min_speech_duration, c.silero_vad.min_silence_duration, c.sample_rate = model, 0.5, 0.2, 0.3, RATE
            vad = sherpa_onnx.VoiceActivityDetector(c, buffer_size_in_seconds=70)
        vad.reset()
        parts, step = [], 512

        def take():
            while not vad.empty():
                parts.append({"start": vad.front.start, "end": min(len(audio), vad.front.start + len(vad.front.samples))}); vad.pop()
        for i in range(0, len(audio), step):
            vad.accept_waveform(np.pad(audio[i:i + step], (0, max(0, i + step - len(audio))))); take()
        vad.flush(); take()
        return parts
    from faster_whisper.vad import VadOptions, get_speech_timestamps
    return get_speech_timestamps(audio, VadOptions(threshold=0.5, min_speech_duration_ms=200, min_silence_duration_ms=300, speech_pad_ms=100))

def allowed(id):
    """The microphone may be open only while the sign is on screen, nobody clicked it, and the request still stands."""
    try:
        shown = time.time() - os.path.getmtime(SIGN + ".on") < 3
    except OSError:
        shown = False
    return shown and not os.path.exists(SIGN + ".stop") and id not in cancelled and not closing.is_set()

def tidy(text):
    """X-ASR puts blanks between Chinese characters."""
    text = re.sub(r"(?<=[\u3000-\u9fff\uff00-\uffef])\s+(?=[\u3000-\u9fff\uff00-\uffef])|(?<=[\u3000-\u303f\uff00-\uffef])\s+", "", text.strip())
    return text if re.search(r"\w", text) else ""

class Live:
    """The words so far, while somebody is still speaking. Only to look at: what counts is recognised once more from the whole sentence."""
    def __init__(self, pack, show):
        self.show, self.text, self.peak, self.got, self.stream = show, "", 0.0, [], None
        self.model = next((m for m, _ in load(pack) if hasattr(m, "create_stream")), None)  # Whisper is too slow for this
        if self.model is not None and hasattr(self.model, "is_ready"):
            self.stream = self.model.create_stream()

    def add(self, block):
        import numpy as np
        if self.model is None:
            return
        self.peak = max(self.peak, float(np.abs(block).max()))
        if 0.002 < self.peak < 0.5:  # speaking softly
            block = block * min(0.5 / self.peak, 12)
        try:
            if self.stream is not None:
                self.stream.accept_waveform(RATE, block)
                if not self.model.is_ready(self.stream):
                    return
                while self.model.is_ready(self.stream):
                    self.model.decode_stream(self.stream)
                text = tidy(self.model.get_result(self.stream))
            else:  # this one only takes whole pieces: everything so far, less often the longer it gets
                self.got.append(block)
                if len(self.got) % (6 if len(self.got) < 100 else 20):
                    return
                s = self.model.create_stream(); s.accept_waveform(RATE, np.concatenate(self.got)); self.model.decode_stream(s); text = tidy(s.result.text)
        except Exception:
            self.model = None; return  # listening goes on without it
        if text and text != self.text:
            self.text = text; self.show(text)

def record(id, limit, pause, pack="mix"):
    """Waits for speech, then until the speaker has been quiet for `pause` seconds. None: nobody spoke. False: stopped. "silent": the microphone gave no sound at all."""
    import ctypes, numpy as np, sounddevice as sd
    k = ctypes.windll.kernel32
    k.CreateMutexW.restype, k.CreateMutexW.argtypes = ctypes.c_void_p, [ctypes.c_void_p, ctypes.c_int, ctypes.c_wchar_p]
    for f in (k.WaitForSingleObject, k.ReleaseMutex, k.CloseHandle):
        f.argtypes = [ctypes.c_void_p] + ([ctypes.c_ulong] if f is k.WaitForSingleObject else [])
    turn = k.CreateMutexW(None, False, "Local\\ZakoCapcutMicrophone")
    if k.WaitForSingleObject(turn, 0) not in (0, 0x80):
        k.CloseHandle(turn)
        raise RuntimeError("Another agent is already listening. Let it finish first.")
    try:
        if not allowed(id):
            return False
        blocks, got, told, peak, live = queue.Queue(), [], 0, 0.0, None
        with sd.InputStream(samplerate=RATE, channels=1, dtype="float32", blocksize=BLOCK, callback=lambda d, n, t, s: blocks.put(d[:, 0].copy())):
            answer(id=id, state="listening")
            began, started = time.time(), None
            while True:
                if not allowed(id):
                    return False
                if time.time() - told > 1:
                    told = time.time()
                    try:
                        os.utime(SIGN)  # keeps the sign alive while the server is busy
                    except OSError:
                        return False
                try:
                    got.append(blocks.get(timeout=3))
                except queue.Empty:
                    raise RuntimeError("The microphone gives no sound. Check it, and Windows Settings > Privacy > Microphone.")
                peak = max(peak, float(np.abs(got[-1]).max()))
                if live:
                    live.add(got[-1])
                try:  # how loud it is, so that the sign moves with the voice
                    with open(SIGN + ".lvl", "w") as f:
                        f.write(f"{min(1, float(np.sqrt(np.mean(got[-1] ** 2))) * 12):.2f}")
                except OSError:
                    pass
                if len(got) % 3:
                    continue
                tail = np.concatenate(got[-int((pause + 1) * RATE / BLOCK):])
                heard = speaking(tail)
                now = time.time() - began
                if started is None:
                    if heard:
                        started, live = now, Live(pack, lambda t: answer(id=id, state="partial", text=t))
                        for b in got:
                            live.add(b)
                    elif now > limit:
                        return "silent" if peak < 0.0005 else None
                    else:
                        got = got[-12:]  # keep the last second or so, so the first word is whole
                elif not heard or len(tail) / RATE - heard[-1]["end"] / RATE > pause or now - started > 60:
                    return np.concatenate(got)
    finally:
        k.ReleaseMutex(turn); k.CloseHandle(turn)
        try:
            os.remove(SIGN + ".lvl")
        except OSError:
            pass

PHANTOM = re.compile(r"^(thank you( (so|very) much)?|thanks for watching|bye|you|谢谢(大家|观看|收看)*|感谢(大家|您|你)?(的)?(观看|收看)|请不吝点赞.*|字幕(by|志愿者|由.*(提供|制作)).*|.*amara\.org.*)$", re.I)

def doubtful(text, silence):
    """True if these are most likely not the user's words but the model's answer to noise."""
    plain = re.sub(r"[\s。，、,.!！?？]+", " ", text).strip()
    # It can also repeat the hint, whole or in part. One or two of its words are a normal short answer ("字幕"), a long row is not.
    # Only a long piece of it in the same order counts: the same words in another order are a request ("delete 掉 那个 product").
    hint = re.sub(r"[\s。，、,.!！?？]+", " ", HINT).strip().lower()
    return bool(PHANTOM.match(plain)) or (plain.lower() in hint and len(plain.split(" ")) > (4 if plain.lower() in hint.split("save 起来")[-1] else 8)) or silence > 0.6

def text_of(audio, language, pack="mix"):
    import numpy as np
    loud = float(np.percentile(np.abs(audio), 99.5)) if len(audio) else 0
    if 0.002 < loud < 0.5:  # somebody speaking softly, or far away
        audio = np.clip(audio * min(0.5 / loud, 12), -1, 1).astype("float32")
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(2) as both:
        heard = list(both.map(lambda one: attempt(*one, audio, language), load(pack)))
    failed = [h for h in heard if isinstance(h, Exception)]
    heard = [h for h in heard if not isinstance(h, Exception)]
    if not heard:
        raise failed[0]
    clear = [h for h in heard if h["text"]] or heard
    same = lambda t: re.sub(r"[\W_]+", "", t).lower()
    other = clear[1]["text"] if len(clear) > 1 and same(clear[1]["text"]) != same(clear[0]["text"]) else ""
    return {**clear[0], "model": " + ".join(h["model"] for h in heard), **({"other": other} if other else {})}

def attempt(*a):
    try:
        return recognise(*a)
    except Exception as e:  # the other one may still have understood it
        return e

def recognise(m, name, audio, language):
    if hasattr(m, "decode_streams") and not hasattr(m, "is_ready"):  # English only
        stream = m.create_stream(); stream.accept_waveform(RATE, audio); m.decode_stream(stream)
        text = stream.result.text.strip()
        text = "" if not re.search(r"\w", text) else text
        return {"text": text, "unclear": not text, "language": "en", "model": name}
    if hasattr(m, "create_stream"):  # X-ASR
        import numpy as np
        stream = m.create_stream()
        stream.accept_waveform(RATE, audio); stream.accept_waveform(RATE, np.zeros(RATE, "float32")); stream.input_finished()  # a second of quiet, or the last word is lost
        while m.is_ready(stream):
            m.decode_stream(stream)
        text = tidy(m.get_result(stream))
        return {"text": text, "unclear": not text, "language": "zh" if re.search(r"[\u4e00-\u9fff]", text) else "en", "model": name}
    if language in (None, *SPOKEN):
        chances = dict(m.detect_language(audio, vad_filter=True)[2])
        language = max(SPOKEN, key=lambda k: chances.get(k, 0) * (0.5 if k == "ms" else 1))
    parts, info = m.transcribe(audio, language=language, beam_size=5, vad_filter=True, initial_prompt=HINT, condition_on_previous_text=False)
    parts = list(parts)
    text = "".join(p.text for p in parts).strip()
    unclear = bool(text) and doubtful(text, min(p.no_speech_prob for p in parts))
    return {"text": "" if unclear else text, "unclear": unclear or not text, "language": info.language, "model": name}

def run(c):
    if c["do"] == "warm":
        global talker
        name = " + ".join(n for _, n in load(c.get("pack", "mix")))
        if c.get("speaker") and ready("say") and talker is None:
            talker = voices()
        return {"model": name}
    if c["do"] == "say":
        return say(c.get("id"), c["text"], c.get("speaker"), c.get("file"), c.get("speed") or 1.08)
    if c["do"] == "file":  # for the tests
        import wave, numpy as np
        with wave.open(c["path"]) as w:
            sound, rate = np.frombuffer(w.readframes(w.getnframes()), "int16").astype("float32") / 32768, w.getframerate()
        at = np.arange(int(len(sound) * RATE / rate)) * rate / RATE
        sound = np.interp(at, np.arange(len(sound)), sound).astype("float32")
        if c.get("live"):  # as if it were being said now
            live = Live(c.get("pack", "mix"), lambda t: answer(id=c.get("id"), state="partial", text=t))
            for i in range(0, len(sound), BLOCK):
                live.add(sound[i:i + BLOCK])
        return text_of(sound, c.get("language"), c.get("pack", "mix"))
    if c["do"] == "transcribe":  # what is said in a clip, sentence by sentence
        import wave, numpy as np
        with wave.open(c["path"]) as w:
            sound = np.frombuffer(w.readframes(w.getnframes()), "int16").astype("float32") / 32768
        lines = []
        for p in speaking(sound):
            if closing.is_set() or c.get("id") in cancelled:
                return {"stopped": True}
            a, z = max(0, p["start"] - RATE // 10), min(len(sound), p["end"] + RATE // 10)
            text = text_of(sound[a:z], c.get("language"), c.get("pack", "mix"))["text"]
            if text:
                lines.append({"start": round(p["start"] / RATE, 2), "end": round(p["end"] / RATE, 2), "text": text})
        return {"lines": lines}
    if c["do"] == "listen":
        load(c.get("pack", "mix"))
        audio = record(c.get("id"), c.get("limit", 30), c.get("pause", 1.6), c.get("pack", "mix"))
        if audio is None or audio is False or isinstance(audio, str):
            return {"text": "", "stopped": audio is False, "unclear": False, "silent": isinstance(audio, str)}
        answer(id=c.get("id"), state="thinking")
        return text_of(audio, c.get("language"), c.get("pack", "mix"))
    raise RuntimeError("Unknown command")

def read():
    import ctypes, msvcrt
    pipe, ready, rest = msvcrt.get_osfhandle(0), ctypes.c_ulong(), b""
    peek = ctypes.windll.kernel32.PeekNamedPipe
    while peek(ctypes.c_void_p(pipe), None, 0, None, ctypes.byref(ready), None):
        if not ready.value:
            time.sleep(0.03); continue
        *lines, rest = (rest + os.read(0, ready.value)).split(b"\n")
        for line in lines:
            if line.strip():
                c = json.loads(line)
                if c["do"] != "stop":
                    commands.put(c)
                else:
                    with ending:
                        if c["id"] > finished:  # too late otherwise: that one has ended
                            cancelled.add(c["id"])
    closing.set(); commands.put(None)
    time.sleep(5); os._exit(0)  # the server is gone: end even if something hangs

def fetch(name, place, sha256, tell):
    """Downloads one file, going on where an earlier try stopped, and checks it."""
    import hashlib, urllib.request
    part = os.path.join(HOME, name + ".part")
    for attempt in range(6):
        have = os.path.getsize(part) if os.path.exists(part) else 0
        try:
            q = urllib.request.Request(RELEASE + place + name, headers={"Range": f"bytes={have}-"} if have else {})
            with urllib.request.urlopen(q, timeout=60) as r, open(part, "ab" if r.status == 206 else "wb") as f:
                have = have if r.status == 206 else 0
                whole, last = have + int(r.headers.get("Content-Length") or 0), 0
                while block := r.read(1 << 18):
                    f.write(block); have += len(block)
                    if time.time() - last > 0.5 and whole > 5e6:
                        last = time.time(); tell("downloading", percent=round(100 * have / whole))
            if have >= whole:
                break
        except OSError as e:
            if getattr(e, "code", 0) == 416:  # it was already complete
                break
            if attempt == 5:
                raise
            time.sleep(3 * (attempt + 1))
    h = hashlib.sha256()
    with open(part, "rb") as f:
        while block := f.read(1 << 20):
            h.update(block)
    if h.hexdigest() != sha256:
        os.remove(part)
        raise RuntimeError("The downloaded speech model was damaged. Start again.")
    return part

def setup():
    """Installs the packages and downloads what want.json names, one after the other; listening comes first. How far it is stands in setup.json."""
    import shutil, subprocess, tarfile
    os.makedirs(HOME, exist_ok=True)
    note = os.path.join(HOME, "setup.json")

    def tell(state, **k):
        with open(note + ".new", "w", encoding="utf-8") as f:
            json.dump({"state": state, "pid": os.getpid(), **k}, f)
        try:
            os.replace(note + ".new", note)
        except OSError:
            pass  # being read just now: the next one gets through
    try:
        tell("installing the speech packages")
        p = subprocess.run([sys.executable, "-m", "pip", "install", "--disable-pip-version-check", "-q", "sherpa-onnx", "sounddevice", "numpy"], capture_output=True, text=True, errors="replace",
                           stdin=subprocess.DEVNULL, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        if p.returncode:
            raise RuntimeError("Python could not install the speech packages: " + p.stderr.strip()[-300:])
        import importlib
        importlib.invalidate_caches()
        if not os.path.isfile(os.path.join(HOME, VAD[0])):
            os.replace(fetch(*VAD, tell), os.path.join(HOME, VAD[0]))
        while True:
            try:
                with open(os.path.join(HOME, "want.json"), encoding="utf-8") as f:
                    want = [p for p in json.load(f) if p in PACKS]
            except (OSError, ValueError):
                want = ["mix"]
            pack = next((p for p in want if not ready(p)), None)  # looked up again each time: the user may have chosen something else meanwhile
            if pack is None:
                break
            name, place, sha256 = PACKS[pack]
            if shutil.disk_usage(HOME).free < 1.2e9:
                raise RuntimeError("Not enough free disk space: about 1.2 GB is needed while unpacking.")
            part = fetch(name + ".tar.bz2", place, sha256, lambda state, **k: tell(state, what=pack, **k))
            tell("unpacking", what=pack)
            with tarfile.open(part, "r:bz2") as t:
                t.extractall(HOME, members=(m for m in t if "/test_wavs" not in m.name), **({"filter": "data"} if hasattr(tarfile, "data_filter") else {}))
            {"mix": xasr, "en": english, "say": voices}[pack]()  # it must really load before it is used
            open(os.path.join(HOME, name, "ready"), "w").close()
            os.remove(part)
        tell("ready")
    except Exception as e:
        tell("failed", error=str(e)[:400])
        sys.exit(1)

if __name__ == "__main__" and "--setup" in sys.argv:
    setup()
elif __name__ == "__main__":
    threading.Thread(target=read, daemon=True).start()
    while (c := commands.get()) is not None:
        if closing.is_set():
            break
        try:
            result = {"text": "", "stopped": True} if c.get("id") in cancelled else run(c)
            answer(id=c.get("id"), **({"text": "", "stopped": True} if c.get("id") in cancelled else result))
        except ImportError as e:
            answer(id=c.get("id"), error=f"Voice needs Python packages that are missing ({e.name}). Turning voice off and on again in capcut_settings installs them.")
        except Exception as e:
            answer(id=c.get("id"), error=str(e)[:400])
        finally:
            with ending:
                finished = c.get("id") or finished; cancelled.discard(c.get("id"))
