<img src="Assets/icon-1024.png" alt="" width="140" align="right">

# Athanor

[![Build](https://github.com/michellzappa/athanor/actions/workflows/build.yml/badge.svg)](https://github.com/michellzappa/athanor/actions/workflows/build.yml)

Generative sacred geometry, in ink on black. A figure draws itself stroke by
stroke, as you would construct it by hand, rests, dissolves, and another one
begins.

A macOS screen saver, an Apple TV app, and an iPhone wallpaper generator, all
three built from one shared geometry core.

## Figures

Each is generated from a seed rather than replayed from a preset.
Ring counts, step numbers, petal counts, drawing order, palette and pacing all
come from the seed, so a figure you liked is not coming back exactly.

| Figure           | What varies                                                |
| ---------------- | ---------------------------------------------------------- |
| Flower of Life   | two or three rings, trimmed at the boundary or left whole   |
| Metatron's Cube  | orientation, and which of the 78 chords carry the emphasis  |
| Vesica Piscis    | the single classical construction, or a chain of three to six |
| Star polygons    | {n/k} for n up to 19, one to three steps layered            |
| Yantra           | gates, circle bands, lotus counts, and the star at the heart |
| Tree of Life     | the Kircher arrangement, with or without its cut circles    |
| Golden section   | depth of the subdivision, and which way the spiral turns    |
| Phyllotaxis      | seed count, and which Fibonacci arms get traced             |
| Fruit of Life    | orientation, and one rim or two                             |
| Rose window      | 8 to 16 roundels, their foils, the lights and the hub       |
| Star tiling      | which of three tilings, its scale, and the angle of the star |
| Celtic knot      | three to five points, with or without a ring, or a garland  |

Five inks, all of them near-black grounds: Bone, Gold Leaf, Verdigris, Indigo,
Ember.

## Requirements

macOS 14 or later to run the screen saver, macOS 15 with Xcode 16 or later to
build it. [XcodeGen](https://github.com/yonaskolb/XcodeGen) owns the Xcode
project, so `Athanor.xcodeproj` is generated and not checked in.

```bash
brew install xcodegen
```

## Install the screen saver

```bash
./Scripts/install-saver.sh
```

Then System Settings, Screen Saver, and scroll to the bottom of the grid, past
the built-in savers. Behind Options: which figures take a turn, pace, line
weight, glow, whether the construction lines show, and which ink.

## Apple TV

`AthanorTV` is an app you launch and leave running. Apple gives third parties no
way into the system screen saver on tvOS, so this is the closest thing. Select
or play/pause on the remote skips to the next figure.

It is the slow one. A figure takes about seven minutes to draw and rests for three.
You see the compass and the straightedge at work: a faint leg from the pivot to
the pen, or a line running out to the edges of the screen.

The screen follows the light outside. Nights are bright ink on near-black. By day
the ink is dark and every figure gets a new colour behind it, sometimes flat and
sometimes a gradient: a horizon, a glow that crosses the screen with the sun, heat
behind the drawing, or a slow drift of colours. The sun's height sets how bright
it is, so winter afternoons go amber early. The app works out where you are from
the time zone and never asks for your location.

While it is open, the Apple TV app tells your home network which figure it is
drawing, so another app can draw the same one. It sends the figure, the colours
and the city of your time zone, and accepts nothing back. The `AthanorMirror`
package in this repo finds the TV and draws along.

Getting it onto the box needs a paid developer account.

## iPhone

The widget is the surface worth having. A figure is drawn fresh every hour and
appears on the Home Screen, on the Lock Screen under the clock, and in StandBy
when the phone is charging on its side. Touch and hold a placed widget and
choose Edit Widget to pin it to one figure or one ink. Lock Screen widgets are
rendered on transparency so the system can tint them the way it tints
everything else there.

The app itself renders a figure at your device's exact pixel size and saves it
to Photos. iOS does not let an app set a wallpaper on your behalf, so the last
step is yours: Photos, share, Use as Wallpaper.

## T3 Code

A small version draws itself in the corner of T3 Code. See [t3code](t3code/).

## Adding a figure

Write one file exposing a `static let kind: FigureKind`, then add it to
`FigureCatalog.all`. Every options screen builds its list from that catalog, so
nothing else needs touching. [AGENTS.md](AGENTS.md) has the details, along with
the invariants worth knowing before you change the renderer.

Pull requests with new figures are welcome. The bar is that the construction be
real geometry rather than a lookalike: something you could follow with a compass
and get the same drawing.

## Licence

MIT. See [LICENSE](LICENSE).
