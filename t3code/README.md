# Athanor for T3 Code

A small figure draws itself in the top left corner of
[T3 Code](https://github.com/pingdotgg/t3code), where the logo sits. There are
twelve figures. Each takes about a minute to draw, stays for a minute and a half,
then fades. They run in three shuffled rounds, so the loop repeats after 96
minutes.

## Inks

Athanor keeps T3 Code's own dark colours with a gold figure. Bone, Gold Leaf,
Verdigris, Indigo and Ember take the app's inks: the window is tinted and the
figure is drawn in the same colour. All of them draw the same figures.

## Install

From this folder:

```bash
mkdir -p ~/.t3/userdata/themes
cp athanor*.json athanor*.png ~/.t3/userdata/themes/
```

Then pick one in T3 Code under Settings, Appearance.

It works in the desktop and web apps, not on mobile. The theme finds the logo by
its label, "T3 Code home", so a T3 Code update can break it. With reduce motion
turned on you get a still seed of life. Each theme also colours the focus rings,
because a T3 Code theme has to set at least one colour.

## One card with every colour

T3 Code can group themes into one card with a dot for each colour, but only
themes that you import. In Settings, Appearance, choose to import a theme and
select every file in `collection/`.

An imported theme cannot have an image beside it, so the animation sits inside
the file. There is room for one figure in each colour: the twelve-figure loop
stays with the copied themes above.

## Change the figures

Edit `build.py` and run `python3 build.py`. It needs nothing beyond Python. Add
a line to `INKS` for a new colour.
