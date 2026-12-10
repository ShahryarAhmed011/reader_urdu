# Art prompts for the 56 new words

The catalog now has 116 words. The 56 new ones are written, voiced and ready in
the app, but **each word stays hidden until its three pictures are in
`assets/words/<word>/`** (card.svg, picture.svg, scene.svg). The 60 words you
already have are not affected.

## How to use these prompts

1. Paste one batch at a time into the design tool (or send it to an illustrator).
   Each batch is complete on its own.
2. Attach these reference files with every batch (they are in this project):
   - `assets/words/cat/card.svg`, `picture.svg`, `scene.svg` (rename to
     cat-card.svg, cat-picture.svg, cat-scene.svg)
   - `assets/words/ball/card.svg`, `picture.svg`, `scene.svg` (ball-card.svg …)
   - `assets/characters/bear.svg`, `elephant.svg`, `fox.svg`, `owl.svg`,
     `penguin.svg`, `rabbit.svg`, `snail.svg`, `turtle.svg`
3. Unzip what comes back into the project root, so the files land in
   `assets/words/<word>/`, then run `python3 tool/sync_assets.py` (or tell me
   and I'll check and import them). The words appear in the app on the next run.

Batch 1 (ant … web) holds 10 young words (ages 2 to 3), so it is the best one to
do first. Animated word art (`word.svg`, like `docs/word-art-prompts.md`) is
optional: words without it turn into their picture.

## Batch 1 of 6: ant, bag, bug, fox, jet, map, jam, pen, van, web

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (10 words; better ideas are welcome)

ANT
  - card and picture: A small red-brown ant with a big friendly face, carrying a green leaf over its head.
  - sentence: "The ant can carry a big leaf."
  - short version (age 4): "The ant is small."
  - scene: The ant marches along carrying a leaf much bigger than itself.
  - moves (in the scene): the ant with its leaf

BAG
  - card and picture: A red school bag with a front pocket and a carry handle.
  - sentence: "Put your book in the red bag."
  - short version (age 4): "My bag is red."
  - scene: The rabbit puts a blue book into a red bag on the floor.
  - moves (in the scene): the book, dropping into the bag

BUG
  - card and picture: A round ladybird-style bug, red with dark spots and a smiling face.
  - sentence: "A tiny bug sat on the rose."
  - short version (age 4): "I see a bug."
  - scene: A tiny smiling bug sits on a big pink rose.
  - moves (in the scene): the bug

FOX
  - card and picture: The parade fox standing proudly, tail curled.
  - sentence: "The fox hid in the tall grass."
  - short version (age 4): "The fox hid."
  - scene: The fox peeps out from tall green grass, only its head and ears showing.
  - moves (in the scene): the fox

JET
  - card and picture: A chunky toy-like passenger jet with round windows, flying.
  - sentence: "The jet flies high over the town."
  - short version (age 4): "The jet is fast."
  - scene: A jet flies high above a little town of colourful houses.
  - moves (in the scene): the jet

MAP
  - card and picture: An unfolded paper map with a dotted path, a tree and a red X.
  - sentence: "We use a map to find the park."
  - short version (age 4): "Look at the map."
  - scene: The penguin holds an open map; a park with a tree and a swing is beside them.
  - moves (in the scene): the map, unfolding

JAM
  - card and picture: A glass jar of red strawberry jam with a checked cloth lid.
  - sentence: "Mom puts jam on my toast."
  - short version (age 4): "I like jam."
  - scene: A slice of toast with red jam spread on it, a jam jar and spoon next to it; the bear smiles behind it.
  - moves (in the scene): the spoon, spreading

PEN
  - card and picture: A fat blue pen with its cap on the end.
  - sentence: "I draw a cat with my blue pen."
  - short version (age 4): "I have a pen."
  - scene: The owl draws a simple cat on a sheet of paper with a blue pen.
  - moves (in the scene): the pen

VAN
  - card and picture: A friendly rounded camper van, mint green with white top.
  - sentence: "The van takes us to the beach."
  - short version (age 4): "The van is big."
  - scene: A van with a surfboard on its roof drives towards a sunny beach.
  - moves (in the scene): the van

WEB
  - card and picture: A round, shiny spider web with dew drops (no spider in the picture).
  - sentence: "A little spider spins a shiny web."
  - short version (age 4): "I see a web."
  - scene: A cute little spider with big eyes hangs from a shiny round web.
  - moves (in the scene): the spider, bobbing on its thread
```

## Batch 2 of 6: nut, egg, bee, car, cow, owl, bell, boat, goat, ship

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (10 words; better ideas are welcome)

NUT
  - card and picture: One big brown acorn-style nut with a cap.
  - sentence: "The squirrel hides a nut in the tree."
  - short version (age 4): "The nut is brown."
  - scene: A squirrel tucks a nut into a hole in a tree trunk.
  - moves (in the scene): the squirrel's tail

EGG
  - card and picture: One white egg, cracked open a little, sunny yolk peeking out, or whole egg in an egg cup.
  - sentence: "I eat an egg for my breakfast."
  - short version (age 4): "I eat an egg."
  - scene: A boiled egg in an egg cup on a breakfast plate with toast soldiers; the turtle with a spoon.
  - moves (in the scene): the spoon

BEE
  - card and picture: A round, fuzzy bee with stripes and small wings.
  - sentence: "A busy bee makes sweet honey."
  - short version (age 4): "The bee can buzz."
  - scene: A busy bee flies to a honey pot dripping with golden honey.
  - moves (in the scene): the bee

CAR
  - card and picture: A round, friendly green car seen from the side.
  - sentence: "Dad drives the green car to work."
  - short version (age 4): "The car is green."
  - scene: The elephant drives a green car along a road towards a small office building.
  - moves (in the scene): the car

COW
  - card and picture: A smiling black-and-white cow standing.
  - sentence: "The cow eats grass on the farm."
  - short version (age 4): "The cow says moo."
  - scene: A cow eats grass in a green field with a red barn behind.
  - moves (in the scene): the cow's head, munching

OWL
  - card and picture: The parade owl, wide awake, on a branch.
  - sentence: "The owl sits on a branch at night."
  - short version (age 4): "The owl can hoot."
  - scene: The owl sits on a branch under a crescent moon and stars.
  - moves (in the scene): the owl, blinking and bobbing

BELL
  - card and picture: A shiny golden bell with a red bow on top.
  - sentence: "Ring the bell when you get home."
  - short version (age 4): "Ring the bell!"
  - scene: The rabbit rings a golden bell hanging beside a front door.
  - moves (in the scene): the bell, swinging

BOAT
  - card and picture: A little wooden sailing boat with a white sail.
  - sentence: "We sail a little boat on the lake."
  - short version (age 4): "The boat can float."
  - scene: A little sailing boat floats on a calm blue lake, the penguin aboard.
  - moves (in the scene): the boat, bobbing

GOAT
  - card and picture: A white goat with little horns and a beard, smiling.
  - sentence: "The goat climbs up the big rock."
  - short version (age 4): "The goat can climb."
  - scene: A goat climbs up a big grey rock, one hoof raised.
  - moves (in the scene): the goat

SHIP
  - card and picture: A big friendly ship with a red funnel and round portholes.
  - sentence: "A big ship sails across the sea."
  - short version (age 4): "The ship sails."
  - scene: A big ship sails across a wavy blue sea.
  - moves (in the scene): the ship, rocking on the waves
```

## Batch 3 of 6: sock, leaf, snow, bike, crab, drum, gift, hand, lamp, nest

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (10 words; better ideas are welcome)

SOCK
  - card and picture: One striped sock (red and white).
  - sentence: "I found my red sock under the bed."
  - short version (age 4): "Where is my sock?"
  - scene: The fox finds a red sock under a bed, pulling it out happily.
  - moves (in the scene): the sock

LEAF
  - card and picture: One big yellow autumn leaf with a stem.
  - sentence: "A yellow leaf falls from the tree."
  - short version (age 4): "The leaf falls."
  - scene: A yellow leaf floats down from a tree.
  - moves (in the scene): the leaf, falling and swaying

SNOW
  - card and picture: A big snowflake, or a small heap of snow with snowflakes falling.
  - sentence: "We play in the soft white snow."
  - short version (age 4): "The snow is cold."
  - scene: The penguin plays in soft white snow, snowflakes falling.
  - moves (in the scene): the snowflakes

BIKE
  - card and picture: A bright red children's bike with a bell and a basket.
  - sentence: "I ride my bike to the park."
  - short version (age 4): "I ride my bike."
  - scene: The rabbit rides a red bike along a path to a park.
  - moves (in the scene): the bike with the rabbit

CRAB
  - card and picture: A round red crab with big claws up, smiling.
  - sentence: "A red crab walks on the sand."
  - short version (age 4): "The crab walks."
  - scene: A red crab walks sideways along a sandy beach.
  - moves (in the scene): the crab, walking sideways

DRUM
  - card and picture: The bear's toy drum: red sides, white top, two sticks.
  - sentence: "Bear bangs his drum very loud."
  - short version (age 4): "Bang the drum!"
  - scene: The bear bangs his drum, loud sound lines bursting out.
  - moves (in the scene): the drumsticks

GIFT
  - card and picture: A wrapped present: blue paper, big yellow bow.
  - sentence: "I made a gift for my best friend."
  - short version (age 4): "This gift is for you."
  - scene: The owl hands a wrapped gift to the fox, both smiling.
  - moves (in the scene): the gift

HAND
  - card and picture: One friendly open hand waving (skin tone neutral: warm peach or cartoon yellow), no rings.
  - sentence: "Wave your hand to say hello."
  - short version (age 4): "Wave your hand!"
  - scene: The rabbit waves hello, a big open paw raised.
  - moves (in the scene): the waving paw

LAMP
  - card and picture: A bedside lamp with a round shade, switched on and glowing.
  - sentence: "Turn on the lamp so I can read."
  - short version (age 4): "The lamp is on."
  - scene: The bear reads a book in bed next to a glowing lamp.
  - moves (in the scene): the lamp's glow, pulsing gently

NEST
  - card and picture: A round twig nest with three blue eggs.
  - sentence: "Three baby birds sleep in the nest."
  - short version (age 4): "Birds sit in the nest."
  - scene: Three baby birds peep out of a nest on a branch.
  - moves (in the scene): the baby birds, bobbing
```

## Batch 4 of 6: tent, apple, bread, clock, cloud, house, mouse, plant, sheep

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (9 words; better ideas are welcome)

TENT
  - card and picture: An orange triangle tent with the door flap open.
  - sentence: "We sleep in a tent in the woods."
  - short version (age 4): "We have a tent."
  - scene: The fox and the rabbit peek out of a tent among trees in the woods.
  - moves (in the scene): the tent flap

APPLE
  - card and picture: One shiny red apple with a leaf.
  - sentence: "I pick a red apple from the tree."
  - long version (age 6): "I pick a shiny red apple from the tree and bite it."
  - scene: The bear picks a red apple from a tree, apple in paw, a bite missing.
  - moves (in the scene): the apple

BREAD
  - card and picture: A golden loaf of bread with a slice cut.
  - sentence: "We share warm bread at lunch."
  - long version (age 6): "We share a loaf of warm bread with butter at lunch time."
  - scene: The elephant and the turtle share a warm loaf of bread at a little table.
  - moves (in the scene): steam over the bread

CLOCK
  - card and picture: A round wall clock with big hands (no numerals, only dots).
  - sentence: "The clock on the wall says it is time."
  - long version (age 6): "The clock on the wall says it is time to go home."
  - scene: A big round clock on a wall, the owl looking up at it, ready to go home.
  - moves (in the scene): the clock's long hand

CLOUD
  - card and picture: One fluffy white cloud with a soft smile.
  - sentence: "A fluffy cloud floats in the sky."
  - long version (age 6): "A white fluffy cloud floats slowly across the bright blue sky."
  - scene: A fluffy white cloud floats across a bright blue sky.
  - moves (in the scene): the cloud

HOUSE
  - card and picture: A small house with a red door, two windows and a roof.
  - sentence: "Our house has a red door."
  - long version (age 6): "Our little house has a red door and a garden in front."
  - scene: A little house with a red door and a small garden in front.
  - moves (in the scene): smoke from the chimney

MOUSE
  - card and picture: A small grey mouse with big round ears.
  - sentence: "A small mouse eats a bit of cheese."
  - long version (age 6): "A small gray mouse sneaks out to eat some yellow cheese."
  - scene: A grey mouse sneaks up to a yellow wedge of cheese.
  - moves (in the scene): the mouse

PLANT
  - card and picture: A green plant in a terracotta pot.
  - sentence: "I give my plant some water."
  - long version (age 6): "Every morning I give my plant some water so it can grow."
  - scene: The snail waters a little potted plant with a watering can.
  - moves (in the scene): water drops from the can

SHEEP
  - card and picture: A fluffy white sheep with a dark face and legs.
  - sentence: "The sheep has soft white wool."
  - long version (age 6): "The fluffy sheep has soft white wool that keeps it warm."
  - scene: A fluffy sheep stands in a field; its wool looks soft and warm.
  - moves (in the scene): the sheep, wiggling
```

## Batch 5 of 6: snake, train, truck, tiger, zebra, rabbit, monkey, rocket, flower

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (9 words; better ideas are welcome)

SNAKE
  - card and picture: A long friendly green snake with a smile (no fangs).
  - sentence: "The long snake hides in the grass."
  - long version (age 6): "The long green snake slides quietly through the tall grass to hide."
  - scene: A green snake slides through tall grass.
  - moves (in the scene): the snake, sliding

TRAIN
  - card and picture: A red toy-like steam train engine with round wheels.
  - sentence: "The train goes fast down the track."
  - long version (age 6): "The long red train goes down the track and blows its whistle."
  - scene: A red train goes along a track, puffs of steam from its whistle.
  - moves (in the scene): the train

TRUCK
  - card and picture: A yellow dump truck with big wheels.
  - sentence: "The big truck carries heavy rocks."
  - long version (age 6): "The yellow truck carries rocks up the hill to build a road."
  - scene: A yellow truck carries grey rocks up a hill.
  - moves (in the scene): the truck

TIGER
  - card and picture: A friendly orange tiger with black stripes, sitting, smiling (no sharp teeth).
  - sentence: "The tiger has orange and black stripes."
  - long version (age 6): "The tiger has bright orange fur with black stripes on its back."
  - scene: A smiling tiger walks through tall grass.
  - moves (in the scene): the tiger's tail

ZEBRA
  - card and picture: A smiling black-and-white zebra, standing.
  - sentence: "A zebra runs across the field."
  - long version (age 6): "A zebra with black and white stripes runs across the wide field."
  - scene: A zebra runs across a wide green field.
  - moves (in the scene): the zebra

RABBIT
  - card and picture: The parade rabbit, hopping.
  - sentence: "The rabbit hops into the garden."
  - long version (age 6): "The white rabbit hops into the garden to nibble a crunchy carrot."
  - scene: The rabbit hops into a vegetable garden towards a carrot.
  - moves (in the scene): the rabbit

MONKEY
  - card and picture: A brown monkey with a big smile, hanging by one arm.
  - sentence: "The monkey swings from a long vine."
  - long version (age 6): "The cheeky monkey swings from a long vine and grabs a banana."
  - scene: A monkey swings from a long vine, a banana in its other hand.
  - moves (in the scene): the monkey on the vine

ROCKET
  - card and picture: A red-and-white rocket with round windows and a flame.
  - sentence: "The rocket blasts up to the moon."
  - long version (age 6): "The shiny rocket blasts off into space and flies to the moon."
  - scene: A rocket blasts up into dark blue space towards a smiling moon.
  - moves (in the scene): the rocket

FLOWER
  - card and picture: One pink flower with a yellow centre and green leaves.
  - sentence: "A pretty flower grows in the sun."
  - long version (age 6): "A pink flower grows in the sun and a bee visits it."
  - scene: A pink flower grows in the sunshine and a bee lands on it.
  - moves (in the scene): the bee
```

## Batch 6 of 6: turtle, carrot, rainbow, picnic, birthday, banana, window, giraffe

```
Make artwork for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word; then the letters turn into a picture of the word. Older children
then complete a sentence that uses the word, and see a scene of that sentence.
The youngest (2 and 3) must be able to name every picture at a glance.

I am attaching reference files. MATCH THEIR STYLE EXACTLY:
- cat-card.svg, cat-picture.svg, cat-scene.svg and ball-card.svg,
  ball-picture.svg, ball-scene.svg: finished words from the app.
- bear.svg, elephant.svg, fox.svg, owl.svg, penguin.svg, rabbit.svg, snail.svg,
  turtle.svg: the app's eight "parade animals". They are the cast of every scene.
  Keep their look, colours and small striped party hats.

ART STYLE
- Flat filled shapes, no outlines, rounded and chunky. Big round eyes with a
  white highlight, pink cheek dots, a soft grey oval shadow under each figure.
- Warm and safe: every face happy or curious. Nothing scary, no sharp teeth, no
  weapons. Animals that might worry a toddler (snake, spider, tiger) are cute
  and smiling.
- One clear subject, large and centred, readable at thumbnail size. Few shapes.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A
  #F7C531, plus white, #1D2433 for pupils and shadows, soft tints of these, and the
  natural colours of things (fur, wood, leaves).
- No letters, words or numerals anywhere in the pictures.
- Original artwork only: do not copy or imitate any existing app, show, book or
  character.

FOR EVERY WORD, THREE SVG FILES
a) card.svg, 400 x 400: the word's home-screen card. The thing itself, simple,
   filling most of the frame.
b) picture.svg, 800 x 500: the reward picture the letters turn into. One bold,
   centred object or action filling most of the frame, two to four main colours.
c) scene.svg, 1600 x 600: the sentence, illustrated. At most two characters
   (from the cast, or the animal the word names) and the objects the sentence
   needs; a simple ground line or a few background shapes, no clutter. Put the
   ONE thing that moves in a group <g id="mover">...</g>; everything else is
   still. The short and long versions of the sentence use this same scene, so
   do not draw anything that only one of them mentions unless it fits all.

FILE RULES (every file)
- <svg xmlns="http://www.w3.org/2000/svg"> with viewBox and width/height set to
  the size above. Transparent background.
- Only path, rect, circle, ellipse, polygon, line and g. No <text>, no images, no
  filters, no masks, no clip paths, no gradients, no CSS, no animation, no
  JavaScript, no outside links. Each file under 60 KB.

FILES TO GIVE ME
- One .zip with one folder per word, named exactly like this:
    words/<word>/card.svg
    words/<word>/picture.svg
    words/<word>/scene.svg
  (for example words/ant/card.svg). Lower-case names, nothing else in the zip.
- A preview page showing every card, picture and scene of the batch.
- Before you finish: open every file and check it is complete and not blank, and
  ask of every picture "would a 2-year-old name this at a glance?" Redo any that
  fail.

WORDS FOR THIS BATCH (8 words; better ideas are welcome)

TURTLE
  - card and picture: The parade turtle, walking.
  - sentence: "The turtle walks very slowly."
  - long version (age 6): "The old turtle walks very slowly back to the pond to swim."
  - scene: The turtle walks slowly towards a small blue pond.
  - moves (in the scene): the turtle

CARROT
  - card and picture: One orange carrot with a green leafy top.
  - sentence: "I pull a carrot out of the ground."
  - long version (age 6): "I pull a long orange carrot out of the ground."
  - scene: The bear pulls a carrot out of the ground in a vegetable garden.
  - moves (in the scene): the carrot, coming up

RAINBOW
  - card and picture: A bright rainbow arching between two fluffy clouds.
  - sentence: "We see a rainbow after the rain."
  - long version (age 6): "We see a bright rainbow in the sky after the rain stops."
  - scene: A rainbow in the sky as the last raindrops stop; the fox looks up.
  - moves (in the scene): the raindrops

PICNIC
  - card and picture: A picnic basket on a red-checked blanket.
  - sentence: "We have a picnic on the grass."
  - long version (age 6): "We have a picnic on the grass with sandwiches and cold lemonade."
  - scene: The rabbit and the bear have a picnic on the grass: sandwiches and a jug of lemonade.
  - moves (in the scene): the bear, eating

BIRTHDAY
  - card and picture: A birthday cake with candles and a party balloon.
  - sentence: "Today is my birthday party!"
  - long version (age 6): "Today is my birthday and all my friends come to my party."
  - scene: The elephant's birthday party: cake with candles, balloons, the owl as a friend.
  - moves (in the scene): the balloons

BANANA
  - card and picture: One yellow banana, half peeled.
  - sentence: "The monkey eats a yellow banana."
  - long version (age 6): "The hungry monkey peels a yellow banana and eats it all up."
  - scene: A monkey peels a yellow banana and smiles.
  - moves (in the scene): the monkey's arm

WINDOW
  - card and picture: A window with a wooden frame and two curtains.
  - sentence: "I look out of the window at the rain."
  - long version (age 6): "I look out of the window and watch the rain fall."
  - scene: The penguin looks out of a window at rain falling outside.
  - moves (in the scene): the raindrops

GIRAFFE
  - card and picture: A tall friendly giraffe with spots.
  - sentence: "The giraffe has a very long neck."
  - long version (age 6): "The tall giraffe has a long neck to eat leaves from trees."
  - scene: A giraffe stretches its long neck to eat leaves from a tall tree.
  - moves (in the scene): the giraffe's head and neck
```
