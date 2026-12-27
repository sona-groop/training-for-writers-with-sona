# The same lesson with the explanations turned off in Settings: F3, and the quiz.
pick "Settings"; heard "Press Enter to change"; pick "Explain the punctuation before I type: on"; heard "type: off"; k Escape
heard "Main menu"; pick "Sentence lessons"; heard "6 kinds"; pick "Compound sentences, 0 of 150"; heard "Compound sentences\. A compound"; pick "Start with lesson 1"
heard "Lesson 1"; heard "joins two complete thoughts"; k Return
heard "Sentence 1. I ran"; sleep 0.2; type_it "I ran, and she walked."
heard "Sentence 2. The sun set"; sleep 0.2; k F3; heard "Number 1: a comma" 15; type_it "The sun set, and the moon rose."
heard "time for the quiz" 25; sed -n ${FROM}p "$SAID" | grep -q "a minute" && { echo "timed without asking"; fail=1; }; k Return
answer() { # the right choice for a question
  case "$1" in
    *"What kind"*"and she walked"*) echo "compound sentence";;
    *"What kind"*) t=$(echo "$1" | sed 's/.*sentence is this? //'); for f in 1simple:"simple sentence" 2compound:"A compound sentence" 3complex:"A complex sentence" 4compcomplex:"compound-complex"; do grep -qxF "$t" "$HERE/lessons/${f%%:*}.txt" && echo "${f#*:}"; done;;
    *"How many commas"*) echo "\. 1$";;
    *"Which mark"*) echo "a comma";;
    *"Why is there"*) echo "joins two complete";;
  esac; }
for q in 1 2 3 4; do heard "Question $q of 5" || break; line=$(sed -n ${FROM}p "$SAID"); sleep 0.3; [ $q = 4 ] && shot why; pick "$(answer "$line")"; heard "Correct|right!|Yes!|Great|got it|Exactly|Wonderful"; k Return; done
heard "Question 5 of 5"; sleep 0.3; type_it "i ran and she walked"; k Return; heard "letters are right, but check"; sleep 0.3; type_it "I ran, and she walked."; k Return
heard "You got 5 of 5 right.*Your grade for this lesson is 100 percent, an A"
grep -q "quiz.compound.1=6" "$D"/learners/Tester/progress.txt || { echo "progress not saved"; fail=1; }
