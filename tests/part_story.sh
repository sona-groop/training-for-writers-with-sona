# Story 1: pause, go back, skip ahead, then the questions.
pick "Story Time"; heard "Story Time. 100 little"; heard "Charlotte: Very easy, tiny" 15; pick "Easy, short stories. 0 of 20"
heard "Easy stories. The questions are easy too"; heard "Charlotte: 1\. The Red Mitten" 15; k Return
heard "Easy story 1. The Red Mitten"; heard "Space pauses"; k Return
heard "Nora had two red mittens"; heard "One cold day, she lost"; sleep 0.3
k space; heard "Paused"; n=$(wc -l < "$SAID"); sleep 2; [ "$(wc -l < "$SAID")" = "$n" ] || { echo "it did not pause"; fail=1; }
k space; heard "One cold day, she lost"; k Left; heard "Nora had two"; k Right; heard "One cold day"; shot story
n=$(wc -l < "$SAID"); k x; heard "She looked by the gate"   # a stray key does not start the sentence over
[ "$(wc -l < "$SAID")" = $((n + 1)) ] || { echo "a stray key broke up the reading"; fail=1; }
k Return; pick "Answer the questions"
for a in "A red mitten" "Cold and snowy" "By the gate" "Her dog"; do heard "Question [1-4] of 5"; pick "[0-9]\. $a"; heard "Correct|right!|Yes!|Great|got it|Exactly|Wonderful"; k Return; done
heard "Question 5 of 5. What was the dog's name"; sleep 0.3; type_it "rex"; k Return; heard "Not quite. Try once more"; sleep 0.2; type_it "pepper"; k Return; heard "Correct|right!|Yes!|Great|got it|Exactly|Wonderful"; k Return
heard "You got 5 of 5 right"
grep -q "^story.21=6" "$D"/learners/Tester/progress.txt || { echo "progress not saved"; fail=1; }
# The story is read to its end by itself.
pick "Go on to the next one"; heard "Easy story 2. The Hungry Duck"; heard "James: A little duck" 15; for i in 1 2 3 4 5 6 7 8; do k Right; done; heard "Come in for breakfast"; heard "What would you like to do" 15
