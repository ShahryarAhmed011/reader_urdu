"""Writes design/content/voice_files.csv: every recording the app can use, with
the file name it must have and what to say. Run after changing the catalog:

    python3 tool/voice_list.py

Words, sentences, numbers and instructions go in assets/voice/ as
<file>.mp3. Letter sounds go in assets/phonemes/ as <key>.wav (or .mp3).
"""
import csv, json, os, re

def voice_key(text):
    text = re.sub(r"[^a-z0-9\s]", "", text.lower()).strip()
    return "_".join(text.split())

catalog = json.load(open("assets/content/catalog.json"))
rows = []
seen = set()

def add(folder, text, note):
    name = voice_key(text)
    if (folder, name) in seen:
        return
    seen.add((folder, name))
    rows.append((folder, name + ".mp3", text, note))

for w in catalog["words"]:
    add("assets/voice", w["text"], "word")
SIZES = [("sentence", "sentence"), ("sentenceShort", "short sentence (age 4)"),
         ("sentenceLong", "long sentence (age 6)")]
for key, _ in SIZES:
    for w in catalog["words"]:
        for b in w.get(key, {}).get("blanks", []):
            add("assets/voice", b.lower(), "word used in a sentence")
for key, note in SIZES:
    for w in catalog["words"]:
        if key in w:
            add("assets/voice", w[key]["text"], note + ", read slowly and clearly")
TO_NINETEEN = ["one", "two", "three", "four", "five", "six", "seven", "eight",
               "nine", "ten", "eleven", "twelve", "thirteen", "fourteen",
               "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
TENS = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty",
        "ninety"]


def number_name(n):
    """As numberName in lib/core/assets.dart."""
    if n < 20:
        return TO_NINETEEN[n - 1]
    if n == 100:
        return "one hundred"
    tens = TENS[n // 10 - 2]
    return tens if n % 10 == 0 else tens + "-" + TO_NINETEEN[n % 10 - 1]


for n in range(1, 101):
    add("assets/voice", number_name(n), "number")
# A digit of a longer number says its own name: the 0 of 10 is "zero".
add("assets/voice", "zero", "number")

# Counting the things in a number round: "one banana", "two bananas", ...
# Must match countedThings in lib/core/assets.dart (what each
# assets/numbers/<n>/item.svg shows).
COUNTED = [("apple", "apples"), ("shoe", "shoes"), ("banana", "bananas"),
           ("car", "cars"), ("cup", "cups"), ("balloon", "balloons"),
           ("leaf", "leaves"), ("cookie", "cookies"), ("orange", "oranges"),
           ("star", "stars")]
for n, (one, many) in enumerate(COUNTED, start=1):
    for k in range(1, n + 1):
        add("assets/voice", f"{number_name(k)} {one if k == 1 else many}",
            "counting, clear and cheerful")

# Said by Pip on the home screen when a level is picked.
for p in ["Words", "More words", "Letters", "Numbers", "Sentences"]:
    add("assets/voice", p, "level name")

# Pip's question on the category screen (lib/features/categories).
add("assets/voice", "What do you want to learn?", "question, warm and inviting")

# The letters level. Each letter's name has its own file (letter_b), so it is
# never confused with a word such as "a". Then "B is for ball", with the word
# lib/core/letters.dart picks: a picture word for the youngest, otherwise any
# word that can be pictured.
for letter in "abcdefghijklmnopqrstuvwxyz":
    seen.add(("assets/voice", "letter_" + letter))
    rows.append(("assets/voice", "letter_" + letter + ".mp3", letter.upper(),
                 "letter name"))


def first_sound(word):
    return (word.get("sounds") or list(word["text"]))[0]

for letter in "abcdefghijklmnopqrstuvwxyz":
    # A word that starts with the sound the letter makes (c and k alike).
    starting = [w for w in catalog["words"] if w["text"].startswith(letter)
                and (first_sound(w) == letter
                     or {first_sound(w), letter} == {"c", "k"})]
    # The app leaves out words whose art has not arrived, so the word it
    # picks can change when art is added: record the line for both picks.
    def drawn(w):
        return all(os.path.exists(f"assets/words/{w['id']}/{f}.svg")
                   for f in ("card", "picture", "scene"))
    for pool in (starting, [w for w in starting if drawn(w)]):
        picks = ([w for w in pool if w["id"] in catalog.get("young", [])]
                 or [w for w in pool if not w.get("abstract")])
        if picks:
            add("assets/voice", f"{letter.upper()} is for {picks[0]['text']}.",
                "letter and its word")

# Must match lib/features/play/guidance.dart.
for p in ["Put the letters back!", "Put the letter back!",
          "Put the words in the sentence!", "Put the number back!",
          "Put them all in the shapes!"]:
    add("assets/voice", p, "instruction, warm and encouraging")

# Praise after every word and sentence, by age and for every age. Must
# match praiseByAge and praiseForAll in lib/features/play/guidance.dart.
for p in [
        "Good job!",
        "Well done!",
        "Yay!",
        "Amazing!",
        "Lovely!",
        "Clever!",
        "You did it!",
        "Super!",
        "Beautiful!",
        "I love it!",
        "You are special!",
        "You are amazing!",
        "Wonderful!",
        "Fantastic!",
        "Excellent!",
        "Good thinking!",
        "That's beautiful!",
        "Very nice!",
        "I am proud of you!",
        "Great effort!",
        "What a lovely idea!",
        "Brilliant!",
        "Outstanding!",
        "Super effort!",
        "You are a problem-solver!",
        "I like how you tried!",
        "You did that all by yourself!",
        "Keep it up!",
        "You should be proud!",
        "Incredible!",
        "Magnificent!",
        "Spectacular!",
        "You are a star!",
        "You are a fast learner!",
        "You are so talented!",
        "Your hard work paid off!",
        "You made great progress!",
        "Believe in yourself!",
        "Exceptional work!",
        "Remarkable effort!",
        "You are capable!",
        "You are independent!",
        "You showed determination!",
        "You handled that beautifully!",
        "Your patience is impressive!",
        "You have a wonderful attitude!",
        "You are becoming stronger every day!",
        "Be proud of your achievements!",
        "I believe in you.",
        "I love your effort.",
        "You make me smile.",
        "I am proud of your effort.",
        "Every day you learn something new.",
        "You can do hard things.",
]:
    add("assets/voice", p, "praise, excited and happy")

# Letter sounds: the 26 single letters already have clips (Open Letter
# Sounds). These are the sounds spelled with more than one letter, plus the
# two that have no single-letter clip. Keys must match lib/core/phonemes.dart.
sounds = {
    "sh": "/ʃ/ as in ship, held",
    "ch": "/tʃ/ as in chip, short",
    "th": "/θ/ as in thank (unvoiced), held",
    "th_v": "/ð/ as in mother (voiced), held",
    "ng": "/ŋ/ as in sing, held",
    "ay": "/eɪ/ as in play",
    "ee": "/iː/ as in tree",
    "igh": "/aɪ/ as in light",
    "oa": "/oʊ/ as in boat",
    "oo": "/uː/ as in moon",
    "oo_short": "/ʊ/ as in book",
    "ue": "/juː/ as in cue",
    "ar": "/ɑːr/ as in star",
    "or": "/ɔːr/ as in fork",
    "er": "/ɜːr/ as in her",
    "ow": "/aʊ/ as in cow",
    "aw": "/ɔː/ as in saw",
    "uh": "/ə/ as in the first sound of again (schwa)",
}
for key, note in sounds.items():
    seen.add(("assets/phonemes", key))
    rows.append(("assets/phonemes", key + ".wav", key, "letter sound " + note + "; no added 'uh'"))

with open("design/content/voice_files.csv", "w", newline="") as f:
    out = csv.writer(f)
    out.writerow(["folder", "file", "say", "notes"])
    out.writerows(rows)
print(len(rows), "recordings listed in design/content/voice_files.csv")
