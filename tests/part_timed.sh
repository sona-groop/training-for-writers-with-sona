# Timing is off at first, and can be turned on. Skipped lines do not count as right. The grade is told.
P1=$D/learners/Tester/progress.txt
pick "Settings"; heard "Press Enter to change"; heard "Time my typing: off"; shot timed; k Return; heard "Time my typing: on"; sleep 0.3; k Escape
grep -q "set.timed=1" "$P1" || { echo "the choice was not saved"; fail=1; }
heard "Main menu"; pick "Spelling lessons"; heard "Welcome to the spelling"; k Return; heard "One thousand"; pick "Start with lesson 1"; heard "Lesson 1. Short A"; sleep 0.5; k Return
heard "Word 1\. cat"; sleep 0.2; type_it "c"; k x x x; sleep 0.8; type_it "at"
heard "Word 2\. hat"; sleep 0.2; type_it "h"; k F6; heard "Your typing time is .* a minute"; type_it "at"
for i in 3 4 5 6 7 8 9 10; do heard "Word $i\."; sleep 0.2; k Escape; heard "Paused"; pick "Skip this line"; done
heard "time for the quiz" 15; sed -n ${FROM}p "$SAID" > "$T/line"; cat "$T/line"
# 30 letters: 6 typed, one of them not right the first time.
grep -q "16 percent right. It took .* a minute. You skipped 8 lines" "$T/line" || { echo "the typing was not told right"; fail=1; }
k Return
for q in 1 2 3 4; do heard "Question $q of 5"; sleep 0.3; w=$(sed -n ${FROM}p "$SAID" | sed 's/.*Spell the word \([a-z]*\)\..*/\1/'); type_it "$w"; k Return; heard "Correct|right!|Yes!|Great|got it|Exactly|Wonderful"; k Return; done
heard "Question 5 of 5"; w=$(sed -n ${FROM}p "$SAID" | sed 's/.*Which one spells \([a-z]*\)?.*/\1/'); s=$(echo "$w" | tr a-z A-Z | sed 's/./&, /g; s/, $//'); pick "[0-9]\. $s\.$"
heard "You got 5 of 5 right. A perfect quiz! Your grade for this lesson is 58 percent\."; grep -q "grade.spelling.1=58" "$P1" || { echo "the grade was not saved"; fail=1; }
heard "What would you like"; pick "Go back"; heard "Spelling lessons\."; k Escape; heard "Main menu"; pick "My progress"; pick "Spelling lessons: 1 of 100 finished, course grade 58 percent"
