# Lakeside Four Seasons

A procedural lakeside scene with a willow swing, changing seasons, rippling water, falling petals, and winter snow.

<p align="center">
  <img src="assets/lakeside-seasons.gif" alt="Animated lakeside willow swing transitioning through spring, summer, autumn, and winter" width="768">
</p>

The animation plays directly in this README. The interactive Python version includes three display modes, season controls, and screenshots.

## Run locally

Use Python 3.12, then run these commands from the repository folder:

```sh
python -m pip install -r requirements.txt
python lakeside_seasons.py
```

| Key | Action |
| --- | --- |
| Space | Pause / resume |
| 1 / 2 / 3 / 4 | Spring / summer / autumn / winter |
| Left / right | Scrub time |
| Up / down | Change speed |
| M | Cycle dot-matrix, CRT-scan, and soft-pixel modes |
| H | Toggle HUD |
| F / F11 | Toggle fullscreen |
| S | Save a screenshot |
| Esc / Q | Quit |

## Regenerate the README animation

```sh
python export_gif.py
```

This exports the original 28-second seasonal cycle to `assets/lakeside-seasons.gif` at 384 × 256 and 8 frames per second. GitHub displays the GIF; interactive controls are available when running the Python program locally.

To render four still previews:

```sh
python lakeside_seasons.py --render-preview previews
```
