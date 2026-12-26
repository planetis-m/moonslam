# The look of Moonslam's interface

The game is a comic drawn in ink: violet pen lines, hatched shadows, flat
colour. The interface is lettered onto the same page with the same tools.

- **Ink where something is said.** Words sit on a stroke of a wide brush.
- **Paper where something can be done.** What is ready to press is cream with
  ink on it: *Play*, a ready ability, a card.
- **Brass for the prize**: the best player, a first win with a hero, the moon of
  the logo. The comic may use it too.
- **The picture comes first.** In play the interface keeps to the top middle and
  the bottom left.

Colours, text sizes and times are in `ui/style.nim`; each screen has its own
places in its file.

## Colours

| Name | Means |
|---|---|
| Night | the ink behind words; a little of the picture shines through |
| Pen | words and icons on Paper |
| Paper | main text, and what can be pressed |
| Shade | second text, zeros, players who are out |
| Ours | our team; your shield |
| Theirs | the other team; danger |
| Brass | the prize |
| HealGreen | health coming back |
| Rest | what isn't ready yet |
| CardColors | the kind of a card: attack, guard, trick |

Text on the arena always has Night or Paper under it, or a Night outline as the
damage numbers do.

## Teams, by more than colour

| | Ours | Theirs |
|---|---|---|
| Place | left, or the upper half of the table | right, or the lower half |
| Windows left | discs, a lost one is struck out | diamonds, a lost one is a cross |
| Health bars | square ends | pointed ends |
| Arrows at the edge | a round face | a face on a diamond |

Your own bar is Paper and a little higher. A grey picture must still tell the
teams apart, and what is ready from what isn't.

## Letters

- Text is Instrument Sans, in sentence case. Capitals are for the logo, *WON*
  and *LOST*, the comic's sound words, the names of keys, and OUR and THEIR base.
- Numbers that stand alone are drawn, with `canvas.number`: digits with blunt
  ends, all in cells of one width, so that a countdown doesn't jump. Numbers in a
  sentence are plain text.
- In the logo and the verdicts an O is the moon.
- No text is smaller than `Tiny` in play or `Small` in menus. If a line doesn't
  fit, use fewer words, not smaller ones.
- Say it short and dry. News is one short sentence, a hint beside the hero a key
  and a few words.

Sizes are in `k` in play and in `u` in menus. Both follow the window, within
limits, so check small windows too.

## Shapes

- **Stroke**: behind one line of words, or as the one thing to press. Blunt where
  it lands, bristles where it lifts. No letter lies on the bristles.
- **Panel**: a box with a painted edge, for the table and tips. Never a panel in a
  panel.
- **Wash**: the ground of the menus, down the window's left side with bristles on
  the right. Hero select has a second one along the bottom.
- **Hatching**: pen lines falling to the right, over a face that can't be chosen.
  On small things it turns to grey; fade those instead.
- Discs are for abilities, items, the moon and faces in play. Only keycaps have
  rounded corners.
- **The pointer** is a Paper arrowhead in ink, with a small moon in its notch. Where
  a click attacks it is a ring, so that it hides nobody. No third one.
- **A set of things has one plain shape.** Variety comes from the pictures, from
  colour and from a small tilt.

**Cards** all have the same outline. The kind shows in the colour, and what the
card does in the picture, with a joke if there is one. Below are the name and at
most two lines. Figures may step out at the top and the sides.

**Portraits** in the menus lie in plain frames, each a little askew, like photos
put down by hand, with the head over the top edge. The chosen one stands upright.

**The comic** on *How it works* has a frame each for day, night and morning. In
each, something breaks out over the line. The interface writes the captions, so
that they stay sharp.

## Buttons

| State | Main button | Row | Ability | Card |
|---|---|---|---|---|
| Ready | Paper stroke, Pen text | Paper text | Paper disc, Pen icon | as drawn |
| Pointed at | grows to the right | a stroke is pulled under it | its text, after a moment | rises, grows, tilts |
| Pressed | shrinks a little | the same | the same | the same |
| Not yet | Rest, filling up | – | Rest, a wedge and the seconds | – |

There is one main button on a screen, and Enter presses it. Focus by keyboard
looks exactly like pointing with the mouse.

## Motion

- Things are pulled, stamped or dealt. They ease out, and nothing bounces.
- Most of it takes less than a fifth of a second. Only the logo's slam, the cards
  and the verdicts may take longer.
- At rest, only clocks and the moon's face on its track move.
- A stroke's `seed` belongs to its place and never changes, or its edge flickers.
- With `isCalm` everything appears in its last state, new motions too.

While the game loads, the moon comes down toward the gap in the logo: that is the
progress bar. Below it stands one line of `LoadingTexts`, about somebody in the
game and never about files. The slam opens the title.

## Adding a screen

1. Add a value to `Screen` in `core/screens.nim`, or to `Page` in `ui/scene.nim`
   for what lies over a screen.
2. What it shows goes into `Scene`, which `app/shown` fills. What the player can
   ask for there is an `AskKind`, which `obey` in `app/play` carries out.
3. Write its `draw` proc in `ui/menu` or `ui/hud`, from the parts in
   `ui/widgets.nim`, `ui/brush.nim` and `ui/canvas.nim`. A new button needs a
   `Wid`.
4. Call it in `ui/screen.nim`.
5. Look at it with `tools/screens`, at 1280x720 and 1920x1080, over a bright
   picture and a dark one.

Two see-through shapes that overlap show a seam: let them touch, or draw one.
Every pixel in a shape's box looks at all of its edges, so make a large area from
a rectangle with narrow shapes along its sides.

## Adding a picture

- **Icon**: a line in `ui/drawings.txt`, at the same place as its name in
  `Drawing`. Solid, in one colour, clear when small.
- **Card**: a scene and a frame in `tools/cards.txt`, named as in `ItemKind`.
- **Comic**: `tools/comic.txt`.
- **Pointer**: `tools/bake_pointers`.

`tools/comic` draws cards and comic with the game's own figures; its head explains
the language. Change the script, never the picture. Judge a pose by its
silhouette: one clear action, no arm the mirror of the other. Then look at the
picture as small as the game shows it.

## Never

- Glass panels, glows, soft shadows, gradients or hairlines.
- Anything important under a card's number.
- A percentage or a spinner.
- Two things equally loud.
