# The first keyboard lesson, with a mistake, its help keys, and the quiz.
k Return; heard "Lesson 1. Meet F and J"; sleep 0.5; k Return
heard "Line 1 of 8"; sleep 0.3; k space; heard "Key: F"
k g; heard "Key: F"; k F2; heard "Use your left first finger"; k F4; heard "not typed anything"
type_it "fff"; shot keyboard; n=1
for l in jjj fjfj jfjf ffjj "f j f j" "fj jf" "ff fj jj"; do n=$((n+1)); heard "Line $n\."; k Return; heard "Key:"; sleep 0.2; type_it "$l"; done
heard "97 percent right\."; k Return
for q in 1 2 3 4 5; do
  heard "Question $q of 5" || break; sleep 0.3
  line=$(sed -n ${FROM}p "$SAID")
  # The first question is a key to press: a slip of the finger gets a second try.
  [ $q = 1 ] && { k g; heard "Almost. That was G. Try once more"; sleep 0.2; }
  case "$line" in
    *"Press F"*) k f;; *"Press J"*) k j;;
    *"presses F"*) pick "left first";; *"presses J"*) pick "right first";;
  esac
  heard "Correct|right!|Yes!|Great|got it|Exactly|Wonderful"; k Return
done
heard "You got 5 of 5 right"; heard "What would you like to do next"
grep -q "quiz.keyboard.1=6" "$D"/learners/Tester/progress.txt || { echo "progress not saved"; fail=1; }
pick "Go on to lesson 2"; heard "Lesson 2"

# No single key name is much longer than the others: a voice that babbles would be (Charlotte's F was 2 seconds long).
python3 - "$HERE/sounds" <<'PY' || fail=1
import glob, sys, wave
bad = [f for f in glob.glob(sys.argv[1] + "/keys_*/k[0-9]*.wav") if wave.open(f).getnframes() > 48000 * 1.5]
print("too long, listen to:", bad) if bad else None
sys.exit(bool(bad))
PY
