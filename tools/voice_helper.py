# Training For Writers: the natural voices of Charlotte and James on Linux.
# Copyright (C) 2026 Carol and Josh (jhdrummer3). AGPL-3.0 or later.
#
# From Words with Cristy & Marshall. The program starts this helper once. It
# loads two Piper voices (they run on this computer, no internet) and answers
# over a local web address that only this computer can reach:
#   POST /say/cristy/100       (the text) -> a WAV file; 100 is the speed in percent
#   POST /prepare/marshall/100 (the text) -> "ok" at once; the WAV is made in
#                              the background, so a later /say is quick
# It writes its port to the file named on the command line, and stops by
# itself when the program stops.
#
# Usage: training-for-writers-with-sona-voices PORT_FILE CRISTY_MODEL MARSHALL_MODEL
#        training-for-writers-with-sona-voices --check CRISTY_MODEL MARSHALL_MODEL
import collections
import io
import os
import re
import sys
import threading
import time
import wave
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import onnxruntime
from piper import PiperVoice, SynthesisConfig

# Two quiet threads are quick enough, and leave the rest of the computer to the
# screen reader and other programs. (Piper would use every processor.)
_options = onnxruntime.SessionOptions


def gentle_options():
    o = _options()
    o.intra_op_num_threads = 2
    o.inter_op_num_threads = 1
    o.add_session_config_entry("session.intra_op.allow_spinning", "0")
    return o


onnxruntime.SessionOptions = gentle_options

# Charlotte speaks a little quicker and brighter, James a little slower.
LENGTH = {"cristy": 0.95, "marshall": 1.02}
LOCK = threading.Lock()     # one line is made at a time
COUNT = threading.Lock()    # for the short lists below
KEEP = 60           # finished lines kept in memory
ready = collections.OrderedDict()
todo = collections.deque(maxlen=30)
wake = threading.Event()
waiting = [0]       # lines the learner waits for now; they go before lines made ahead


# Charlotte babbles, sometimes for seconds, when a letter or a word stands alone:
# "F.", "privilege", or the first piece of "F. It is on the home row." Tested on
# 86 words: 38 went wrong with nothing at the end, 5 with a period, and none with
# an exclamation point, which sounds just as calm. So short pieces get that.
NOT_AN_END = {"mr.", "mrs.", "ms.", "dr.", "st.", "a.m.", "p.m.", "u.s.", "no."}
AFTER_A_KEY = ("It ", "Hold ", "Press ", "Use ")


def tidy(text):
    pieces = re.split(r"(?<=[.!?])\s+", text.strip())
    for i, p in enumerate(pieces):
        last = i == len(pieces) - 1
        if last and p[-1:].isalnum():
            p += "."
        if p.endswith(".") and not p.endswith("..") and len(p.split()) <= 3 and p.split()[-1].lower() not in NOT_AN_END:
            # "W. B. Yeats" is a name; "W. It is on the top row" is a key.
            initial = len(p.split()[-1]) == 2 and p[-2].isupper() and not last and not pieces[i + 1].startswith(AFTER_A_KEY)
            if not initial:
                p = p[:-1] + "!"
        pieces[i] = p
    return " ".join(pieces)


def make(voice, length, text):
    """A new recording. Short lines that come out much too long are made again."""
    text = tidy(text)
    best = None
    for _ in range(4):
        out = io.BytesIO()
        with wave.open(out, "wb") as w:
            voice.synthesize_wav(text, w, syn_config=SynthesisConfig(
                length_scale=length, noise_scale=0.6, noise_w_scale=0.8))
        wav = out.getvalue()
        if best is None or len(wav) < len(best):
            best = wav
        seconds = len(best) / 44100 / length
        if len(text) > 25 or seconds < 0.75 + 0.085 * len(text):
            break
    return best


def speak(voices, who, speed, text):
    """The line as a WAV file, from memory if it was made before."""
    key = (who, speed, text)
    wav = made(key)       # a finished line never waits for one that is being made
    if wav:
        return wav
    with LOCK:
        wav = made(key)
        if wav:
            return wav
        wav = make(voices[who], LENGTH[who] * 100.0 / speed, text)
        with COUNT:
            ready[key] = wav
            while len(ready) > KEEP:
                ready.popitem(last=False)
            return ready[key]


def made(key):
    with COUNT:
        if key in ready:
            ready.move_to_end(key)
        return ready.get(key)


def main():
    if len(sys.argv) != 4:
        sys.exit("usage: training-for-writers-with-sona-voices PORT_FILE|--check CRISTY_MODEL MARSHALL_MODEL")
    # Making voices must never take time from playing them, or from the screen reader.
    os.nice(5)
    voices = {"cristy": PiperVoice.load(sys.argv[2]), "marshall": PiperVoice.load(sys.argv[3])}
    if sys.argv[1] == "--check":
        for who in voices:
            wav = speak(voices, who, 100, "Hello! I am ready.")
            assert wav[:4] == b"RIFF" and len(wav) > 10000, who
        print("voices ok")
        return
    # Say something once, so the first real line is quick.
    for who in voices:
        speak(voices, who, 100, "Ready.")

    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def reply(self, code, body, kind="text/plain"):
            self.send_response(code)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_POST(self):
            size = int(self.headers.get("Content-Length") or 0)
            part = self.path.strip("/").split("/")
            if len(part) != 3 or part[1] not in voices or not part[2].isdigit() or not 0 < size <= 20000:
                self.reply(400, b"")
                return
            what, who, speed = part[0], part[1], min(200, max(50, int(part[2])))
            text = self.rfile.read(size).decode("utf-8", "replace").strip()
            if what == "prepare":
                todo.append((who, speed, text))
                wake.set()
                self.reply(200, b"ok")
                return
            with COUNT:
                waiting[0] += 1
            try:
                wav = speak(voices, who, speed, text)
            except Exception:  # noqa: BLE001 - the program falls back to eSpeak
                self.reply(500, b"")
                return
            finally:
                with COUNT:
                    waiting[0] -= 1
            self.reply(200, wav, "audio/wav")

    def worker():
        while True:
            wake.wait()
            wake.clear()
            while todo:
                while waiting[0]:
                    time.sleep(0.005)
                try:
                    speak(voices, *todo.popleft())
                except Exception:  # noqa: BLE001 - it is made again when it is needed
                    pass

    threading.Thread(target=worker, daemon=True).start()
    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    tmp = sys.argv[1] + ".tmp"
    with open(tmp, "w") as f:
        f.write(str(server.server_address[1]))
    os.replace(tmp, sys.argv[1])

    parent = os.getppid()

    def watch():
        while os.getppid() == parent:
            time.sleep(1)
        server.shutdown()

    threading.Thread(target=watch, daemon=True).start()
    server.serve_forever()
    try:
        os.unlink(sys.argv[1])
    except OSError:
        pass


if __name__ == "__main__":
    main()
