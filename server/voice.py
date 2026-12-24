# Listens to the microphone and turns speech into text on this computer. Nothing is sent anywhere and no sound is saved.
# X-ASR follows Chinese and English mixed in one sentence and is small and quick; "voice.py --setup" downloads it once, when the user turns voice on.
# Whisper gives a second opinion if it is on this computer with a graphics card for it, or listens alone where X-ASR is not.
# One JSON command per line in, one JSON answer per line out. The microphone is open only while a "listen" is running.
import json, os, queue, re, sys, threading, time

sys.stdout.reconfigure(encoding="utf-8")
RATE, BLOCK = 16000, 1600
# Text in the way people here speak: Chinese with English words in between, both written as they are said. The model follows its style and its words.
# With only Chinese words in it, English words were translated or misheard (73% of them right in our mixed test, 93% with this).
HINT = "把这个 clip 剪短两秒，然后 subtitle 放大一点。Background music 小声一点，加 transition 和 fade out，title 换成黄色，B-roll 不要，zoom in 那个 product，delete 掉，undo 刚刚那个，save 起来。字幕、标题、转场、音乐、滤镜、第一段、version、CapCut、Zako。"
SPOKEN = ("zh", "en", "ms")  # mixed freely; which one a sentence is mostly in is decided from the sound
MODEL = "sherpa-onnx-x-asr-480ms-streaming-zipformer-transducer-zh-en-punct-int8-2026-06-05"  # Apache-2.0
HOME = os.path.join(os.path.expanduser("~"), ".zako-capcut", "speech")
commands, cancelled, closing, finished, ending = queue.Queue(), set(), threading.Event(), 0, threading.Lock()
SIGN = sys.argv[1] if len(sys.argv) > 1 else ""
model = None


def answer(**k):
    sys.stdout.write(json.dumps(k, ensure_ascii=False) + "\n"); sys.stdout.flush()


def ready():
    return os.path.isfile(os.path.join(HOME, MODEL, "ready"))


def xasr():
    import sherpa_onnx
    f = lambda name: os.path.join(HOME, MODEL, name)
    return (sherpa_onnx.OnlineRecognizer.from_transducer(tokens=f("tokens.txt"), encoder=f("encoder.int8.onnx"), decoder=f("decoder.onnx"), joiner=f("joiner.int8.onnx"), num_threads=4 if (os.cpu_count() or 1) >= 8 else 2, decoding_method="modified_beam_search"), "X-ASR on cpu")


def load():
    """The recognisers to use: X-ASR if it is here, and Whisper next to it when that is here too and quick. Together they mishear less."""
    global model
    if model:
        return model
    found = []
    if not os.environ.get("CAPCUT_WHISPER") and ready():
        try:
            found.append(xasr())
        except Exception:
            pass  # a damaged download or a missing package: Whisper still works
    try:
        found.append(whisper(["large-v3-turbo"], ["cuda"]) if found else whisper(None))
    except Exception:
        if not found:
            raise
    model = found
    return model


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
    model = os.path.join(HOME, FILES[0][0])
    if os.path.isfile(model):
        import sherpa_onnx, numpy as np
        if vad is None:
            c = sherpa_onnx.VadModelConfig()
            c.silero_vad.model, c.silero_vad.threshold, c.silero_vad.min_speech_duration, c.silero_vad.min_silence_duration, c.sample_rate = model, 0.5, 0.2, 0.3, RATE
            vad = sherpa_onnx.VoiceActivityDetector(c, buffer_size_in_seconds=70)
        vad.reset()
        parts, step = [], 512
        for i in range(0, len(audio), step):
            vad.accept_waveform(np.pad(audio[i:i + step], (0, max(0, i + step - len(audio)))))
        vad.flush()
        while not vad.empty():
            parts.append({"start": vad.front.start, "end": min(len(audio), vad.front.start + len(vad.front.samples))}); vad.pop()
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


def record(id, limit, pause):
    """Waits for speech, then until the speaker has been quiet for `pause` seconds. None: nobody spoke. False: stopped. "silent": the microphone gave no sound at all."""
    import ctypes, numpy as np, sounddevice as sd
    # Claude and Codex can each run a server: only one may use the microphone at a time.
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
        blocks, got, told, peak = queue.Queue(), [], 0, 0.0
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
                        started = now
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


# What the model writes for noise or silence: it learned these from the ends of videos.
PHANTOM = re.compile(r"^(thank you( (so|very) much)?|thanks for watching|bye|you|谢谢(大家|观看|收看)*|感谢(大家|您|你)?(的)?(观看|收看)|请不吝点赞.*|字幕(by|志愿者|由.*(提供|制作)).*|.*amara\.org.*)$", re.I)


def doubtful(text, silence):
    """True if these are most likely not the user's words but the model's answer to noise."""
    plain = re.sub(r"[\s。，、,.!！?？]+", " ", text).strip()
    # It can also repeat the hint, whole or in part. One or two of its words are a normal short answer ("字幕"), a long row is not.
    # Only a long piece of it in the same order counts: the same words in another order are a request ("delete 掉 那个 product").
    hint = re.sub(r"[\s。，、,.!！?？]+", " ", HINT).strip().lower()
    return bool(PHANTOM.match(plain)) or (plain.lower() in hint and len(plain.split(" ")) > (4 if plain.lower() in hint.split("save 起来")[-1] else 8)) or silence > 0.6


def text_of(audio, language):
    import numpy as np
    loud = float(np.percentile(np.abs(audio), 99.5)) if len(audio) else 0
    if 0.002 < loud < 0.5:  # somebody speaking softly, or far away
        audio = np.clip(audio * min(0.5 / loud, 12), -1, 1).astype("float32")
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(2) as both:
        heard = list(both.map(lambda one: attempt(*one, audio, language), load()))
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
    if hasattr(m, "create_stream"):  # X-ASR
        import numpy as np
        stream = m.create_stream()
        stream.accept_waveform(RATE, audio); stream.accept_waveform(RATE, np.zeros(RATE, "float32")); stream.input_finished()  # a second of quiet, or the last word is lost
        while m.is_ready(stream):
            m.decode_stream(stream)
        text = re.sub(r"(?<=[\u3000-\u9fff\uff00-\uffef])\s+(?=[\u3000-\u9fff\uff00-\uffef])|(?<=[\u3000-\u303f\uff00-\uffef])\s+", "", m.get_result(stream).strip())
        text = "" if not re.search(r"\w", text) else text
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
        return {"model": " + ".join(n for _, n in load())}
    if c["do"] == "file":  # for the tests
        import wave, numpy as np
        with wave.open(c["path"]) as w:
            sound, rate = np.frombuffer(w.readframes(w.getnframes()), "int16").astype("float32") / 32768, w.getframerate()
        at = np.arange(int(len(sound) * RATE / rate)) * rate / RATE
        return text_of(np.interp(at, np.arange(len(sound)), sound).astype("float32"), c.get("language"))
    if c["do"] == "listen":
        load()
        audio = record(c.get("id"), c.get("limit", 30), c.get("pause", 1.6))
        if audio is None or audio is False or isinstance(audio, str):
            return {"text": "", "stopped": audio is False, "unclear": False, "silent": isinstance(audio, str)}
        answer(id=c.get("id"), state="thinking")
        return text_of(audio, c.get("language"))
    raise RuntimeError("Unknown command")


def read():
    # On Windows, a thread blocked in a pipe read also blocks the loading of libraries elsewhere. So look first, and read only what is there.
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


RELEASE = "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/"
FILES = (("silero_vad.onnx", "9e2449e1087496d8d4caba907f23e0bd3f78d91fa552479bb9c23ac09cbb1fd6"), (MODEL + ".tar.bz2", "fa5f63d618e5a01526e275a358bb7772e403f84808a4769fba52cffd8160bf74"))


def fetch(name, sha256, tell):
    """Downloads one file, going on where an earlier try stopped, and checks it."""
    import hashlib, urllib.request
    part = os.path.join(HOME, name + ".part")
    for attempt in range(6):
        have = os.path.getsize(part) if os.path.exists(part) else 0
        try:
            q = urllib.request.Request(RELEASE + name, headers={"Range": f"bytes={have}-"} if have else {})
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
    """Installs the packages and downloads the model. How far it is stands in setup.json."""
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
        if not ready():
            if shutil.disk_usage(HOME).free < 7e8:
                raise RuntimeError("Not enough free disk space: about 700 MB is needed while unpacking.")
            os.replace(fetch(*FILES[0], tell), os.path.join(HOME, FILES[0][0]))
            part = fetch(*FILES[1], tell)
            tell("unpacking")
            with tarfile.open(part, "r:bz2") as t:
                t.extractall(HOME, members=(m for m in t if "/test_wavs" not in m.name), **({"filter": "data"} if hasattr(tarfile, "data_filter") else {}))
            os.remove(part)
        import importlib
        importlib.invalidate_caches()
        xasr()  # it must really load before it is used
        open(os.path.join(HOME, MODEL, "ready"), "w").close()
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
