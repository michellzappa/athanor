# Athanor

Generative sacred geometry. One figure is constructed compass-and-straightedge
style, held, then dissolved, and another begins. Three shells over one core:

| Target             | Platform | Product                                  |
| ------------------ | -------- | ---------------------------------------- |
| `AthanorSaver`     | macOS 14 | `Athanor.saver` screen saver bundle      |
| `AthanorTV`        | tvOS 17  | full-screen app, runs until you stop it  |
| `AthanorWallpaper` | iOS 17   | still generator, saves to Photos         |
| `AthanorWidget`    | iOS 17   | WidgetKit extension, embedded in the above |

## Build

XcodeGen owns `Athanor.xcodeproj`. Never hand-edit it; edit `project.yml` and
regenerate.

```bash
xcodegen generate
xcodebuild -project Athanor.xcodeproj -scheme AthanorSaver -configuration Release -derivedDataPath build build
xcodebuild -project Athanor.xcodeproj -scheme AthanorTV -configuration Release -sdk appletvsimulator -derivedDataPath build CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Athanor.xcodeproj -scheme AthanorWallpaper -configuration Release -sdk iphonesimulator -derivedDataPath build CODE_SIGNING_ALLOWED=NO build
```

`Scripts/install-saver.sh` builds and drops the saver into
`~/Library/Screen Savers`, killing `legacyScreenSaver` first because the host
process keeps the previous bundle mapped and will otherwise serve a stale copy.

## Layout

- `Shared/Core` — geometry, ink, timeline, settings. Core Graphics and
  Foundation only. No AppKit, no UIKit, no SwiftUI.
- `Shared/Figures` — one file per figure.
- `Shared/Hosts` — `AnimatedFigureView`, the UIKit host, behind
  `#if canImport(UIKit)`.
- `Saver`, `TV`, `Wallpaper`, `Widget` — per-platform shells, nothing else.
  Building `AthanorWallpaper` builds and embeds `AthanorWidget` with it.

- `t3code` — a T3 Code theme. Standalone Python that draws its own figures; it
  shares no code with `Shared/`. Run `python3 t3code/build.py` and commit
  `athanor.json` with it. The colours are in `t3code/palette.json`. One theme,
  dark and light: no colour variants.

The same `Shared/` directory is compiled into all three targets. That is
deliberate: no module boundary means no `public` annotations to maintain on a
codebase this size.

## Tempo

`Director.Tempo` holds the timings and says whether a figure drifts and whether
its tools show. The saver uses `.standard`, its preview `.preview`, the Apple TV
`.slow`. The compass leg needs `Stroke.pivot`, which `arc` and `circle` set; the
straightedge comes from any edge longer than 0.12. An arc passed to `add` as raw
points gets no compass unless you pass `pivot:`.

`shine` below 1 calms the ink for a large screen: less glow, softer bright inks,
and dots that are thinner and dimmer than the lines. Only `.slow` uses it.

## Daylight

`Sky` turns the sun's altitude into a ground colour. Only the Apple TV passes one
to `Director`; without it every scene keeps its palette's night ground. The ground
is computed per frame, but the ink is not: a figure is baked in either bright ink
(`plusLighter`) or `Palette.daylit` (`multiply`), settled at scene start from the
light halfway through its life. A mid-figure change would pass through a moment
where ink and ground match. A new palette needs an entry in `daylit`.

`Backdrop` spreads that one ground colour across the screen. A scene picks a
backdrop and a palette, never the same as the last. Ink polarity is judged from
`Sky.ground`, the colour at the figure, so a new backdrop must stay close to it
around sunset. `BackdropPainter` repaints every five seconds off the main thread
and frames only blit the result. The grain in `Backdrop.image` stops banding.
`Palette.day` is the colour a palette's ground takes in daylight.

`TV/ZonePlaces.swift` maps a time zone to its city's coordinates, so there is no
location prompt. `Scripts/make-zones.py` generates it from the tz database.

## The mirror

While the TV app is in front, `TV/Announcer.swift` offers `_athanor._tcp` on the
home network and sends a `Showing`, one JSON object to a line, at each new figure
and every ten seconds. `Mirror/AthanorMirror.swift` finds it, joins at the right
moment and draws the same figure. `Package.swift` exports that class together with
`Shared/Core` and `Shared/Figures`. Casa uses it for the virtual TV and pins a
commit in its `project.yml`.

- All that is random inside a figure must come from the `rng` that `build` gets.
  Anything else random or chosen has to travel in `Showing`.
- A change to how figures, ink or backdrops look reaches Casa only when its pin
  moves. Until then the two screens differ. An unknown figure leaves its screen dark.
- `Showing` is the wire format. Add fields as optionals, or older viewers go dark.
- A new top-level folder needs an entry in `exclude` in `Package.swift`.

## Adding a figure

1. Write `Shared/Figures/YourFigure.swift` exposing a `static let kind:
   FigureKind`.
2. Add it to `FigureCatalog.all`.

That is all. The macOS options sheet builds its checkbox list from the catalog,
grouped by `FigureCollection`, and the iOS picker reads the same list. Empty
collections are skipped, so `.solids` and `.curves` stay invisible until
something lands in them. `SettingsStore` turns a new figure on for anyone who had
every figure on when they last saved.

The blog post's player is a TypeScript port of these figures
(`app/components/athanor` in michellzappa.com). Port a new figure there too, with
the random draws in the same order.

## The widget

Two layers of settings, on purpose:

- **The app group** `group.com.centaur-labs.athanor` is the baseline. What you
  pick in the app is written to it and every widget follows, because
  `SettingsStore` on iOS reads `UserDefaults(suiteName:)` rather than
  `.standard`. The app calls `WidgetCenter.reloadAllTimelines()` after writing.
- **`ConfigurationIntent`** pins figure and ink for one widget over the top of
  that baseline, so two widgets on one screen can hold different figures. Unset
  means follow the app.

The group id keeps its `group.` prefix because Apple rejects any that does not
have one. It has to be registered to the signing team with **both**
`com.centaur-labs.athanor.wallpaper` and
`com.centaur-labs.athanor.wallpaper.widget` joined to it, or device builds fail
to provision. `SettingsStore` falls back to standard defaults when the suite
cannot be opened, so an unprovisioned build still runs rather than dying at
launch — the symptom is the widget quietly ignoring the app rather than a crash.

Both `.entitlements` files are generated by XcodeGen from `project.yml` and are
gitignored, same as the plists. Do not hand-edit them.

The seed is derived from the hour, not from `random()`, so the same hour always
draws the same figure however many times WidgetKit reloads the timeline. Without
that a reload mid-hour would swap the drawing under the user.

Entries carry only a `Recipe`, never an image. WidgetKit's memory budget is
tight and a timeline holds six entries, so the drawing happens once per rendered
view and is cached by seed and size in `WidgetInk`.

Lock Screen families (`accessoryCircular`, `accessoryRectangular`) render
monochrome and vibrant, so they get `ground: false` — the ink on transparency,
with `.widgetAccentable()` — and the system tints it. Passing them a composited
image with its own near-black ground gives a grey slab.

## Icons

`Scripts/make-icons.sh` regenerates every icon asset from `Shared/`, using the
same `DrawingBuilder` and `InkRenderer` the figures use. The mark is a Seed of
Life in the Gold Leaf palette: seven circles and a boundary, which is the most
complex figure that still reads at 40 points. Metatron's Cube does not.

Outputs, all committed:

- `Assets/icon-1024.png` — master, and the README image
- `Wallpaper/Assets.xcassets/AppIcon.appiconset`
- `TV/Assets.xcassets/App Icon & Top Shelf Image.brandassets` — layered for the
  tvOS parallax, plus both top shelf sizes

Ink weight is expressed as a multiplier on `InkRenderer`'s base width, which is
already proportional to the short edge, so one constant gives the same relative
line weight at every output size. Do not hand-edit anything under those asset
catalogs; change the generator and re-run it.

## Traps

- **The tvOS platform is not installed on every machine.** Compiling Swift for
  `appletvsimulator` works without it, but `actool` needs a tvOS simulator
  runtime to thin the asset catalog, and a device build needs the platform.
  Without either, `AthanorTV` fails at the asset catalog step while the other
  two targets stay green. Installing it is a multi-GB download, so that is the
  machine owner's call. CI covers this target.

- **Unit space is y-up.** Figures are authored in a y-up plane centred on the
  origin, sized to fit a circle of radius 1. AppKit gives you that; UIKit does
  not, so `AnimatedFigureView` flips the context before handing it to `Director`.
  Anything else drawing into a UIKit context must do the same.
- **Finished strokes are baked into a bitmap** by `InkRenderer` and only the
  in-progress stroke is re-rendered per frame. That is what keeps a 40,000-point
  figure at 30 fps on a 5K display. Anything that invalidates the bake (a resize)
  has to replay via `Director.replayCommitted()`.
- **The drift transform is applied at blit time**, not at commit time, so the
  baked bitmap stays valid while the figure rotates. Do not bake transformed
  geometry.
- **`ScreenSaverDefaults`, not `UserDefaults`**, inside the saver: the host
  process owns the preference domain. `SettingsStore` picks the right one via
  `#if canImport(ScreenSaver)`.
- **Everything is a polyline.** Circles, arcs and spirals are all sampled down to
  points so partial drawing is one code path. Do not add `CGPath`-based strokes.
- Swift language mode is 5, not 6. Strict concurrency would flag the shared
  singletons and buys nothing here.

## Not built yet

- **Sri Yantra.** Deliberately absent. A faithful one is a numerically solved
  construction (the nine triangles must meet at exact triple points), not a
  formula, and an approximation reads as wrong to anyone who knows the figure.
  `Yantra` is a generative stand-in built from exactly constructible layers.
- The `.solids` and `.curves` collections are declared and empty.
