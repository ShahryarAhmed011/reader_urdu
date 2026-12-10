# Reader home screen: Puppet theatre

Concept: a puppet theatre standing in a sunny meadow. Berry curtains and a gold crown frame
the window; a navy stage backdrop sits behind the cards. Footlights run along the stage lip.
Bunting strings run out from the theatre to a tree on each side. On phones the extra width shows
those trees, an owl in a party hat, a waving penguin, a snail and the sun. A rabbit peeks up from
the bush at the bottom left, and tablets can see it too.

Window: x 700, y 290, 1000 x 540, rounded rectangle with a 70 radius (bounding box in home.json).
Checked: every pixel inside the window is fully transparent in home_frame.svg. The background is
fully opaque. The rabbit is completely hidden at rest and its face shows at the top of its peek.

## Things I was unsure about
- Blink: I read "eyelids drawn over open eyes" as meaning the part should disappear to make a
  blink. So the background owl has closed eyes, and part_owl_eyes.svg draws the open eyes on top
  of them. Hiding the part shows the closed eyes for a moment. If the app works the other way
  round (the part is an eyelid that appears), I need to swap which eyes go in the background.
- Drift: the brief gives no meaning for period on drift parts. I set it to roughly the time one
  pass across the canvas takes (2400 / amount). Drift parts sit at y 116 to 250, which is above
  the window (it starts at y 290). They pass behind the theatre, so they never show between cards.
- "behind" parts: I assumed they are drawn over home_background.svg but under the cards and the
  frame. The rabbit relies on this, because it hides behind the bush in the frame.
- Peek: I assumed x/y is the resting (hidden) position and the part rises by `amount` from there.
- Pulse on the crown star: the star sits on the frame and stays well away from the window.
- I drew the parade animals (owl, penguin, rabbit, snail) in the same flat style with striped
  party hats, but I could not see the originals. Please check them against the existing art.
- Tree trunks use a navy tint because the palette has no brown.
- The theatre and its bushes run down to y 1080. Nothing important sits in the bottom 60 or
  top 60 units.
- On tablets the dial covers the bottom-right corner of the theatre and a small bush. Nothing
  important is there.
- dial.svg: the four white spots sit at -150, -100, -50 and 0 degrees, 132 from the centre,
  52 across. The pointer reaches radius 98 so that it never covers a number.
