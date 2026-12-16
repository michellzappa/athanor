# Athanor for T3 Code

A small figure draws itself in the top left corner of
[T3 Code](https://github.com/pingdotgg/t3code), where the logo sits. There are
twelve figures. Each takes about a minute to draw, stays for a minute and a half,
then fades. They run in three shuffled rounds, so the loop repeats after 96
minutes.

## Install

Paste this into a terminal:

```bash
mkdir -p ~/.t3/userdata/themes && curl -sL https://github.com/michellzappa/athanor/releases/download/t3code-1/athanor-t3code.zip -o /tmp/athanor-t3code.zip && unzip -o /tmp/athanor-t3code.zip -d ~/.t3/userdata/themes
```

Then pick Athanor in T3 Code under Settings, Appearance. Or
[download the zip](https://github.com/michellzappa/athanor/releases/download/t3code-1/athanor-t3code.zip)
and put its two files in `~/.t3/userdata/themes`.

It works in the desktop and web apps, not on mobile. The theme finds the logo by
its label, "T3 Code home", so a T3 Code update can break it. With reduce motion
turned on you get a still seed of life. Each theme also colours the focus rings,
because a T3 Code theme has to set at least one colour.

## Other colours

The folder also has the theme in each of the app's inks, and `collection/` has
files you can import as one card with a dot per colour. An imported theme cannot
have an image beside it, so there each colour animates a single figure.

## Change the figures

Edit `build.py` and run `python3 build.py`. It needs nothing beyond Python. Add
a line to `INKS` for a new colour.
The download is a GitHub release. After a change to `athanor.json` or
`athanor.png`, publish a new one and update the links above.
