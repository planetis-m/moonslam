# Moonslam

A three-against-three arena game in Nimony, on SDL3 and [kit](https://github.com/planetis-m/kit).
`README.md` says how to play and build, `ARCHITECTURE.md` where things are and
how to add some, `STYLE.md` how the interface looks.

## Build and test

- Release builds only, each with its own cache:
  `nimony c -d:release --nimcache:nimcache/<name> -p:../kit/src -o:moonslam moonslam.nim`
- Tests: `sh tests/run.sh`, or by name: `sh tests/run.sh rules picture`. A test
  passes when it exits 0 and prints `ok` last; a check that doesn't hold says
  its file and line. Pictures and the whole program need Vulkan.
- A program is `tests/t<name>.nim`, its checks are in `tests/<name>/`. Add to
  those before making a new program: each costs a build.
- Balance: `tools/yardstick`. 300 matches aren't enough to judge a hero; use
  thousands.
- Moves are scripts in `tools/moves`; run `tools/bake_moves` after a change.
- Models that come from code are in `tools/models`; run `tools/bake_models` after
  a change there, to the arena, or to a hero's body or its pose `Front`. Only a model
  from elsewhere needs `tools/reduce`.
  Never edit what a tool has made: clips, `art/models`, `art/cuts`, `art/baked`,
  cards, comic, `.spv`, sounds.

## Code

- Plain and data-oriented: one `World`, fixed pools, kinds with an exhaustive
  `case`, plain procs. No closures, getters, setters or custom destructors.
- The rules in `game/` know nothing of pictures or sound. The picture sees only
  what the player may see. The same seed plays the same match.
- `float32`; time in ticks. Nothing allocates during play.
- What most games would want belongs in kit, not here, even if only we use it
  today: look there first, and add it there.
- One type for one thing. No module-qualified names: rename what clashes. Short
  imports and exports. For the rest, kit's `docs/STYLE.md`.
- Calls without parentheses put the verb first: `simulate p.game, p.picture, dt`,
  not `p.game.simulate p.picture, dt`. But `list.len`.
- When the user gives a reason for a limit, a value, a special case or an order of
  steps, write the reason in a comment at that line. Don't comment what the code
  does, and don't make up a reason.
- Speed: measure first. Small gains stay if the code stays plain.
- No workarounds for Nimony. Write the natural code, mark it `# GAP: <what>,
  because <why>; <issue URL>`. Bugs go to `planetis-m/nimony-bugs-llms`, once
  the user agrees.

## Look

- One plain shape for a set of things. Variety comes from the pictures, which
  may step out of their frame, from colour, and from a small tilt.
- "Slightly" means the smallest change that shows. Don't overdo it.
- Heroes: no T-poses, no level arms. Elbows bend, both hands are the same size,
  hands hold what they carry, and it moves with them.
- Judge moves in motion, in the real game, at several frame rates. A still
  picture hides what shakes or stands still.

## Words

- Every sentence helps to play or build, or makes one smile. If neither, out.
- The game speaks short and dry: "Feeding the crab."

## Working here

- Commit, push and publish only when asked.
- Nothing about anyone's computer in files, commits or issues.
- `art/` belongs to the repo; its licences are in `art/CREDITS.md`.
