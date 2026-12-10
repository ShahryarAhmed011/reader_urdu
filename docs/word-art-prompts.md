# Word art prompts for Reader

Paste one prompt at a time into the design tool (or give it to an illustrator).
Each prompt is complete on its own. 55 words in 6 batches; cake, dog, ball, sun
and fish already have animated art in the app.

When a batch is done, download the .zip, unzip it into `docs/art/` (for example
`docs/art/cat.svg`) and tell me; I'll put it into the app.

## Batch 1 of 6: eat, jump, kite, moon, big, red, run, play, look, cat

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- eat: turns into: Letters made of a sandwich and fruit; a fork and spoon appear. Moving: bites appear in the letters and fill back in, crumbs fall.
- jump: turns into: Letters on springs. Moving: the letters jump one after another, a frog hops over them.
- kite: turns into: Diamond kite fabric; a string from the k; a bow tail from the e. Moving: the word sways in the wind, the bow tail flutters.
- moon: turns into: Pale silver-yellow with craters; a sleepy cap on the m. Moving: stars twinkle, the moon rocks sleepily, the cap's tassel swings.
- big: turns into: Letters puff up huge, like balloons. Moving: they swell even bigger and spring back, wobbling.
- red: turns into: Shiny red, with cherries and a strawberry. Moving: the cherries swing, a red ball bounces past.
- run: turns into: Running shoes grow under the letters. Moving: the legs run on the spot, dust puffs, speed lines.
- play: turns into: Toy blocks and a yo-yo. Moving: blocks stack up and tumble, the yo-yo spins.
- look: turns into: The two o's become big round eyes. Moving: the eyes look left and right and blink; a magnifying glass passes.
- cat: turns into: Orange tabby fur and stripes; ears pop up on the c; a tail curls out of the t. Moving: tail swishes, ears twitch, whiskers wiggle, a slow blink.
```

## Batch 2 of 6: hat, bed, box, cup, bus, pig, hen, tree, book, milk

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- hat: turns into: Striped party-hat fabric; pompoms pop onto the h and t. Moving: pompoms bounce, the letters bob.
- bed: turns into: A patchwork quilt; a pillow on the b; a teddy peeks out. Moving: "z z z" shapes float up, the quilt breathes slowly.
- box: turns into: Cardboard with a tape stripe; the flaps open. Moving: flaps flap; a spring surprise pops out and back.
- cup: turns into: Shiny mug letters; a handle on the p. Moving: steam curls rise, a little splash.
- bus: turns into: A yellow bus with a band of windows; wheels under the b and s. Moving: wheels turn, the bus bounces gently, a puff from the back.
- pig: turns into: Pink with soft spots; ears and a snout appear. Moving: curly tail spins, snout wiggles, ears flap.
- hen: turns into: White and brown feathers; a red comb on the h; a chick by the n. Moving: the hen pecks, the chick hops, a feather floats down.
- tree: turns into: Bark below, a leafy canopy on top; apples; a bird on the t. Moving: leaves sway, an apple bounces, the bird hops.
- book: turns into: Open pages (two-tone stripes); a ribbon bookmark on the k. Moving: a page turns, the bookmark flutters.
- milk: turns into: White milk in carton colours, cow spots. Moving: the milk sloshes, a drop splashes into a crown.
```

## Batch 3 of 6: frog, duck, star, rain, bird, happy, friend, because, little, water

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- frog: turns into: Green with spots, a pale belly band; big eyes pop up on the o. Moving: eyes blink, the tongue flicks at a fly, the letters hop.
- duck: turns into: Yellow feathers; an orange beak on the d; water below. Moving: bobs on the water, ripples, splash drops.
- star: turns into: Shining gold. Moving: sparkles twinkle at the tips, the letters pulse and gleam.
- rain: turns into: Grey-blue clouds sit on the letters. Moving: raindrops fall, puddles ripple, an umbrella pops open.
- bird: turns into: Soft feathers; a little bird with wings on the b. Moving: wings flap, the beak chirps open, a feather floats.
- happy: turns into: Rainbow colours, a smiley face in each round letter. Moving: faces blink and grin wider, confetti falls.
- friend: turns into: Little arms join the letters hand in hand. Moving: they swing their hands and give a squeeze.
- because: turns into: A thought bubble rises from the letters. Moving: a light bulb switches on ("aha!"), a question mark becomes an exclamation mark. (a word for an idea, not a thing: show the meaning with a little scene)
- little: turns into: Tiny, cute letters; a little mouse. Moving: the mouse scurries along the letters, which tiptoe.
- water: turns into: Clear blue water with waves. Moving: waves roll through the letters, drops drip and splash.
```

## Batch 4 of 6: green, yellow, funny, under, again, school, mother, father, always, animal

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- green: turns into: Made of leaves and grass. Moving: sprouts grow and wave, a ladybird walks along the top.
- yellow: turns into: Sunny lemon yellow; a duckling appears. Moving: the duckling waddles along the tops of the letters.
- funny: turns into: Clown polka dots; red noses on the u and n's. Moving: noses bounce, the letters wobble as if laughing.
- under: turns into: A little bridge over the letters. Moving: a kitten hides under the u and peeks out. (a word for an idea, not a thing: show the meaning with a little scene)
- again: turns into: Circle arrows around the letters. Moving: the arrows go round and round, the letters roll over and back. (a word for an idea, not a thing: show the meaning with a little scene)
- school: turns into: Red brick; a bell on top of the h; a pencil. Moving: the bell rings, the pencil writes a little squiggle.
- mother: turns into: Warm colours and a heart; a mother duck. Moving: ducklings follow the mother duck along the word.
- father: turns into: A father bear with a cub. Moving: the father bear lifts the cub high, the cub giggles.
- always: turns into: The sun on one side, the moon on the other. Moving: day and night swap over the word, again and again. (a word for an idea, not a thing: show the meaning with a little scene)
- animal: turns into: A different animal print on each letter (zebra, leopard, giraffe, tiger, cow, panda). Moving: little ears twitch, tails swish.
```

## Batch 5 of 6: garden, open, sleep, laugh, round, people, family, every, around, better

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- garden: turns into: Soil at the bottom; flowers grow out of the letters. Moving: flowers sway, a bee buzzes from flower to flower.
- open: turns into: The o becomes a little door (or a gift box). Moving: it swings open, sparkles spill out, it closes and opens again.
- sleep: turns into: Soft night blue with stars; a nightcap on the s. Moving: "z z z" shapes float, the letters breathe slowly.
- laugh: turns into: Letters with laughing faces. Moving: they shake with giggles, tears of joy.
- round: turns into: Made of balls and wheels. Moving: the round shapes roll and spin.
- people: turns into: Each letter becomes a different little person (a child, a grandma, a firefighter…). Moving: they wave hello one after another.
- family: turns into: A family of animals, big to small. Moving: they lean in for a hug and wave.
- every: turns into: Every letter a different colour and pattern. Moving: the colours pass from letter to letter, sparkling. (a word for an idea, not a thing: show the meaning with a little scene)
- around: turns into: A little train track runs round the word. Moving: the train chugs around the letters. (a word for an idea, not a thing: show the meaning with a little scene)
- better: turns into: A plaster on a droopy letter. Moving: the plaster pops off, the letters perk up with a thumbs-up and sparkles. (a word for an idea, not a thing: show the meaning with a little scene)
```

## Batch 6 of 6: light, night, thank, together, write

```
Make animated word art for a children's reading app called "Reader".

ABOUT THE APP
Reader teaches children aged 2 to 6 to read. A child drags letters into place to
build a word. When the word is finished, the plain letters turn into a drawing of
the word made of the thing it spells, and the drawing comes alive. For example:
- "cake": the letters are soft sponge cake with a cream layer across the middle and
  pink icing dripping over their tops; a striped candle stands on every letter and
  the flames flicker.
- "dog": the letters are golden fur with a red collar band; floppy ears sit on the
  "d"; a tail sticks out of the "g" and wags.
The child must still be able to read the word easily at all times.

ART STYLE
- Bright, flat, rounded and friendly, for preschool children. Big kind eyes and
  rosy cheeks wherever there are faces. Never scary.
- Flat shapes only: a lighter or darker shape for highlights and shadows is fine.
- Colours to use: red #E8452C, blue #2B6FD6, amber #F0A500, green #2E9E6B,
  purple #7B3FA0, magenta #B01479, lime #7CB342, navy #28346A, star yellow #F7C531,
  plus the natural colours of the thing (fur, wood, leaves…). Background is
  transparent (the app's paper is #FBFAF6).

LAYOUT (follow exactly, so the drawing lines up with the letters in the app)
- The word in lowercase, in the font Fredoka Bold (Google Fonts), at 300 px.
- 15 px gap between letters. Thin letters (i, j, l, t, f) take up at least 135 px
  of width each, with the letter centred in that space.
- Canvas: 480 px tall. Width = the word's width + 80 px (40 px empty on each side).
- The letters sit in the bottom 300 px (the top of the letter line is at y = 180).
  The top 180 px is room for things that stand on the letters: ears, candles,
  leaves, steam.
- Use the real letter shapes of Fredoka Bold (convert the text to outlines) and
  draw the art on and inside those shapes. Do not leave any live text.

HOW EACH SVG IS BUILT
- <svg> with viewBox="0 0 [width] 480" and width/height set to the same numbers.
- <g id="letters">: the letter art, one <g class="letter"> per letter.
- <g id="decor">: decorations that stay still.
- <g id="mover">: every part that moves. Each moving part is its own <g> with a
  class that names its motion (for example class="tail", class="flame",
  class="steam") and, in its style attribute, the point it turns around:
  style="transform-origin: 552px 290px" (in px, in the SVG's own units).

ANIMATION (inside each SVG file)
- One <style> element inside the <svg>, with CSS @keyframes for each class.
- Use only transform (translate, rotate, scale) and opacity in the keyframes.
- Every animation loops forever (animation-iteration-count: infinite), 0.5 to 3
  seconds long, and joins up smoothly (the last frame flows into the first).
  "alternate" direction is fine. Use animation-delay so similar parts (several
  flames, several bubbles) don't all move together.
- Lively but gentle: tails swish, wheels turn, steam rises, eyes blink, things
  bounce. The letters themselves stay readable.
- Add @media (prefers-reduced-motion: reduce) { * { animation: none !important } }.

NOT ALLOWED
No <text>, no images or photos, no filters (blur, glow, drop shadow), no masks, no
JavaScript, no links to outside files or fonts. Each file under 150 KB.
Original artwork only: do not copy or imitate any existing app (for example
Endless Reader) or any existing characters.

FILES TO GIVE ME (downloadable)
- One file per word, named after the word: cat.svg, hat.svg, … Each file must open
  in a web browser on its own and animate there.
- One .zip with all the files of this batch.
- A preview page showing all the words of the batch animating side by side.

WORDS FOR THIS BATCH ("turns into" is what the letters become; "moving" is what
loops. Better ideas are welcome)
- light: turns into: Glowing warm yellow; the i becomes a light bulb. Moving: the bulb glows brighter and softer, rays shimmer.
- night: turns into: Dark blue letters with stars and a crescent moon. Moving: an owl blinks on the n, stars twinkle.
- thank: turns into: A heart and a bow. Moving: the letters bow, a heart floats up. (a word for an idea, not a thing: show the meaning with a little scene)
- together: turns into: The letters become puzzle pieces. Moving: they click together and cheer. (a word for an idea, not a thing: show the meaning with a little scene)
- write: turns into: A pencil appears. Moving: the pencil draws the word in a bright line, then flourishes.
```
