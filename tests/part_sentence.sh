# Compound sentence lesson 1: every punctuation mark is explained aloud.
pick "Sentence lessons"; heard "6 kinds"; pick "Compound sentences, 0 of 150"; heard "Compound sentences\. A compound"; pick "Start with lesson 1"
heard "Lesson 1"; heard "joins two complete thoughts"; k Return
heard "Sentence 1. I ran, and she walked"; heard "has 2 punctuation marks" 12
heard "Number 1: a comma after the word ran and before the word and. It joins two complete thoughts" 15
k z   # a stray letter does not stop the voice, or lose the lines that wait
heard "Number 2: a period at the end, after the word walked. It ends the sentence" 15; shot sentence
k Return; heard "Now type it. I, with a capital letter"; sleep 0.3; type_it "I ran"; k x; heard "Type comma"; type_it ", "; heard "Charlotte: and$"; type_it "and she walked."
heard "Sentence 2. The sun set"
kill $REC 2>/dev/null; sleep 0.3; cp "$T/heard.wav" "$SHOTS/heard.wav"
