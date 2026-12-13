"""Render the lakeside scene as an animated GIF for GitHub READMEs."""
import argparse
import os
from pathlib import Path

os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
os.environ.setdefault("SDL_AUDIODRIVER", "dummy")
os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")

import numpy as np
import pygame
from PIL import Image
from lakeside_seasons import CYCLE_LEN, H, W, DisplayPipeline, LakesideScene


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", default="assets/lakeside-seasons.gif")
    args = parser.parse_args()
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    pygame.init()
    scene = LakesideScene()
    surface = pygame.Surface((W * 2, H * 2))
    pipeline = DisplayPipeline(*surface.get_size())
    frames = []
    # 8 frames per second, retaining the original 28-second seasonal cycle.
    for i in range(int(CYCLE_LEN * 8)):
        pixels, _ = scene.render(i / 8)
        assert pixels.shape == (H, W, 3) and np.isfinite(pixels).all()
        pipeline.present(surface, pixels)
        rgb = pygame.surfarray.array3d(surface).transpose(1, 0, 2)
        frames.append(Image.fromarray(rgb))
    # One palette for every frame prevents color flicker between frames.
    samples = Image.new("RGB", (W * 2, H * 2 * 16))
    for j, frame in enumerate(frames[::14]):
        samples.paste(frame, (0, j * H * 2))
    palette = samples.quantize(colors=128)
    frames = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(output, save_all=True, append_images=frames[1:],
                   duration=[120, 130] * (len(frames) // 2), loop=0,
                   optimize=True, disposal=1)
    with Image.open(output) as gif:
        assert gif.n_frames == len(frames)
        duration = sum(gif.seek(i) or gif.info["duration"] for i in range(gif.n_frames))
        assert duration == int(CYCLE_LEN * 1000)
        print(f"Saved {output}: {gif.n_frames} frames, {gif.size}, {duration} ms, {output.stat().st_size:,} bytes")
    pygame.quit()


if __name__ == "__main__":
    main()
