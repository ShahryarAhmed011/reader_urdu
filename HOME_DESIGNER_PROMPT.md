You are the designer for "Reader", a first words and numbers game for children aged 2 to 5.
You designed its characters, word cards, faces and number art. Now design a new animated
home screen. Everything you need is in this message; you have no access to the project.

WHAT THE HOME SCREEN IS
The home screen is where a child picks what to play. Word and number cards stand edge to edge
around a turning drum: the centre card faces the child, the cards beside it curve away. The
child spins the drum by dragging, and taps a card to play it. The app draws the cards and the
drum itself. Your job is the scene around them: a frame with a window that the cards are seen
through, a background, and small parts that move gently so the screen feels alive.

The current home screen is a red parade wagon with a window. It looks wrong, especially on
phones, where the screen is so wide and short that the wagon's wheels get cut off. Replace it
with a new design.

WHO IT IS FOR
Children aged 2 to 5, mostly playing alone on a phone or tablet held sideways. The scene must
be warm, safe and inviting, and must never compete with the cards: the cards are the most
important thing on the screen. Bold simple shapes, no clutter, no text or letters in the art
(the app draws all text), nothing scary.

PICK ONE CONCEPT
Choose the one you can make best, or propose your own of the same kind:
1. A puppet theatre or stage: curtains frame the window, bunting above, footlights below.
2. A treehouse: the cards are seen through a big round opening in the trunk, with leaves,
   a swinging rope and birds.
3. A hot-air balloon basket or a parade float: the cards ride along inside it.
Whatever you choose must look complete and balanced at both screen shapes described below.

STYLE (match what you already made)
- Flat filled shapes, no outlines, rounded forms, the same level of detail as the eight parade
  animals.
- Palette: #E8452C #2B6FD6 #F0A500 #2E9E6B #7B3FA0 #B01479 #7CB342 #28346A #F7C531, plus white,
  #1D2433 for pupils and shadows, and soft tints of these. The cards are white with coloured
  borders, so the area right around the window should be calm and mid-toned so they stand out.
- You may include the parade animals (bear, elephant, fox, owl, penguin, rabbit, snail,
  turtle, each with a striped party hat) peeking in, waving or sitting on the frame, drawn as
  you drew them before.
- Everything must be your own original design. Do not copy or closely imitate the characters,
  creatures, logos, menus or screen layouts of any existing app, show or book.

CANVAS AND SCREEN SHAPES
- Design on a canvas of 2400 x 1080. That is the shape of a wide phone held sideways.
- A tablet shows only the middle 1440 x 1080 of it (x from 480 to 1920). Everything that
  matters, including the whole window, must sit inside that middle part. The parts outside it
  (x 0 to 480 and 1920 to 2400) only appear on phones: fill them with scenery that extends the
  design naturally, never with anything a tablet user would miss.
- On very wide or very tall screens the app scales the canvas to cover the screen and crops
  the edges, so keep a margin of about 60 units at the top and bottom free of important detail.

THE WINDOW
- The frame must have one window, a fully transparent hole, where the cards are seen.
- Size: at least 1000 wide and 520 high, centred horizontally on the canvas (x 1200 is its
  centre), sitting between y 200 and y 900. A rectangle with rounded corners, an oval or an
  arch are all fine.
- The cards are about 330 x 406 at the centre and shrink to the sides, so the window must be
  tallest in the middle.
- Behind the window the app shows your background through the gaps between cards, so the
  background there should be simple and fairly dark or mid-toned (the cards are white).

AREAS THE APP DRAWS ON TOP (keep them free of important detail)
- A strip along the top of the screen, about 100 high: the alphabet a to z, used to jump to
  words.
- The top-left corner, about 130 x 130: a round grown-ups button.
- The bottom-right corner, about 300 x 300: the level dial (a round knob with 4 positions:
  levels 1, 2, numbers, and one spare). On phones these sit at the very corners of the screen;
  on tablets they sit at the corners of the middle 1440 x 1080.
You may also redesign the level dial to match your concept (see deliverables), but keep it a
round knob with a pointer that turns.

ANIMATION
The app animates separate parts of your design. You do not make animation files: you draw each
moving part as its own SVG and describe how it should move in a manifest. The app can do these
motions:
- sway:   rotates back and forth about a pivot point. amount = degrees each way.
- spin:   rotates continuously about a pivot point. amount = degrees per second.
- bob:    moves up and down. amount = units each way.
- pulse:  grows and shrinks. amount = percent each way.
- drift:  moves slowly left to right across the whole canvas and wraps round (clouds, birds).
          amount = units per second.
- blink:  hides the part for a moment every period (for eyelids drawn over open eyes).
- peek:   slides up from behind the frame, holds, and slides back down, once every period
          (an animal popping up). amount = how far it rises, in units.
Each part also has a period (seconds for one cycle) and a delay (seconds before it starts), so
parts do not all move in step.
Aim for 6 to 12 moving parts. Movement should be slow and gentle at the edges of the screen,
never fast or flashing, and never on top of the window.

DELIVERABLES (folder: home/)
SVG rules: viewBox and width/height set; flat filled shapes only (path, rect, circle, ellipse,
polygon, groups; round-capped strokes are fine); no <text>, filters, masks, clip paths,
embedded images or CSS styles; lower-case file names exactly as written.

1. home_background.svg  2400 x 1080. Everything behind the cards: sky, wall, distant scenery.
                        No transparency; it fills the whole canvas.
2. home_frame.svg       2400 x 1080. Everything in front of the cards, with the window as a
                        transparent hole. Transparent wherever the background should show.
3. part_<name>.svg      One file per moving part, sized to the part itself (not the full
                        canvas), for example part_flag_left.svg or part_owl_peek.svg.
                        Use a transparent background.
4. dial.svg and dial_pointer.svg (optional), 400 x 400 each, if you redesign the level dial.
   The pointer turns about the centre (200, 200) and points right (3 o'clock) at rest. Leave
   four round spots on the dial for the numbers, at -150, -100, -50 and 0 degrees (0 is
   3 o'clock, negative is anticlockwise), 132 units from the centre, each about 52 across.
5. home.json, the manifest, exactly in this shape:
   {
     "canvas": [2400, 1080],
     "window": [x, y, width, height],
     "parts": [
       {
         "file": "part_flag_left.svg",
         "x": 610, "y": 140,              // top-left of the part on the canvas
         "layer": "front",                // "behind" = behind the cards, "front" = over the frame
         "pivot": [30, 0],                // inside the part, for sway / spin / pulse
         "motion": "sway",
         "amount": 6,
         "period": 2.4,
         "delay": 0.3
       }
     ]
   }
   "window" is the window's bounding box on the canvas. The // notes above only explain the
   fields: the real file must be plain JSON with no comments.
6. home_preview_phone.svg (2400 x 1080) and home_preview_tablet.svg (1440 x 1080): the whole
   scene put together, with the window filled by three plain white card shapes (the centre one
   330 x 406) and the alphabet strip, grown-ups button and dial drawn as simple grey shapes in
   their areas, so the layout can be reviewed.

BEFORE YOU DELIVER
- Check every SVG renders and is not blank, and that home_frame.svg's window is truly
  transparent.
- Check the tablet preview: nothing important is cut off, and the window is complete.
- Check that the cards, not the scene, are the first thing your eye goes to.
- Write manifest.json listing every file, and list anything you were unsure about in plain
  sentences.
- If you cannot hand over files, output each file as its path on one line followed by its
  complete source in a code block.
