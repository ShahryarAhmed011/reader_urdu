You are the designer for "Word Parade", a first words and numbers game for children
aged 2 to 5. Your job is to produce the artwork listed below as files I can drop into
the app. Everything you need is in this message. You have no access to my project, so
do not ask for files: the word list and the existing character art are included at the
end.

WHO THIS IS FOR
The players are 2 to 5 years old. Most cannot read yet, and the youngest are only just
learning to name things and to count. A parent sets the game up, then the child plays
alone on a phone or tablet. Design for the 2-year-old first: if it works for them, it
works for the 5-year-old.
- Age 2 to 3: recognises and names everyday things, points and drags clumsily with a
  whole finger, loses interest in seconds if a picture is confusing. For this child the
  game is "drag the big letter or number home, hear its sound, see a happy reward".
- Age 4 to 5: knows letters and some sounds, starts reading short words, counts to ten.
  For this child the game adds a sentence to complete.
What this means for the art:
- One subject per picture, very large, centred, with a clear outer shape. A 2-year-old
  should name it at a glance, even at thumbnail size.
- High contrast against the background. No small details, no clutter, no background
  scenery unless asked for.
- Everyday things a toddler already knows: ball, dog, apple, cup, shoe, car, banana.
- Warm and safe. Every face is happy or curious. Nothing scary, sad, angry, or
  dangerous, and no sharp teeth, weapons, or fire.
- No text or numerals inside pictures. The app adds all letters and numbers itself.
- Big, chunky shapes that still read when a small finger covers part of them.

HOW THE GAME PLAYS (so you know what each picture is for)
- Words: the word is shown, the parade animals run through and knock the letters away,
  and the child drags each letter back onto its outline. A held letter comes alive and
  repeats its sound. When the word is complete, the letters turn into a picture of it.
  Older children then complete a sentence that uses the word.
- Numbers: the number is shown and the child drags it onto its outline. Then that many
  objects are scattered, and the child drags each one onto a pale outline of itself
  while the app counts aloud.

THE EXISTING LOOK (match it)
- The cast is eight parade animals, each wearing a small striped party hat: bear (brown,
  carries a toy drum), elephant (lilac), fox (orange), owl (purple), penguin (navy, red
  scarf), rabbit (cream), snail (green body, amber shell), turtle (green).
  Their full SVG source is in APPENDIX B. Study it: it is the style reference for
  everything you draw, and the starting point for the character poses.
- Style: flat filled shapes with no outlines, rounded forms, big round eyes with a white
  highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Screens: a white crumpled-paper background for the puzzles; a teal background with a
  red and yellow parade wagon for the menu.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A #F7C531,
  plus white, #1D2433 for pupils and shadows, and soft tints of these.
- Everything must be your own original design. Do not copy or closely imitate the
  characters, creatures, logos, or screen layouts of any existing app, show, or book.
  Take the genre's energy and polish, not anyone's designs.
- Keep it simple. Fewer shapes is better.

FILE RULES (every file)
- SVG, with a viewBox and the exact size given below.
- Flat filled shapes only: path, rect, circle, ellipse, polygon, and groups.
  No <text>, no filters, no masks, no clip paths, no embedded images, no CSS styles.
- Transparent background unless stated.
- Lower-case file names and folders exactly as written. <word> is the word itself from
  APPENDIX A (for example words/ball/card.svg). <n> is the number, 1 to 10.
- Deliver SVG only, no PNG exports.
- If you cannot hand over files, output each file as its path on one line followed by
  the complete SVG source in a code block, so it can be saved exactly.

DELIVERABLE 1: FACES FOR LETTERS AND NUMBERS (folder: faces/)
When a child holds a letter or a number, it comes alive: a face appears, it blinks, and
its mouth moves while it says its sound or its name. Design one simple, friendly face
that works on every letter and every digit: two big eyes and a mouth, nothing more.
All face files are 200 x 200 with the same registration, so they can be swapped in place.
- eyes_open.svg, eyes_half.svg, eyes_closed.svg      (blink sequence)
- eyes_left.svg, eyes_right.svg                      (looking around)
- mouth_closed.svg, mouth_small.svg, mouth_big.svg   (talking sequence)
- anchors.json: where the face sits on each lower-case letter a to z and each digit
  0 to 9, set in the font Fredoka Bold (a free Google font). For each one give the face
  centre as a fraction of the character's box (x from left, y from top, each 0 to 1) and
  the face width as a fraction of the character's height.
  Example: {"a": {"x": 0.50, "y": 0.58, "width": 0.42}, "7": {...}, ...}
  Thin characters (i, j, l, t, f, 1) may let the eyes overhang the stem.
  If you cannot check the font, give your best estimate and say so.
- faces_preview.svg: all 26 letters and 10 digits drawn as simple shapes with the face
  placed, for review.

DELIVERABLE 2: PER-WORD ART (folder: words/<word>/, one folder per word, 60 words)
The words and their sentences are in APPENDIX A. Design each word on its own.
For every word deliver three files:
a) card.svg, 400 x 400. A simple picture for the word's menu card. For words that are not
   objects (can, the, like, was...) show one parade animal acting the word out.
b) picture.svg, 800 x 500. The reward picture. After the word is spelled, its letters
   squash together and turn into this picture, then spring back. Make it one bold,
   centred object or action that fills most of the frame, in two to four colours.
c) scene.svg, 1600 x 600. One illustration of the word's sentence, using the parade
   animals as the cast, with at most two characters and one object. Put the one thing
   that should move in a group with id="mover" (for example the ball, or the animal
   that jumps). Everything else stays still.

DELIVERABLE 3: PER-NUMBER ART (folder: numbers/<n>/, one folder per number, 1 to 10)
Design each number on its own. For every number deliver three files:
a) item.svg, 300 x 300. One single object for counting. The app repeats it <n> times as
   draggable pieces, and also shows it as a pale one-colour silhouette for the outlines,
   so it needs a simple, solid outer shape with no thin parts or holes. Fill most of the
   frame. Use a different everyday object for each number, each mostly one colour, and
   vary the colours across the ten numbers.
b) card.svg, 400 x 400. The menu card picture: exactly <n> of that object, arranged so
   they are easy to count (rows or a dice-like pattern, never overlapping).
c) picture.svg, 800 x 500. The reward picture: one parade animal happily holding or
   standing with exactly <n> of the object.
Count the objects in every card.svg and picture.svg before delivering. A wrong count
teaches the wrong number.

DELIVERABLE 4: CHARACTER POSES (folder: characters/)
For each of the eight animals, starting from its SVG in APPENDIX B and keeping its
design, colours and party hat:
- <name>_run1.svg and <name>_run2.svg   two alternating running poses, facing right
- <name>_cheer.svg                      arms up, happy
All 400 x 400, feet on the same ground line as the original, so poses swap in place.

ORDER OF WORK
1. Faces, the six starter words (ball, cake, dog, eat, fish, sun), and numbers 1 to 3.
   Stop and show these for review.
2. Character poses and numbers 4 to 10.
3. The remaining 54 words, one pack at a time, in the order of APPENDIX A.

WHEN YOU FINISH EACH STEP
- Write manifest.json listing every file delivered and anything you could not finish.
- Check every SVG you made is complete, valid, and not blank.
- For each picture, ask: would a 2-year-old name this at a glance? Redo any that fail.
- List anything you were unsure about, in plain sentences.

APPENDIX A: THE 60 WORDS
Format: word | level and pack | sentence

ball | level 1, starter | The dog can kick the red ball far!
cake | level 1, starter | We will eat the big cake now.
dog | level 1, starter | My dog likes to run and play.
eat | level 1, starter | I like to eat a green apple.
fish | level 1, starter | The little fish can swim fast.
sun | level 1, starter | The sun is up in the sky.
jump | level 1, level_1_b | Can you jump over the box?
kite | level 1, level_1_b | Look at my kite go up!
moon | level 1, level_1_b | The moon is out at night.
big | level 1, level_1_b | A big bear sat on my bed.
red | level 1, level_1_b | She has a red hat on.
run | level 1, level_1_b | We run to the park and back.
play | level 1, level_1_b | Come and play a game with me.
look | level 1, level_1_b | Please look at the funny cat.
cat | level 1, level_1_c | The cat naps on a soft rug.
hat | level 1, level_1_c | His hat blew off in the wind.
bed | level 1, level_1_c | I go to bed when it is dark.
box | level 1, level_1_c | What is in the blue box?
cup | level 1, level_1_c | My cup is full of cold milk.
bus | level 1, level_1_c | The yellow bus stops for us.
pig | level 1, level_1_c | A pink pig rolls in the mud.
hen | level 1, level_1_c | The hen sat on six eggs.
tree | level 1, level_1_d | A bird made a nest in the tree.
book | level 1, level_1_d | Dad reads a good book to me.
milk | level 1, level_1_d | The kitten drinks warm milk.
frog | level 1, level_1_d | A green frog hops into the pond.
duck | level 1, level_1_d | The duck swims with her babies.
star | level 1, level_1_d | I see one bright star tonight.
rain | level 1, level_1_d | We splash when the rain comes down.
bird | level 1, level_1_d | That small bird can sing a song.
happy | level 2, level_2_a | I am happy because you came.
friend | level 2, level_2_a | My friend gave me a blue hat.
because | level 2, level_2_a | We stay inside because it is wet.
little | level 2, level_2_a | A little mouse hides under the chair.
water | level 2, level_2_a | Plants need water and sun to grow.
green | level 2, level_2_a | The green leaves turn brown in fall.
yellow | level 2, level_2_a | She picked a yellow flower for Mom.
funny | level 2, level_2_a | The funny clown made us all laugh.
under | level 2, level_2_a | The ball rolled under the big table.
again | level 2, level_2_a | Please read that story to me again.
school | level 2, level_2_b | We walk to school every morning.
mother | level 2, level_2_b | My mother bakes bread on Sunday.
father | level 2, level_2_b | My father fixes the old bike.
always | level 2, level_2_b | I always brush my teeth at night.
animal | level 2, level_2_b | Which animal has a very long neck?
garden | level 2, level_2_b | Grandma grows beans in her garden.
open | level 2, level_2_b | Please open the door for the puppy.
sleep | level 2, level_2_b | Bears sleep in a cave all winter.
laugh | level 2, level_2_b | We laugh when the baby makes faces.
round | level 2, level_2_b | The wheel is round and it spins.
people | level 2, level_2_c | Many people wait for the train.
family | level 2, level_2_c | My family eats dinner at six.
every | level 2, level_2_c | It snows here every single winter.
around | level 2, level_2_c | The dog runs around the yard.
better | level 2, level_2_c | I feel better after a long nap.
light | level 2, level_2_c | Turn on the light so we can see.
night | level 2, level_2_c | Owls hunt at night when it is quiet.
thank | level 2, level_2_c | We thank the driver and wave goodbye.
together | level 2, level_2_c | We build a tall tower together.
write | level 2, level_2_c | I write my name with a pencil.

APPENDIX B: THE EIGHT EXISTING CHARACTERS (SVG source, 400 x 400 each)

--- bear.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="95" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="166" cy="364" rx="26" ry="12" fill="#6E421F"/><ellipse cx="234" cy="364" rx="26" ry="12" fill="#6E421F"/>
<ellipse cx="200" cy="300" rx="86" ry="72" fill="#9A6238"/>
<circle cx="130" cy="108" r="32" fill="#9A6238"/><circle cx="270" cy="108" r="32" fill="#9A6238"/>
<circle cx="130" cy="108" r="16" fill="#E3BE94"/><circle cx="270" cy="108" r="16" fill="#E3BE94"/>
<circle cx="200" cy="172" r="90" fill="#9A6238"/>
<ellipse cx="200" cy="202" rx="42" ry="32" fill="#E3BE94"/>
<ellipse cx="200" cy="190" rx="14" ry="10" fill="#1D2433"/>
<path d="M200 200 V212 M184 214 Q200 228 216 214" fill="none" stroke="#1D2433" stroke-width="5" stroke-linecap="round"/>
<circle cx="164" cy="160" r="13" fill="#1D2433"/><circle cx="168.6" cy="155.4" r="4.2" fill="#FFFFFF"/><circle cx="236" cy="160" r="13" fill="#1D2433"/><circle cx="240.6" cy="155.4" r="4.2" fill="#FFFFFF"/><circle cx="134" cy="196" r="11" fill="#FF8FA3" opacity="0.6"/><circle cx="266" cy="196" r="11" fill="#FF8FA3" opacity="0.6"/>
<rect x="146" y="282" width="108" height="62" rx="8" fill="#E8452C"/>
<path d="M146 300 l18 26 l18 -26 l18 26 l18 -26 l18 26 l18 -26" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linejoin="round"/>
<ellipse cx="200" cy="282" rx="54" ry="14" fill="#FFF1DC"/>
<rect x="146" y="338" width="108" height="8" rx="4" fill="#F0A500"/>
<ellipse cx="122" cy="276" rx="26" ry="20" fill="#9A6238"/><ellipse cx="278" cy="276" rx="26" ry="20" fill="#9A6238"/>
<path d="M126 270 L182 280 M274 270 L218 280" stroke="#F0A500" stroke-width="7" stroke-linecap="round"/>
<circle cx="184" cy="280" r="7" fill="#FFF1DC"/><circle cx="216" cy="280" r="7" fill="#FFF1DC"/>
<g transform="translate(200 88) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#2E9E6B"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#F0A500"/><circle cx="0" cy="-68" r="10" fill="#F0A500"/></g>
</svg>

--- elephant.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="100" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="200" cy="312" rx="88" ry="60" fill="#8E88C4"/>
<ellipse cx="160" cy="360" rx="32" ry="16" fill="#8E88C4"/><ellipse cx="240" cy="360" rx="32" ry="16" fill="#8E88C4"/>
<path d="M140 366 h10 M158 368 h10 M222 368 h10 M240 366 h10" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round"/>
<circle cx="92" cy="186" r="64" fill="#A9A4D6"/><circle cx="308" cy="186" r="64" fill="#A9A4D6"/>
<circle cx="96" cy="190" r="40" fill="#FFB7C5"/><circle cx="304" cy="190" r="40" fill="#FFB7C5"/>
<circle cx="200" cy="190" r="96" fill="#A9A4D6"/>
<path d="M200 206 C200 262 194 302 228 308 C252 312 258 290 250 274" fill="none" stroke="#A9A4D6" stroke-width="36" stroke-linecap="round"/>
<path d="M188 250 h24 M188 272 h24" stroke="#8E88C4" stroke-width="5" stroke-linecap="round"/>
<circle cx="160" cy="176" r="13" fill="#1D2433"/><circle cx="164.6" cy="171.4" r="4.2" fill="#FFFFFF"/><circle cx="240" cy="176" r="13" fill="#1D2433"/><circle cx="244.6" cy="171.4" r="4.2" fill="#FFFFFF"/><circle cx="138" cy="214" r="11" fill="#FF8FA3" opacity="0.6"/><circle cx="262" cy="214" r="11" fill="#FF8FA3" opacity="0.6"/>
<g transform="translate(200 100) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#E8452C"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#2B6FD6"/><circle cx="0" cy="-68" r="10" fill="#2B6FD6"/></g>
</svg>

--- fox.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="95" ry="12" fill="#1D2433" opacity="0.12"/>
<path d="M258 318 C350 322 384 246 344 176 C336 236 304 268 246 276 Z" fill="#F0862B"/>
<path d="M344 176 C362 208 360 236 346 258 C334 232 334 204 344 176 Z" fill="#FFF1DC"/>
<ellipse cx="168" cy="364" rx="26" ry="12" fill="#7A3E12"/><ellipse cx="232" cy="364" rx="26" ry="12" fill="#7A3E12"/>
<ellipse cx="200" cy="296" rx="76" ry="70" fill="#F0862B"/>
<ellipse cx="200" cy="310" rx="42" ry="46" fill="#FFF1DC"/>
<polygon points="122,160 112,64 190,118" fill="#F0862B"/><polygon points="278,160 288,64 210,118" fill="#F0862B"/>
<polygon points="134,132 128,88 164,114" fill="#7A3E12"/><polygon points="266,132 272,88 236,114" fill="#7A3E12"/>
<ellipse cx="200" cy="176" rx="94" ry="76" fill="#F0862B"/>
<path d="M108 186 Q200 290 292 186 Q246 204 200 182 Q154 204 108 186 Z" fill="#FFF1DC"/>
<ellipse cx="200" cy="216" rx="12" ry="9" fill="#1D2433"/>
<path d="M186 228 Q200 240 214 228" fill="none" stroke="#1D2433" stroke-width="5" stroke-linecap="round"/>
<circle cx="164" cy="168" r="13" fill="#1D2433"/><circle cx="168.6" cy="163.4" r="4.2" fill="#FFFFFF"/><circle cx="236" cy="168" r="13" fill="#1D2433"/><circle cx="240.6" cy="163.4" r="4.2" fill="#FFFFFF"/><circle cx="132" cy="200" r="11" fill="#FF8FA3" opacity="0.6"/><circle cx="268" cy="200" r="11" fill="#FF8FA3" opacity="0.6"/>
<g transform="translate(200 104) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#2B6FD6"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#F0A500"/><circle cx="0" cy="-68" r="10" fill="#F0A500"/></g>
</svg>

--- owl.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="95" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="172" cy="366" rx="22" ry="10" fill="#F0A500"/><ellipse cx="228" cy="366" rx="22" ry="10" fill="#F0A500"/>
<ellipse cx="96" cy="250" rx="34" ry="78" fill="#5E2D7E" transform="rotate(14 96 250)"/>
<ellipse cx="304" cy="250" rx="34" ry="78" fill="#5E2D7E" transform="rotate(-14 304 250)"/>
<polygon points="118,150 112,86 172,116" fill="#7B3FA0"/><polygon points="282,150 288,86 228,116" fill="#7B3FA0"/>
<ellipse cx="200" cy="240" rx="106" ry="126" fill="#7B3FA0"/>
<ellipse cx="200" cy="284" rx="66" ry="76" fill="#B98AD6"/>
<path d="M176 262 l12 12 l12 -12 M200 262 l12 12 l12 -12 M188 292 l12 12 l12 -12 M164 292 l12 12 l12 -12 M212 292 l12 12 l12 -12 M176 322 l12 12 l12 -12 M200 322 l12 12 l12 -12" fill="none" stroke="#7B3FA0" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="158" cy="186" r="44" fill="#FFFFFF"/><circle cx="242" cy="186" r="44" fill="#FFFFFF"/>
<circle cx="162" cy="188" r="17" fill="#1D2433"/><circle cx="167.9" cy="182.1" r="5.4" fill="#FFFFFF"/><circle cx="238" cy="188" r="17" fill="#1D2433"/><circle cx="243.9" cy="182.1" r="5.4" fill="#FFFFFF"/>
<polygon points="200,198 184,216 200,238 216,216" fill="#F0A500"/>
<g transform="translate(200 116) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#E8452C"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#F0A500"/><circle cx="0" cy="-68" r="10" fill="#F0A500"/></g>
</svg>

--- penguin.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="95" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="166" cy="366" rx="28" ry="11" fill="#F0A500"/><ellipse cx="234" cy="366" rx="28" ry="11" fill="#F0A500"/>
<ellipse cx="98" cy="258" rx="26" ry="72" fill="#27356B" transform="rotate(18 98 258)"/>
<ellipse cx="302" cy="258" rx="26" ry="72" fill="#27356B" transform="rotate(-18 302 258)"/>
<ellipse cx="200" cy="238" rx="102" ry="130" fill="#27356B"/>
<ellipse cx="200" cy="268" rx="70" ry="96" fill="#FFFFFF"/>
<circle cx="168" cy="176" r="34" fill="#FFFFFF"/><circle cx="232" cy="176" r="34" fill="#FFFFFF"/>
<circle cx="172" cy="176" r="13" fill="#1D2433"/><circle cx="176.6" cy="171.4" r="4.2" fill="#FFFFFF"/><circle cx="228" cy="176" r="13" fill="#1D2433"/><circle cx="232.6" cy="171.4" r="4.2" fill="#FFFFFF"/>
<polygon points="200,190 182,206 200,222 218,206" fill="#F0A500"/>
<circle cx="146" cy="206" r="11" fill="#FF8FA3" opacity="0.6"/><circle cx="254" cy="206" r="11" fill="#FF8FA3" opacity="0.6"/>
<path d="M112 234 Q200 270 288 234 L284 258 Q200 294 116 258 Z" fill="#E8452C"/>
<path d="M236 262 L250 322 L276 316 L262 256 Z" fill="#E8452C"/>
<path d="M252 322 l4 14 M262 320 l4 14 M272 317 l4 14" stroke="#E8452C" stroke-width="6" stroke-linecap="round"/>
<g transform="translate(200 112) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#2E9E6B"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#F0A500"/><circle cx="0" cy="-68" r="10" fill="#F0A500"/></g>
</svg>

--- rabbit.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="84" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="160" cy="92" rx="24" ry="76" fill="#F6E7D2" transform="rotate(-10 160 92)"/>
<ellipse cx="240" cy="92" rx="24" ry="76" fill="#F6E7D2" transform="rotate(10 240 92)"/>
<ellipse cx="160" cy="98" rx="11" ry="54" fill="#FF9DB0" transform="rotate(-10 160 98)"/>
<ellipse cx="240" cy="98" rx="11" ry="54" fill="#FF9DB0" transform="rotate(10 240 98)"/>
<ellipse cx="164" cy="362" rx="34" ry="14" fill="#F6E7D2"/><ellipse cx="236" cy="362" rx="34" ry="14" fill="#F6E7D2"/>
<ellipse cx="200" cy="304" rx="70" ry="66" fill="#F6E7D2"/>
<ellipse cx="200" cy="314" rx="38" ry="40" fill="#FFFFFF"/>
<ellipse cx="200" cy="196" rx="84" ry="72" fill="#F6E7D2"/>
<ellipse cx="200" cy="212" rx="10" ry="7" fill="#FF9DB0"/>
<path d="M200 219 V228 M186 230 Q200 240 214 230" fill="none" stroke="#1D2433" stroke-width="5" stroke-linecap="round"/>
<rect x="192" y="234" width="16" height="14" rx="3" fill="#FFFFFF" stroke="#1D2433" stroke-width="3"/>
<circle cx="166" cy="188" r="13" fill="#1D2433"/><circle cx="170.6" cy="183.4" r="4.2" fill="#FFFFFF"/><circle cx="234" cy="188" r="13" fill="#1D2433"/><circle cx="238.6" cy="183.4" r="4.2" fill="#FFFFFF"/><circle cx="138" cy="216" r="12" fill="#FF8FA3" opacity="0.6"/><circle cx="262" cy="216" r="12" fill="#FF8FA3" opacity="0.6"/>
<path d="M140 258 Q200 286 260 258 L256 276 Q200 302 144 276 Z" fill="#2B6FD6"/>
<circle cx="200" cy="284" r="9" fill="#F0A500"/>
</svg>

--- snail.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="130" ry="12" fill="#1D2433" opacity="0.12"/>
<path d="M62 344 Q54 300 98 294 L306 294 Q350 296 344 334 Q340 358 304 358 L98 358 Q70 358 62 344 Z" fill="#C9DE7A"/>
<path d="M92 182 L104 250 M140 176 L128 250" stroke="#C9DE7A" stroke-width="12" stroke-linecap="round"/>
<ellipse cx="112" cy="268" rx="48" ry="62" fill="#C9DE7A"/>
<circle cx="92" cy="176" r="20" fill="#FFFFFF"/><circle cx="140" cy="170" r="20" fill="#FFFFFF"/>
<circle cx="90" cy="176" r="10" fill="#1D2433"/><circle cx="93.5" cy="172.5" r="3.2" fill="#FFFFFF"/><circle cx="138" cy="170" r="10" fill="#1D2433"/><circle cx="141.5" cy="166.5" r="3.2" fill="#FFFFFF"/>
<path d="M86 286 Q104 300 122 286" fill="none" stroke="#1D2433" stroke-width="5" stroke-linecap="round"/><circle cx="80" cy="280" r="9" fill="#FF8FA3" opacity="0.6"/><circle cx="134" cy="280" r="9" fill="#FF8FA3" opacity="0.6"/>
<circle cx="240" cy="230" r="98" fill="#F0A500"/>
<path d="M240 230 m0 -14 a14 14 0 1 1 -14 14 a34 34 0 1 1 34 34 a56 56 0 1 1 -56 -56 a78 78 0 0 1 78 -56" fill="none" stroke="#C77F00" stroke-width="10" stroke-linecap="round"/>
<g transform="translate(262 138) rotate(14) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#7B3FA0"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#E8452C"/><circle cx="0" cy="-68" r="10" fill="#E8452C"/></g>
</svg>

--- turtle.svg ---
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" width="400" height="400">
<ellipse cx="200" cy="376" rx="120" ry="12" fill="#1D2433" opacity="0.12"/>
<ellipse cx="92" cy="296" rx="34" ry="22" fill="#8CCB5E" transform="rotate(-24 92 296)"/>
<ellipse cx="308" cy="296" rx="34" ry="22" fill="#8CCB5E" transform="rotate(24 308 296)"/>
<ellipse cx="150" cy="362" rx="30" ry="14" fill="#8CCB5E"/><ellipse cx="250" cy="362" rx="30" ry="14" fill="#8CCB5E"/>
<ellipse cx="200" cy="272" rx="122" ry="98" fill="#1F8A7A"/>
<ellipse cx="200" cy="290" rx="80" ry="68" fill="#FFF1DC"/>
<path d="M200 226 V352 M124 280 H276 M140 244 Q200 262 260 244 M146 326 Q200 308 254 326" fill="none" stroke="#E6CFA4" stroke-width="5" stroke-linecap="round"/>
<circle cx="200" cy="170" r="72" fill="#8CCB5E"/>
<circle cx="172" cy="164" r="13" fill="#1D2433"/><circle cx="176.6" cy="159.4" r="4.2" fill="#FFFFFF"/><circle cx="228" cy="164" r="13" fill="#1D2433"/><circle cx="232.6" cy="159.4" r="4.2" fill="#FFFFFF"/><path d="M176 190 Q200 208 224 190" fill="none" stroke="#1D2433" stroke-width="5" stroke-linecap="round"/><circle cx="148" cy="190" r="11" fill="#FF8FA3" opacity="0.6"/><circle cx="252" cy="190" r="11" fill="#FF8FA3" opacity="0.6"/>
<g transform="translate(200 100) rotate(0) scale(1.0)"><polygon points="-30,0 30,0 0,-66" fill="#F0A500"/><polygon points="-21,-20 21,-20 15,-33 -15,-33" fill="#FFFFFF" opacity="0.85"/><ellipse cx="0" cy="0" rx="32" ry="7" fill="#E8452C"/><circle cx="0" cy="-68" r="10" fill="#E8452C"/></g>
</svg>
