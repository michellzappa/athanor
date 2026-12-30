# Athanor for T3 Code

A small figure draws itself in the top left corner of
[T3 Code](https://github.com/pingdotgg/t3code), where the logo sits. There are
twelve figures. Each takes about a minute to draw, stays for a minute and a half,
then fades. They run in three shuffled rounds, so the loop repeats after 96
minutes.

The dark mode is T3 Code's own T3 Chat palette with a gold mark. The light mode is
parchment and aubergine, with the gold a little deeper.

## Install

[Download athanor.json](https://github.com/michellzappa/athanor/releases/download/t3code-4/athanor.json).
In T3 Code, open Settings, Appearance, Create theme, and import it. Or paste this
into a terminal and pick Athanor under Settings, Appearance:

```bash
mkdir -p ~/.t3/userdata/themes && curl -fsSL https://github.com/michellzappa/athanor/releases/download/t3code-4/athanor.json -o ~/.t3/userdata/themes/athanor.json
```

It works in the desktop and web apps, not on mobile. The theme finds the logo by
its label, "T3 Code home", so a T3 Code update can break it. With reduce motion
turned on you get a still seed of life.

## Change it

Edit `build.py` and run `python3 build.py`. It needs nothing beyond Python. The
colours are in `palette.json`. `lightFilter` deepens the gold for the light sidebar.

The download is a GitHub release. After a change to `athanor.json`, publish a new
one and update the links above and in the Athanor post on michellzappa.com.
