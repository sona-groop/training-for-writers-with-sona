#!/usr/bin/env python3
"""Records Charlotte and James saying the name of every key, for quick typing.

Makes sounds/keys_cristy/k97.wav and so on (97 is the code of the letter a):
24-bit, 48,000 Hz, stereo WAV. The voices are the Piper voices Kristin (public
domain) and Joe (CC0). Piper speaks at 22,050 Hz, so the recordings are
changed to 48,000 Hz here; that does not add detail.

Run it with Piper's own Python and libraries, plus sox on the PATH:
  make_key_sounds.py CRISTY_MODEL MARSHALL_MODEL SOUNDS_FOLDER
"""
import io
import os
import subprocess
import sys
import wave

import numpy as np

from piper import PiperVoice, SynthesisConfig

# A letter alone needs the exclamation point: Charlotte babbles for two seconds
# when she is asked to say "F." or "M.". A clear K at the start (as in comma)
# also needs LEAD. Listen to every recording after making them, or turn it into
# text with Whisper: play the clip three times in a row, with short pauses.
DIGITS = ("Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine")
LEAD = "Oh, "  # Charlotte says a clear K only after another word, so this is said first and cut off
MARKS = {" ": "Space.", ".": "Period.", ",": "Comma.", "?": "Question mark.", "!": "Exclamation point.",
         ";": "Semicolon.", ":": "Colon.", "'": "Apostrophe.", '"': "Quotation mark.", "-": "Hyphen.",
         "(": "Left parenthesis.", ")": "Right parenthesis.", "/": "Slash."}


def cut_lead(wav, least=68):
    """The sound without the word in LEAD, or None if there was no clear pause."""
    with wave.open(io.BytesIO(wav)) as r:
        rate, data = r.getframerate(), np.frombuffer(r.readframes(r.getnframes()), dtype=np.int16)
    step = rate // 100
    loud = np.array([np.abs(data[i:i + step].astype(int)).max() for i in range(0, len(data) - step, step)]) > 350
    start = int(np.argmax(loud))
    # The pause after the lead word: 50 milliseconds or more of quiet, soon after
    # the start, with enough sound after it for "capital" and a letter.
    end = len(loud) - int(np.argmax(loud[::-1]))
    at = next((i for i in range(start + 8, start + 45) if not loud[i:i + 5].any()), None)
    if at is None:
        return None
    while not loud[at]:
        at += 1
    if end - at < least:
        return None
    out = io.BytesIO()
    with wave.open(out, "wb") as w:
        w.setparams((1, 2, rate, 0, "NONE", ""))
        w.writeframes(data[max(0, (at - 3) * step):].tobytes())
    return out.getvalue()


def main():
    for who, model, length in (("cristy", sys.argv[1], 1.0), ("marshall", sys.argv[2], 1.3)):
        voice = PiperVoice.load(model)
        folder = os.path.join(sys.argv[3], "keys_" + who)
        os.makedirs(folder, exist_ok=True)
        names = dict(MARKS)
        if who == "cristy":
            names[","] = LEAD + "comma."
        for i in range(26):
            names[chr(97 + i)] = chr(65 + i) + "!"
            names[chr(65 + i)] = (LEAD + "capital " if who == "cristy" else "Capital ") + chr(65 + i) + "."
        for d in "0123456789":
            names[d] = DIGITS[int(d)] + "!"
        for c, text in names.items():
            # The voice is a little different each time, so try until the cut is clean.
            for turn in range(40):
                out = io.BytesIO()
                with wave.open(out, "wb") as w:
                    voice.synthesize_wav(text, w, syn_config=SynthesisConfig(length_scale=length if len(text) < 7 else 0.95, noise_scale=0.6, noise_w_scale=0.6))
                sound = cut_lead(out.getvalue(), 40 if "comma" in text else 68) if text.startswith(LEAD) else out.getvalue()
                if sound:
                    break
            else:
                raise SystemExit("no clean recording of " + text)
            path = os.path.join(folder, "k%d.wav" % ord(c))
            # Cut the quiet before and after, even out the loudness, and fade the ends.
            subprocess.run(["sox", "-t", "wav", "-", "-b", "24", "-r", "48000", "-c", "2", path, "silence", "1", "0.002", "0.05%",
                            "reverse", "silence", "1", "0.01", "0.25%" if who == "marshall" else "0.6%", "pad", "0.03", "reverse", "norm", "-3", "fade", "0.004"],
                           input=sound, check=True)
        print(who, len(names), "keys")


if __name__ == "__main__":
    main()
