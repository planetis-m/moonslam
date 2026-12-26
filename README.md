<p align="center"><img src="docs/logo.png" alt="Moonslam" width="480"></p>

A three-against-three arena game in which the ball is the moon, and the moon
has opinions about that.

![Two teams around a crab in the middle of a stadium](docs/day.jpg)

*Two teams and one crab, who only came here to pull a rope.*

## Install

Linux on x86-64, with a Vulkan driver:

```sh
curl -fsSL https://github.com/planetis-m/moonslam/releases/latest/download/install.sh | sh
```

<!-- WINDOWS
Windows, in PowerShell:

```powershell
irm https://github.com/planetis-m/moonslam/releases/latest/download/install.ps1 | iex
```
-->

<!-- ARM, MACOS: the first command is also for Linux on ARM and Macs with Apple silicon -->

Then `moonslam`. Or take the archive from the
[releases](https://github.com/planetis-m/moonslam/releases), which has everything inside.

## How to play

![The comic: beat the crab, hit the moon, pick a card](docs/comic.jpg)

- **By day, beat the crab.** It then hauls the moon toward THEIR base, until they
  beat it back.
- **By night, hit the moon into THEIR base.** Three slams win. Your own base also
  counts, for them.
- **Every morning, pick one of three cards.** You keep it for the whole match. One
  of the eighteen drops pianos.

You and two bots play three others; there is no online play. The bots get better when
you win and gentler when you lose, and will not mention it.

| Key | |
|---|---|
| W A S D | walk |
| Mouse, left button | aim, attack |
| Q, right button | first ability; hold it to see where it goes |
| Space | leap, or whatever your hero does instead |
| E, R | the big one |
| 1 2 3 | take a card |
| Tab | who has done what |
| Escape | pause |

The settings have a second way to walk, with the mouse.

![Halley under the moon at night](docs/night.jpg)

*Night. The moon rolls at our base, and Halley is in the way.*

![Three cards to choose from](docs/cards.jpg)

*Morning. Nobody said it would be easy.*

## The heroes

| | |
|---|---|
| **Halley** | Surfs on comets, and on the moon if it holds still. |
| **Thump** | A walking drum. Every shockwave gets an encore, asked for or not. |
| **Moss** | A garden that walks, heals friends and grows enormous hedges. |
| **Digby** | The mole who dug too far. Takes you along. |
| **Khep** | A beetle with a ball: kicks it, rides it, ignites it. |
| **Laika** | First in orbit. Brings the satellites home, all at once. |
| **Nox** | Hunts in the dark. Makes it dark, if it isn't. |
| **Mira** | In two places at once. Drops the moon through the floor. |
| **Newt** | Professor of gravity. Every third hit, an apple. |

![Choosing a hero: Thump, large, above a row of nine faces](docs/heroes.jpg)

*Thump, sitting still for once.*

## Build and start

Needs [`nimony`](https://github.com/nim-lang/nimony) on PATH, the SDL3, SDL3_ttf and
SDL3_net development packages, and on Linux and Windows a Vulkan driver.

```sh
git clone https://github.com/planetis-m/kit
git clone https://github.com/planetis-m/moonslam
cd moonslam
nimony c -d:release -p:../kit/src -o:moonslam moonslam.nim
./moonslam
```

```sh
./moonslam --bots          # watch bots play; they don't mind
./moonslam --hero=thump    # be somebody else
./moonslam --quality=fast  # for a graphics card that would rather not
./moonslam --help          # the rest
```

![The moon hits the red base, and four heroes leave the ground](docs/slam.jpg)

*A slam. Everybody near it gets a short flight at no extra cost.*

## How it's made

In Nimony on SDL3's GPU interface, without an engine. The comic is posed by the game's
own models; no stunt doubles. To go on with it, start at
[`ARCHITECTURE.md`](ARCHITECTURE.md), which also has the tools and tests;
[`STYLE.md`](STYLE.md) is for the interface.

## Credits and licences

Moonslam is made by Antonis Geralis. The idea, names and models come from
[Matthew Berman](https://www.youtube.com/@matthew_berman)'s browser game MOONSLAM.
Music, sounds and font are credited in [`art/CREDITS.md`](art/CREDITS.md).
The code is MIT (`LICENSE`).
