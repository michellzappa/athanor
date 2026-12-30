# Athanor for T3 Code

A small figure draws itself in the top left corner of
[T3 Code](https://github.com/pingdotgg/t3code), where the logo sits. There are
twelve figures. Each takes about a minute to draw, stays for a minute and a half,
then fades. They run in three shuffled rounds, so the loop repeats after 96
minutes.

## Install

[Download the shades](https://github.com/michellzappa/athanor/releases/download/t3code-2/athanor-t3code.zip)
and unzip them. In T3 Code, open Settings, Appearance, Create theme, and import
all the files at once. They become a single Athanor card with a dot for each
shade: Violet, Cobalt, Verdigris and Cinnabar. Each has a light and a dark mode,
and the symbol takes the shade's colour.

If you only want Violet, paste this into a terminal and pick Athanor under
Settings, Appearance:

```bash
mkdir -p ~/.t3/userdata/themes && curl -fsSL https://github.com/michellzappa/athanor/releases/download/t3code-2/athanor.json -o ~/.t3/userdata/themes/athanor.json
```

It works in the desktop and web apps, not on mobile. The theme finds the logo by
its label, "T3 Code home", so a T3 Code update can break it. With reduce motion
turned on you get a still seed of life.

## Older colours

The folder also has the theme in the app's own inks, dark only. Those need the
`.png` beside the `.json` in `~/.t3/userdata/themes`. The files in `collection/`
import as one card like the shades do, but each colour animates a single figure.

## Change it

Edit `build.py` and run `python3 build.py`. It needs nothing beyond Python. The
colours of the shades are in `palettes.json`; add an entry there for a new one.
Violet's dark side is T3 Code's own T3 Chat palette, and the other shades turn its
hues by a fixed angle, so the sidebar, canvas and selected row keep their
different tints. `lightBrightness` darkens the symbol until it reads on the light
sidebar.

The download is a GitHub release. After a change to `athanor.json` or `shades/`,
publish a new one and update the links above and in the Athanor post on
michellzappa.com.
