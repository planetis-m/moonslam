# Architecture

The game is a value: one plain `World`, moved on 60 times a second by plain
procs. Pictures, sound and interface look at it and never touch it.

## Layers

    core <- game <- bots <- match
    core <- gfx, rig, sound
    game, gfx, rig, sound <- picture
    game, gfx, sound <- ui
    everything <- app

The arrow points at the one that imports. Never the other way; the compiler
doesn't mind, the next reader does.

- **core**: `kinds`, the names that rules and rig share; `stadium`, where its walls
  stand; `points`, `ticks`, `pools`, `chance` (the only dice), `screens`.
- **game**: the rules. Numbers in `defs`, words in `texts`, all state in `state`.
  `motion`, `combat`, `passives`, `spawn` and `sight` are what abilities are built
  from; `heroes/` has the abilities, `items` the items, `rules` every `case` from a
  kind to its proc, `step` the tick.
- **bots**: `look`, `mood`, `jobs`, `walk` and `hands` turn a `World` into the same
  `Input` that a player gives; `think` calls them. `brains/` knows each hero's tricks.
- **match**: seats, cards, score, the first match's lessons.
- **gfx**: the renderer. **rig**: bodies, from the name of a move to bones.
- **picture**: `seen` copies what the player may know, `draw` says who draws what,
  `heroes/` has the effects, `figures` and `poses` feed the rig, `director` and
  `cues` the sound.
- **sound**: `mixer`, `voices`, `music`, `output`.
- **ui**: `screen` draws a `Scene` and fills an `Answer`; `hud/`, `menu/`, `widgets`.
- **app**: `main` is the loop, `flow` the screens, `play` the match on them.
- **tools**: they make art or measure, see below.

## The World

`units` holds everything that can be hit, always in the same places: heroes, moon,
buildings, crab, props. `heroes` has what only heroes have, and each hero with a
memory an array of its own (`thump`, `moss`, ...). Shots, zones, waves, walls,
tracks and props come and go in pools.

A pool never grows; when it is full it counts what it `missed`, and a test wants
that to be 0. Keep a `Handle` to an entry, not its index, beyond the present call.
A new entry acts from the next tick on.

A place has a type that says how far it goes: `UnitId`, `HeroId`, `ShotId`, and
`MaybeUnit` where it may be `Nobody`. The compiler then needs no check at run time,
and a module with `staticContracts` doesn't build with one left. `asHero` and
`asUnit` check once where only the rules know.

`hits` and `events` last one tick: what landed, and what happened that others may
want to show.

## A tick

`match.decide` asks the bots, `match.stepMatch` runs `game/step`:

1. walls that are over end; the moon and the day move on
2. buffs that are over end, every unit's numbers, and each fourth tick who sees whom
3. heroes: keys, casts, attacks, feet
4. crab, crowding, props
5. shots and tracks, then waves and zones
6. the pools are swept

`settle` runs in between and carries out what the new hits cause, and what that
causes. Then `picture/seen` takes its copy.

## A frame

1. the window's events; a key stays pressed until a tick has seen it. Then `obey`
   does what the interface asked for in the last frame
2. as many ticks as are due, seldom more than one
3. camera, poses, effects, drawn between the last two ticks
4. the interface
5. the renderer sends it all off
6. sound

## Adding something

Begin with the name in its enum and let the compiler find the rest: each `case`
without the new kind is an error, and so is a table that is one short. What it can't
find is named below.

- **A hero**: `HeroKind` in `core/kinds`; numbers in `defs`, words in `texts`, state
  in `state` if it needs any; then a file in each of `game/heroes`, `bots/brains`,
  `picture/heroes`, `rig/heroes` and `tools/moves/heroes`, and a model in `art/`;
  run `tools/reduce`, then `tools/bake_models` for its picture on cardboard. Two
  things the compiler doesn't ask for: its name in `--hero=` of `app/options`, and its
  mark and three icons in `ui/drawings`. Both go by their order, which is `HeroKind`'s.
- **An ability**: a proc in `game/heroes/<hero>`, called from `rules.uses`. What it
  throws or lays down is a `ShotKind`, `WaveKind` or `ZoneKind`. A shot carries its
  slow, stun and throw itself and needs a branch only for more.
- **An item**: `ItemKind`, a row in `Items`, then `if Straw in w.heroes[h].has` in
  the proc of its moment, in `passives` or `items`. Its words are in `texts`, its icon
  in `ui/drawings`, in the order of `ItemKind`, and its card in `tools/cards.txt`.
- **An effect**: in `picture/heroes/<hero>`. Start it and forget it, or draw it anew
  each frame from `Seen`. `picture/effects` lists the ways.
- **A sound**: `SoundName`, a recipe in `tools/bake/recipes`, its loudness in
  `sound/specs`, its moment in `picture/cues`; run `tools/bake_sounds`.
  That needs the recordings in `art/sounds`, which aren't in the repository. Without
  them, `tools/replace_sound` puts a WAV file of yours in the place of a sound that is
  there.
- **A move**: `Move` in `rig/moves`, a script in `tools/moves/heroes/<hero>`; run
  `tools/bake_moves`, then `tools/check_moves`, which knows a T-pose when it sees one.
  `tools/turnaround` shows it from all sides.
- **A shape**: a model in `art/models`, which `tools/reduce` makes coarser, or code in
  `tools/models` that `tools/bake_models` turns into one in `art/baked`. The game
  builds only what follows the arena's numbers or is a mere grid for a shader.
- **A screen**: `Screen` in `core/screens`, its picture in `ui/screen`, the way there
  through `flow.enter`. A page over a screen is a `Page` in `ui/scene`. `STYLE.md` has
  the steps.

## Tools

Each says at its top what it takes. Build and run one from the repository's root:

```sh
nimony c -r -d:release --nimcache:nimcache/yardstick -p:../kit/src \
  tools/yardstick.nim 4000
```

Those that take pictures want `SDL_VIDEO_DRIVER=offscreen` before that.

| To | Use |
|---|---|
| make art | `reduce`, `bake_models`, `bake_moves`, `bake_shaders`, `bake_sounds`, `bake_pointers`, `comic`, `logo` |
| judge balance | `yardstick`: thousands of matches between bots |
| judge speed | `bench`; for the whole game `./moonslam --timing` |
| look at a fight, a night, the interface | `looks`, `nights`, `screens` |
| look at a move | `turnaround`, `check_moves` |
| see what a change did to the picture | `pictures`, before and after, then `pictures compare` |
| keep a build that later changes can't break | `sh tools/pack.sh` |
| release | push a tag such as `v1.0.0`; `.github/workflows/release.yml` does the rest |

## Tests

`sh tests/run.sh` builds and runs all of them, `sh tests/run.sh rules picture` those two.
What one says is in `nimcache/tests/<name>.log`.

| Test | Checks |
|---|---|
| `rules` | the rules, items and heroes, against numbers worked out by hand |
| `match` | hero select to result, the bots, whole matches between them |
| `rig` | every hero's clips, the moon, the crab |
| `picture` | what a match looks like, and that no secret shows |
| `gfx` | the renderer, drawn offscreen and read back |
| `ui` | what the screens answer, that text and cards fit |
| `sound` | the mixer, and what a player hears of a match |
| `app` | the whole program |

`app`, `gfx` and part of `picture` need Vulkan, or Metal on macOS.

## The renderer

Shapes, looks and paints stay on the graphics card. A frame sends a small record
for each figure, the bones and the effects; figures with the same shape and look go
in one draw. Shadows of sun and lamps come first, then who is where, for outlines
and for silhouettes behind walls, then the scene, its pen strokes and effects, the
corner view if it is open, and last the paper, the print and the interface. Holes
in the floor are real: a stencil opens it and the pit is drawn below.

Shaders are GLSL in `gfx/shaders`, a file for each look in `looks/`, and the effects'
in `picture/shaders`. What several share is in `gfx/shaders/parts`. After a change run
`tools/bake_shaders`, which needs `glslang` and `spirv-cross` and builds all of them into
`gfx/shaders/spv`, for Vulkan, and `gfx/shaders/msl`, for Metal on macOS.

## Leave these as they are

Each looks like something to improve. We looked too.

- **Records in fixed arrays, no refs.** As fast as columns, 20 times as fast as refs
  and closures, and copying a `World` is one assignment.
- **No inheritance.** Assigning a child to its parent compiles, and cuts it off
  without a word.
- **`case` in `rules`, not tables of procs.** A missing branch doesn't compile; a
  missing table entry does nothing, quietly.
- **`hurt` answers at once, consequences wait for `settle`.** The parachute must open
  inside the blow; all else would be recursion that nobody can follow.
- **An index beside `var World`.** `let h = w.heroes[i]` copies the whole hero, and a
  `var Hero` beside `var World` is refused.
- **`ticks` is a template.** Nimony builds and runs a program for each `const` that
  calls a proc.
- **The picture reads `Seen`, never `World`.** An enemy whom you haven't made out is
  blank there, so no effect can tell on them.
- **Moves are baked.** Solving them in the game cost three times as much and 3,300
  more lines.
- **No culling on the graphics card, no indirect draws.** There are few draws; the
  time goes into shading. Look there first.
- **Pipelines open on worker threads.** One after the other, a first start took
  8 seconds instead of 2.
- **Sounds are mixed from recordings by a tool.** The game only has to load them.
