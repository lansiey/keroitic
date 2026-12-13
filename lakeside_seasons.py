"""
Four-Season Lakeside & Willow Swing — Procedural Dot-Matrix / ASCII Art
Built from scratch with NumPy + Pygame.

Controls:
  Space        Pause / Resume
  1 / 2 / 3 / 4 Jump to Spring / Summer / Autumn / Winter
  Left / Right Scrub time backward / forward
  Up / Down    Adjust season speed
  M            Cycle render mode (Dot-Matrix / Soft Pixel / CRT Scan)
  H            Toggle compact HUD
  F / F11      Toggle fullscreen
  S            Save screenshot PNG
  Esc / Q      Quit
"""

from __future__ import annotations

import argparse
import math
import os
import sys
import time
from dataclasses import dataclass

import numpy as np
import pygame

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
W, H = 192, 128          # Internal procedural canvas resolution
SCALE = 6                # Default window scale -> 1152 x 768
FPS_TARGET = 30
SEASON_LEN = 7.0         # Seconds per season (28s full 4-season cycle)
CYCLE_LEN = SEASON_LEN * 4.0
TAU = math.tau

SEASON_NAMES = ("SPRING", "SUMMER", "AUTUMN", "WINTER")
SEASON_LABELS_VI = ("Xuân", "Hạ", "Thu", "Đông")

# Precomputed coordinate grids
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)

# 4x4 Bayer ordered dithering matrix normalized to [-0.5, 0.5]
_BAYER_4 = (
    np.array(
        [
            [0, 8, 2, 10],
            [12, 4, 14, 6],
            [3, 11, 1, 9],
            [15, 7, 13, 5],
        ],
        dtype=np.float32,
    )
    / 16.0
    - 0.5
)
BAYER = np.tile(_BAYER_4, (H // 4 + 1, W // 4 + 1))[:H, :W]


# ---------------------------------------------------------------------------
# Math & Noise Helpers
# ---------------------------------------------------------------------------
def smoothstep(edge0: float, edge1: float, x):
    t = np.clip((x - edge0) / (edge1 - edge0 + 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def hash2(ix: np.ndarray, iy: np.ndarray) -> np.ndarray:
    n = (ix.astype(np.int32) * 374761393 + iy.astype(np.int32) * 668265263) & 0x7FFFFFFF
    n = (n ^ (n >> 13)) * 1274126177
    n = (n ^ (n >> 16)) & 0x7FFFFFFF
    return (n.astype(np.float32) / 2147483647.0)


def value_noise(x: np.ndarray, y: np.ndarray) -> np.ndarray:
    ix = np.floor(x).astype(np.int32)
    iy = np.floor(y).astype(np.int32)
    fx = x - ix
    fy = y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = hash2(ix, iy)
    b = hash2(ix + 1, iy)
    c = hash2(ix, iy + 1)
    d = hash2(ix + 1, iy + 1)
    return (a * (1.0 - ux) + b * ux) * (1.0 - uy) + (c * (1.0 - ux) + d * ux) * uy


def fbm2(x: np.ndarray, y: np.ndarray, octaves: int = 3) -> np.ndarray:
    total = np.zeros_like(x, dtype=np.float32)
    amp = 0.5
    freq = 1.0
    norm = 0.0
    for _ in range(octaves):
        total += value_noise(x * freq, y * freq) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.03
    return total / norm


def cubic_bezier(p0, p1, p2, p3, t: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    u = 1.0 - t
    x = u**3 * p0[0] + 3 * u**2 * t * p1[0] + 3 * u * t**2 * p2[0] + t**3 * p3[0]
    y = u**3 * p0[1] + 3 * u**2 * t * p1[1] + 3 * u * t**2 * p2[1] + t**3 * p3[1]
    return x.astype(np.float32), y.astype(np.float32)


def dist_to_polyline(px: np.ndarray, py: np.ndarray, r_start: float, r_end: float) -> np.ndarray:
    """Return signed coverage [0..1] for a tapered curve across the (H, W) grid."""
    n = len(px)
    radii = np.linspace(r_start, r_end, n, dtype=np.float32)
    min_ratio = np.full((H, W), 999.0, dtype=np.float32)
    for i in range(n - 1):
        ax, ay, ra = px[i], py[i], radii[i]
        bx, by, rb = px[i + 1], py[i + 1], radii[i + 1]
        dx = bx - ax
        dy = by - ay
        seg_len2 = dx * dx + dy * dy + 1e-6
        proj = np.clip(((XX - ax) * dx + (YY - ay) * dy) / seg_len2, 0.0, 1.0)
        cx = ax + proj * dx
        cy = ay + proj * dy
        rr = ra + proj * (rb - ra)
        d = np.hypot(XX - cx, YY - cy) / (rr + 1e-5)
        min_ratio = np.minimum(min_ratio, d)
    return min_ratio


# ---------------------------------------------------------------------------
# Seasonal Palettes (RGB in [0..1])
# Order: 0=Spring, 1=Summer, 2=Autumn, 3=Winter
# ---------------------------------------------------------------------------
PALETTES = {
    "sky_top": np.array(
        [
            [0.28, 0.54, 0.78],  # Spring
            [0.14, 0.40, 0.72],  # Summer
            [0.24, 0.28, 0.48],  # Autumn
            [0.28, 0.36, 0.48],  # Winter
        ],
        dtype=np.float32,
    ),
    "sky_mid": np.array(
        [
            [0.54, 0.74, 0.84],
            [0.34, 0.64, 0.80],
            [0.72, 0.44, 0.30],
            [0.50, 0.58, 0.68],
        ],
        dtype=np.float32,
    ),
    "sky_hor": np.array(
        [
            [0.84, 0.82, 0.74],
            [0.76, 0.85, 0.78],
            [0.92, 0.66, 0.38],
            [0.74, 0.78, 0.84],
        ],
        dtype=np.float32,
    ),
    "sun": np.array(
        [
            [1.00, 0.95, 0.80],
            [1.00, 0.96, 0.78],
            [1.00, 0.82, 0.46],
            [0.92, 0.95, 1.00],
        ],
        dtype=np.float32,
    ),
    "cloud": np.array(
        [
            [0.98, 0.96, 0.94],
            [0.96, 0.98, 0.99],
            [0.98, 0.78, 0.58],
            [0.84, 0.88, 0.93],
        ],
        dtype=np.float32,
    ),
    "hill_far": np.array(
        [
            [0.46, 0.62, 0.64],
            [0.28, 0.50, 0.56],
            [0.46, 0.36, 0.44],
            [0.54, 0.60, 0.68],
        ],
        dtype=np.float32,
    ),
    "trees_far": np.array(
        [
            [0.24, 0.44, 0.36],
            [0.14, 0.36, 0.28],
            [0.44, 0.24, 0.22],
            [0.34, 0.40, 0.48],
        ],
        dtype=np.float32,
    ),
    "water_far": np.array(
        [
            [0.48, 0.72, 0.80],
            [0.26, 0.62, 0.76],
            [0.64, 0.48, 0.46],
            [0.52, 0.60, 0.70],
        ],
        dtype=np.float32,
    ),
    "water_near": np.array(
        [
            [0.20, 0.46, 0.56],
            [0.10, 0.36, 0.52],
            [0.24, 0.24, 0.36],
            [0.26, 0.34, 0.46],
        ],
        dtype=np.float32,
    ),
    "grass_lit": np.array(
        [
            [0.46, 0.74, 0.34],
            [0.34, 0.66, 0.24],
            [0.64, 0.48, 0.20],
            [0.84, 0.89, 0.94],
        ],
        dtype=np.float32,
    ),
    "grass_shade": np.array(
        [
            [0.18, 0.36, 0.20],
            [0.10, 0.28, 0.14],
            [0.26, 0.20, 0.12],
            [0.52, 0.60, 0.70],
        ],
        dtype=np.float32,
    ),
    "foliage_dark": np.array(
        [
            [0.16, 0.38, 0.20],
            [0.08, 0.28, 0.12],
            [0.46, 0.16, 0.08],
            [0.38, 0.44, 0.52],
        ],
        dtype=np.float32,
    ),
    "foliage_mid": np.array(
        [
            [0.36, 0.66, 0.30],
            [0.22, 0.54, 0.18],
            [0.80, 0.36, 0.10],
            [0.62, 0.70, 0.78],
        ],
        dtype=np.float32,
    ),
    "foliage_lit": np.array(
        [
            [0.72, 0.88, 0.48],
            [0.58, 0.84, 0.32],
            [0.98, 0.72, 0.22],
            [0.88, 0.93, 0.98],
        ],
        dtype=np.float32,
    ),
    "blossom": np.array(
        [
            [0.99, 0.76, 0.84],  # Spring cherry blossoms
            [0.86, 0.96, 0.54],  # Summer sun tips
            [0.98, 0.50, 0.14],  # Autumn bright maple/willow
            [0.92, 0.96, 1.00],  # Winter frost
        ],
        dtype=np.float32,
    ),
    "beam": np.array(
        [
            [0.98, 0.95, 0.78],
            [0.96, 0.96, 0.72],
            [1.00, 0.78, 0.42],
            [0.78, 0.86, 0.96],
        ],
        dtype=np.float32,
    ),
}


def season_weights(t: float) -> np.ndarray:
    """Smooth blending weights across the 4 seasons with clear dwell periods."""
    pos = (t % CYCLE_LEN) / SEASON_LEN
    idx = int(math.floor(pos)) % 4
    frac = pos - math.floor(pos)
    # Dwell 65% in the season, transition smoothly over the final 35%
    blend = float(smoothstep(0.62, 1.0, frac))
    w = np.zeros(4, dtype=np.float32)
    w[idx] = 1.0 - blend
    w[(idx + 1) % 4] = blend
    return w


def mix_pal(name: str, w: np.ndarray) -> np.ndarray:
    return (PALETTES[name] * w[:, None]).sum(axis=0)


# ---------------------------------------------------------------------------
# Particle & Dynamic Element Structures
# ---------------------------------------------------------------------------
@dataclass
class Ripple:
    x: float
    y: float
    t0: float
    max_r: float = 11.0
    duration: float = 1.8


# ---------------------------------------------------------------------------
# Scene Geometry & Renderer
# ---------------------------------------------------------------------------
class LakesideScene:
    def __init__(self, seed: int = 42):
        self.rng = np.random.default_rng(seed)

        # Horizon & Shoreline curves
        self.y_horizon = 58.0
        x_arr = np.arange(W, dtype=np.float32)

        # Distant hills & far treeline silhouette
        self.hill_y = (
            self.y_horizon
            - 5.5
            - 3.8 * np.sin(x_arr * 0.032 + 0.6)
            - 2.2 * np.sin(x_arr * 0.075 - 1.1)
        )
        far_noise = value_noise(x_arr * 0.18, np.full_like(x_arr, 3.7))
        self.far_tree_y = (
            self.y_horizon
            - 1.5
            - 3.2 * far_noise
            - 2.4 * np.sin(x_arr * 0.055 + 2.1) ** 2
        )

        # Curved foreground grassy bank: lower on the left (open lake), higher on right (willow bank)
        self.shore_y = (
            96.0
            + 7.0 * np.cos((x_arr / W) * math.pi * 1.15)
            - 10.5 * smoothstep(105.0, 178.0, x_arr)
            + 1.6 * np.sin(x_arr * 0.11)
        )
        self.is_meadow = YY >= self.shore_y[None, :]
        self.is_water = (YY >= self.y_horizon) & (~self.is_meadow)

        # Precompute static noise textures for speed
        self.grass_tex = fbm2(XX * 0.24, YY * 0.42, octaves=3)
        self.leaf_litter_noise = fbm2(XX * 0.35 + 11.0, YY * 0.55 + 4.0, octaves=2)
        self.bark_tex = fbm2(XX * 0.55, YY * 0.14, octaves=3)
        self.cloud_base_x = XX * 0.042
        self.cloud_base_y = YY * 0.11

        # Build the weeping willow trunk, boughs, twigs, and hanging frond anchors
        self._build_willow()

        # Swing anchor points on the overhanging main bough
        self.rope_xs = (78.0, 102.0)
        self.rope_top_ys = (self._bough_y(78.0), self._bough_y(102.0))
        self.seat_rest_y = 85.0

        # Falling leaves / petals pool (deterministic cyclical trajectories)
        self.n_drops = 44
        self.drop_x0 = self.rng.uniform(22.0, 168.0, self.n_drops).astype(np.float32)
        self.drop_y0 = self.rng.uniform(14.0, 48.0, self.n_drops).astype(np.float32)
        self.drop_y1 = self.rng.uniform(66.0, 122.0, self.n_drops).astype(np.float32)
        self.drop_t0 = self.rng.uniform(0.0, 9.0, self.n_drops).astype(np.float32)
        self.drop_dur = self.rng.uniform(3.8, 6.4, self.n_drops).astype(np.float32)
        self.drop_amp = self.rng.uniform(4.5, 11.0, self.n_drops).astype(np.float32)
        self.drop_freq = self.rng.uniform(0.6, 1.3, self.n_drops).astype(np.float32)
        self.drop_drift = self.rng.uniform(-12.0, -3.0, self.n_drops).astype(np.float32)
        self.drop_phase = self.rng.uniform(0.0, TAU, self.n_drops).astype(np.float32)

        # Snowflakes pool
        self.n_snow = 110
        self.snow_x0 = self.rng.uniform(0.0, W, self.n_snow).astype(np.float32)
        self.snow_y0 = self.rng.uniform(0.0, H, self.n_snow).astype(np.float32)
        self.snow_spd = self.rng.uniform(9.0, 22.0, self.n_snow).astype(np.float32)
        self.snow_amp = self.rng.uniform(2.5, 7.5, self.n_snow).astype(np.float32)
        self.snow_ph = self.rng.uniform(0.0, TAU, self.n_snow).astype(np.float32)
        self.snow_size = (self.rng.random(self.n_snow) > 0.72).astype(np.int32)

        # Fireflies / summer pollen sparkles
        self.n_fireflies = 26
        self.ff_x = self.rng.uniform(16.0, 178.0, self.n_fireflies).astype(np.float32)
        self.ff_y = self.rng.uniform(52.0, 118.0, self.n_fireflies).astype(np.float32)
        self.ff_ph = self.rng.uniform(0.0, TAU, self.n_fireflies).astype(np.float32)
        self.ff_spd = self.rng.uniform(0.6, 1.5, self.n_fireflies).astype(np.float32)

        # Periodic fish jumps (x, y, start_time, dir)
        self.fish_events = [
            (46.0, 79.0, 2.2, 1.0),
            (62.0, 74.0, 9.6, -1.0),
            (38.0, 84.0, 17.5, 1.0),
        ]

        # Shoreline reed tufts
        self.reeds = []
        for rx in range(6, W - 4, 7):
            if self.rng.random() < 0.65:
                sy = float(self.shore_y[rx])
                h_reed = float(self.rng.uniform(4.5, 9.5))
                lean = float(self.rng.uniform(-2.0, 2.0))
                self.reeds.append((float(rx), sy, h_reed, lean))

    def _build_willow(self):
        # Trunk from bottom-right bank curving up to the crown
        t = np.linspace(0.0, 1.0, 28, dtype=np.float32)
        tx, ty = cubic_bezier((158, 126), (154, 92), (160, 58), (146, 28), t)
        trunk_d = dist_to_polyline(tx, ty, 10.5, 4.6)

        # Root flare on the right meadow
        rx1, ry1 = cubic_bezier((154, 110), (144, 117), (132, 122), (122, 126), t[:16])
        root1_d = dist_to_polyline(rx1, ry1, 4.6, 1.4)
        rx2, ry2 = cubic_bezier((162, 110), (171, 117), (179, 122), (186, 126), t[:16])
        root2_d = dist_to_polyline(rx2, ry2, 4.8, 1.5)

        # Main overarching swing bough extending left over the lake
        bx1, by1 = cubic_bezier((150, 42), (126, 26), (92, 24), (48, 36), t)
        self._main_bx, self._main_by = bx1, by1
        bough1_d = dist_to_polyline(bx1, by1, 4.2, 1.1)

        # Upper sweeping bough reaching across top-left
        bx2, by2 = cubic_bezier((146, 30), (118, 12), (76, 10), (26, 22), t)
        bough2_d = dist_to_polyline(bx2, by2, 3.6, 0.9)

        # Right-side branch arching toward top-right edge
        bx3, by3 = cubic_bezier((152, 38), (166, 24), (178, 18), (191, 20), t[:18])
        bough3_d = dist_to_polyline(bx3, by3, 3.2, 1.0)

        # Secondary graceful twigs
        tw1x, tw1y = cubic_bezier((112, 27), (98, 18), (82, 14), (66, 18), t[:16])
        tw2x, tw2y = cubic_bezier((82, 29), (68, 25), (54, 28), (42, 34), t[:16])
        tw3x, tw3y = cubic_bezier((136, 22), (124, 10), (110, 6), (94, 8), t[:16])
        twig_d = np.minimum.reduce(
            [
                dist_to_polyline(tw1x, tw1y, 1.8, 0.65),
                dist_to_polyline(tw2x, tw2y, 1.6, 0.6),
                dist_to_polyline(tw3x, tw3y, 1.7, 0.6),
            ]
        )

        wood_ratio = np.minimum.reduce([trunk_d, root1_d, root2_d, bough1_d, bough2_d, bough3_d, twig_d])
        self.wood_mask = wood_ratio <= 1.0
        # Snow settles on the top-facing edge of branches
        wood_up = np.roll(self.wood_mask, 1, axis=0)
        wood_up[0, :] = False
        self.wood_top_edge = self.wood_mask & (~wood_up) & (YY < 65.0)
        # Rim light on left/sun-facing side of trunk & boughs
        wood_left = np.roll(self.wood_mask, 1, axis=1)
        wood_left[:, 0] = False
        self.wood_sun_edge = self.wood_mask & (~wood_left)

        # Precompute canopy crown envelope & weeping willow frond columns
        crown_d1 = np.hypot((XX - 110.0) * 0.72, (YY - 16.0) * 1.35) / 56.0
        crown_d2 = np.hypot((XX - 56.0) * 0.85, (YY - 22.0) * 1.40) / 40.0
        crown_d3 = np.hypot((XX - 162.0) * 0.90, (YY - 20.0) * 1.30) / 36.0
        self.crown_env = np.clip(1.0 - np.minimum.reduce([crown_d1, crown_d2, crown_d3]), 0.0, 1.0)

        # Generate 52 hanging weeping-willow frond strands
        self.fronds = []
        for i in range(52):
            fx = 14.0 + i * 3.35 + float(self.rng.uniform(-1.1, 1.1))
            if fx > W - 4:
                continue
            # Higher anchor near center-top, slightly lower at edges
            fy0 = 10.0 + 12.0 * abs((fx - 102.0) / 96.0) ** 1.3 + float(self.rng.uniform(-4.0, 7.0))
            # Leave a nice framing window around the swing & lake center
            dist_window = abs(fx - 86.0)
            max_len = 22.0 + 26.0 * smoothstep(14.0, 48.0, dist_window)
            length = float(self.rng.uniform(0.55, 1.0) * max_len)
            phase = float(self.rng.uniform(0.0, TAU))
            self.fronds.append((fx, fy0, length, phase))

        # Precompute soft canopy noise
        self.canopy_noise = fbm2(XX * 0.16, YY * 0.16, octaves=3)
        self.canopy_fine = hash2(XX.astype(np.int32), YY.astype(np.int32))

    def _bough_y(self, x_target: float) -> float:
        idx = int(np.argmin(np.abs(self._main_bx - x_target)))
        return float(self._main_by[idx])

    def wind(self, t: float) -> float:
        return (
            0.55 * math.sin(t * 0.95)
            + 0.30 * math.sin(t * 2.15 + 1.1)
            + 0.15 * math.cos(t * 0.42 - 0.5)
        )

    def swing_angle(self, t: float) -> float:
        """Natural swaying angle in radians."""
        return 0.075 * math.sin(t * 1.55) + 0.025 * math.sin(t * 0.72 + 0.8)

    def render(self, t: float) -> tuple[np.ndarray, dict]:
        w = season_weights(t)
        # Seasonal scalars
        # Leaf fullness: high in Spring (0.85) & Summer (1.0), falling in Autumn (0.62), bare in Winter (0.04)
        leaf_full = float(w[0] * 0.88 + w[1] * 1.00 + w[2] * 0.65 + w[3] * 0.04)
        snow_lvl = float(w[3] ** 1.15)
        blossom_lvl = float(w[0] * 0.85)
        autumn_lvl = float(w[2])
        summer_lvl = float(w[1])
        wd = self.wind(t)

        img = np.zeros((H, W, 3), dtype=np.float32)

        # ---------------------------------------------------------------
        # 1. Sky, Sun & Drifting Clouds
        # ---------------------------------------------------------------
        sky_top = mix_pal("sky_top", w)
        sky_mid = mix_pal("sky_mid", w)
        sky_hor = mix_pal("sky_hor", w)
        sun_col = mix_pal("sun", w)
        cloud_col = mix_pal("cloud", w)

        sky_v = np.clip(YY / self.y_horizon, 0.0, 1.0)
        upper_mix = smoothstep(0.0, 0.58, sky_v)[..., None]
        lower_mix = smoothstep(0.42, 1.0, sky_v)[..., None]
        sky = sky_top * (1.0 - upper_mix) + sky_mid * upper_mix
        sky = sky * (1.0 - lower_mix) + sky_hor * lower_mix

        # Sun position subtly shifts lower in Autumn/Winter
        sun_x = 56.0
        sun_y = 35.0 + 6.5 * (w[2] + w[3])
        sun_d = np.hypot((XX - sun_x) * 0.95, YY - sun_y)
        sun_halo = np.exp(-sun_d / 16.0) * 0.22 + np.exp(-sun_d / 5.5) * 0.32
        sun_disk = smoothstep(4.6, 2.6, sun_d)
        sky = sky + sun_col * (sun_halo[..., None] * 0.62 + sun_disk[..., None] * 0.68)

        # Soft drifting clouds
        c_noise = fbm2(self.cloud_base_x - t * 0.055, self.cloud_base_y, octaves=3)
        cloud_mask = smoothstep(0.56, 0.80, c_noise) * smoothstep(self.y_horizon, 22.0, YY) * 0.36
        sky = sky * (1.0 - cloud_mask[..., None]) + cloud_col * cloud_mask[..., None]

        # Distant hills & far treeline silhouette
        hill_col = mix_pal("hill_far", w)
        far_tree_col = mix_pal("trees_far", w)
        in_hill = (YY >= self.hill_y[None, :]) & (YY < self.y_horizon)
        in_far_tree = (YY >= self.far_tree_y[None, :]) & (YY < self.y_horizon)

        img[:] = sky
        img[in_hill] = img[in_hill] * 0.35 + hill_col * 0.65
        img[in_far_tree] = far_tree_col * 0.85 + sky_hor * 0.15

        # ---------------------------------------------------------------
        # 2. Lake Water: Mirror Reflection, Ripples & Sun Shimmer
        # ---------------------------------------------------------------
        water_far = mix_pal("water_far", w)
        water_near = mix_pal("water_near", w)
        depth = np.clip((YY - self.y_horizon) / (H - self.y_horizon), 0.0, 1.0)
        water_base = water_far * (1.0 - depth[..., None]) + water_near * depth[..., None]

        # Wave horizontal distortion increases with depth
        wave_x = (
            (1.2 + 3.8 * depth) * np.sin(YY * 0.75 + t * 2.4 + XX * 0.06)
            + 1.1 * np.sin(YY * 1.45 - t * 3.1)
        )
        ref_y = np.clip(np.round(self.y_horizon - (YY - self.y_horizon) * 0.88).astype(np.int32), 0, H - 1)
        ref_x = np.clip(np.round(XX + wave_x).astype(np.int32), 0, W - 1)
        reflected = img[ref_y, ref_x]

        # Fresnel-like reflection blend
        ref_k = (0.50 - 0.22 * depth)[..., None]
        water = water_base * (1.0 - ref_k) + reflected * ref_k

        # Shimmering sun-path across the water (crisp sparkling wavelets, no blowout)
        sun_dx = np.abs(XX - sun_x + wave_x * 1.4)
        path_width = 4.2 + 12.0 * depth
        sparkle_wave = np.sin(YY * 2.1 - t * 4.2 + XX * 0.25) * np.cos(YY * 0.95 + t * 2.1)
        shimmer = (
            np.exp(-(sun_dx / path_width) ** 2)
            * smoothstep(0.32, 0.88, sparkle_wave * 0.5 + 0.5)
            * (0.42 + 0.28 * (1.0 - snow_lvl * 0.45))
        )
        water = water + sun_col * (shimmer[..., None] * 0.55)

        # Subtle horizontal water sheen bands
        sheen = smoothstep(0.68, 0.98, np.sin(YY * 1.45 + t * 1.8 + np.sin(XX * 0.09) * 1.8)) * 0.07
        water = water + sky_hor * sheen[..., None]

        img[self.is_water] = water[self.is_water]

        # ---------------------------------------------------------------
        # 3. Foreground Grassy Meadow, Dappled Light, Fallen Leaves, Snow
        # ---------------------------------------------------------------
        grass_lit = mix_pal("grass_lit", w)
        grass_shade = mix_pal("grass_shade", w)

        # Dappled sun patches shifting gently with wind
        dapple = fbm2(XX * 0.09 + wd * 0.8, YY * 0.14, octaves=2)
        sun_patch = smoothstep(0.38, 0.72, dapple) * (1.0 - 0.55 * smoothstep(115.0, 175.0, XX))
        blade_v = 0.78 + 0.34 * self.grass_tex
        meadow = (grass_shade * (1.0 - sun_patch[..., None]) + grass_lit * sun_patch[..., None]) * blade_v[..., None]

        # Shoreline damp edge
        shore_dist = YY - self.shore_y[None, :]
        edge_mask = smoothstep(0.0, 3.2, shore_dist)
        meadow = meadow * (0.62 + 0.38 * edge_mask[..., None])

        # Autumn fallen leaf litter on the grass
        if autumn_lvl > 0.05:
            litter = smoothstep(0.60, 0.76, self.leaf_litter_noise) * autumn_lvl * smoothstep(1.5, 6.0, shore_dist)
            litter_col = np.array([0.86, 0.38, 0.12], dtype=np.float32)
            meadow = meadow * (1.0 - litter[..., None] * 0.75) + litter_col * (litter[..., None] * 0.75)

        # Spring wildflowers dotted in the grass
        if blossom_lvl > 0.1:
            flower_mask = (self.canopy_fine > 0.982) & (shore_dist > 3.0)
            meadow[flower_mask] = meadow[flower_mask] * 0.25 + np.array([1.0, 0.84, 0.88], dtype=np.float32) * 0.75

        img[self.is_meadow] = meadow[self.is_meadow]

        # Shoreline reed tufts
        reed_col = grass_shade * 0.65 + grass_lit * 0.35
        for rx, sy, rh, lean in self.reeds:
            sway_r = wd * 1.6
            steps = int(rh)
            for s in range(steps):
                frac = s / max(1, steps)
                px = int(round(rx + (lean + sway_r) * frac * frac))
                py = int(round(sy - s))
                if 0 <= px < W and 0 <= py < H:
                    img[py, px] = reed_col * (0.75 + 0.35 * frac)

        # ---------------------------------------------------------------
        # 4. Jumping Fish & Expanding Water Ripples
        # ---------------------------------------------------------------
        active_ripples: list[Ripple] = []

        # Fish jumps (active in Spring, Summer, Autumn)
        if snow_lvl < 0.5:
            t_mod = t % CYCLE_LEN
            for fx0, fy0, ft0, fdir in self.fish_events:
                age = (t_mod - ft0) % CYCLE_LEN
                if age < 3.2:
                    # Splash on jump out
                    active_ripples.append(Ripple(fx0, fy0, age, max_r=11.0, duration=1.6))
                if 0.0 <= age <= 0.85:
                    u = age / 0.85
                    fx = fx0 + fdir * 13.0 * u
                    fy = fy0 - 11.5 * 4.0 * u * (1.0 - u)
                    for dx, dy, c_mul in ((0, 0, 1.0), (-int(fdir), 0, 0.85), (int(fdir), 0, 0.9), (0, -1, 0.95)):
                        ix, iy = int(round(fx + dx)), int(round(fy + dy))
                        if 0 <= ix < W and 0 <= iy < H:
                            img[iy, ix] = np.array([0.85, 0.93, 0.98], dtype=np.float32) * c_mul
                if 0.82 <= age <= 2.9:
                    # Splash on re-entry
                    active_ripples.append(Ripple(fx0 + fdir * 13.0, fy0, age - 0.82, max_r=13.0, duration=1.8))

        # ---------------------------------------------------------------
        # 5. Willow Trunk & Boughs
        # ---------------------------------------------------------------
        bark_dark = np.array([0.16, 0.11, 0.09], dtype=np.float32)
        bark_lit = np.array([0.36, 0.25, 0.19], dtype=np.float32)
        # Slightly cooler frosty bark in winter
        bark_dark = bark_dark * (1.0 - snow_lvl * 0.35) + np.array([0.18, 0.20, 0.25], dtype=np.float32) * (snow_lvl * 0.35)
        bark_c = bark_dark * (1.0 - self.bark_tex[..., None] * 0.65) + bark_lit * (self.bark_tex[..., None] * 0.65)
        img[self.wood_mask] = bark_c[self.wood_mask]
        img[self.wood_sun_edge] = img[self.wood_sun_edge] * 0.55 + sun_col * 0.35
        if snow_lvl > 0.08:
            snow_c = np.array([0.90, 0.94, 0.99], dtype=np.float32)
            img[self.wood_top_edge] = img[self.wood_top_edge] * (1.0 - snow_lvl * 0.85) + snow_c * (snow_lvl * 0.85)

        # ---------------------------------------------------------------
        # 6. Hanging Wooden Swing (Swaying in the Breeze)
        # ---------------------------------------------------------------
        theta = self.swing_angle(t)
        sin_th, cos_th = math.sin(theta), math.cos(theta)
        seat_pts = []
        rope_dark = np.array([0.28, 0.20, 0.14], dtype=np.float32)
        rope_lit = np.array([0.62, 0.50, 0.36], dtype=np.float32)
        for rx, ry0 in zip(self.rope_xs, self.rope_top_ys):
            rope_len = self.seat_rest_y - ry0
            ex = rx + rope_len * sin_th
            ey = ry0 + rope_len * cos_th
            seat_pts.append((ex, ey))
            steps = int(rope_len * 1.5)
            for s in range(steps):
                frac = s / max(1, steps)
                px = int(round(rx + (ex - rx) * frac))
                py = int(round(ry0 + (ey - ry0) * frac))
                if 0 <= px < W and 0 <= py < H:
                    img[py, px] = rope_dark * 0.72 + rope_lit * 0.28
                    if px - 1 >= 0:
                        img[py, px - 1] = img[py, px - 1] * 0.65 + rope_lit * 0.35

        # Wooden plank seat (crisp 3px thickness with sunlit top, warm wood body, dark shadow)
        (sx1, sy1), (sx2, sy2) = seat_pts
        plank_steps = 38
        wood_seat_top = np.array([0.72, 0.48, 0.28], dtype=np.float32)
        wood_seat_mid = np.array([0.46, 0.26, 0.15], dtype=np.float32)
        wood_seat_bot = np.array([0.20, 0.11, 0.07], dtype=np.float32)
        snow_c = np.array([0.92, 0.95, 1.00], dtype=np.float32)
        for s in range(plank_steps + 1):
            u = -0.16 + 1.32 * (s / plank_steps)
            px = int(round(sx1 + (sx2 - sx1) * u))
            py = int(round(sy1 + (sy2 - sy1) * u))
            if 0 <= px < W:
                if 0 <= py - 1 < H and snow_lvl > 0.15:
                    img[py - 1, px] = img[py - 1, px] * (1.0 - snow_lvl * 0.85) + snow_c * (snow_lvl * 0.85)
                if 0 <= py < H:
                    img[py, px] = wood_seat_top
                if 0 <= py + 1 < H:
                    img[py + 1, px] = wood_seat_mid
                if 0 <= py + 2 < H:
                    img[py + 2, px] = wood_seat_bot

        # ---------------------------------------------------------------
        # 7. Weeping Willow Canopy & Swaying Fronds
        # ---------------------------------------------------------------
        fol_dark = mix_pal("foliage_dark", w)
        fol_mid = mix_pal("foliage_mid", w)
        fol_lit = mix_pal("foliage_lit", w)
        blos_col = mix_pal("blossom", w)

        # Upper leafy canopy (organic dappled clusters with sky peeking through)
        if leaf_full > 0.06:
            sway_field = wd * 2.4 * smoothstep(4.0, 50.0, YY)
            shifted_x = np.clip(np.round(XX - sway_field).astype(np.int32), 0, W - 1)
            env = self.crown_env[YY.astype(np.int32), shifted_x]
            c_n = self.canopy_noise[YY.astype(np.int32), shifted_x]
            fine = self.canopy_fine[YY.astype(np.int32), shifted_x]
            thresh = 1.0 - leaf_full * 0.74
            # Add fine dappled cutouts near canopy edges so sky glints through
            in_canopy = (env * 0.78 + c_n * 0.52 + (fine - 0.5) * 0.22) > (0.46 + thresh * 0.44)

            # Backlighting from the sun makes leaves near sun_x glow brighter
            sun_lit = smoothstep(70.0, 12.0, sun_d) * 0.62 + (1.0 - smoothstep(0.0, 42.0, YY)) * 0.30
            tone = np.clip(c_n * 0.58 + sun_lit * 0.52 + (fine - 0.5) * 0.14, 0.0, 1.0)
            leaf_rgb = (
                fol_dark * (1.0 - smoothstep(0.0, 0.55, tone))[..., None]
                + fol_mid * (smoothstep(0.0, 0.55, tone) * (1.0 - smoothstep(0.50, 0.95, tone)))[..., None]
                + fol_lit * smoothstep(0.50, 0.95, tone)[..., None]
            )
            # Subtle blossom / highlight flecks
            if blossom_lvl > 0.08:
                is_blos = in_canopy & (fine > (1.0 - 0.15 * blossom_lvl))
                leaf_rgb[is_blos] = blos_col

            img[in_canopy] = leaf_rgb[in_canopy]

        # Hanging pendulous willow fronds (curved wispy strands with leafy tufts)
        vine_col = np.array([0.22, 0.20, 0.18], dtype=np.float32) * (1.0 - snow_lvl * 0.5) + np.array([0.74, 0.80, 0.88], dtype=np.float32) * (snow_lvl * 0.5)
        for fx0, fy0, flen, fph in self.fronds:
            local_sway = wd * 4.2 + 1.8 * math.sin(t * 1.8 + fph)
            steps = int(flen)
            for s in range(steps):
                u = s / max(1, steps)
                # Gentle curved willow droop + wind bend
                curve = math.sin(u * 2.2 + fph) * 1.2 + local_sway * (u ** 1.6)
                px = int(round(fx0 + curve))
                py = int(round(fy0 + s))
                if not (0 <= px < W and 0 <= py < H):
                    continue
                if leaf_full < 0.12:
                    if s % 2 == 0:
                        img[py, px] = img[py, px] * 0.45 + vine_col * 0.55
                else:
                    glow = max(0.0, 1.0 - math.hypot(px - sun_x, py - sun_y) / 68.0)
                    col = fol_dark * (0.45 * (1.0 - u)) + fol_mid * (0.55 + 0.45 * u - glow * 0.5) + fol_lit * (glow * 0.85)
                    if blossom_lvl > 0.15 and ((s + int(fx0)) % 7 == 0):
                        col = col * 0.35 + blos_col * 0.65
                    # Fade out wispy tips
                    tip_a = 1.0 - smoothstep(0.75, 1.0, u) * 0.55
                    img[py, px] = img[py, px] * (1.0 - tip_a) + col * tip_a
                    if leaf_full > 0.50 and (s % 3 == 0) and u < 0.82:
                        side = 1 if ((s + int(fx0)) % 2 == 0) else -1
                        if 0 <= px + side < W:
                            img[py, px + side] = img[py, px + side] * 0.35 + (fol_dark * 0.4 + col * 0.6) * 0.65

        # ---------------------------------------------------------------
        # 8. Falling Leaves / Petals & Water Ripples
        # ---------------------------------------------------------------
        if leaf_full > 0.15:
            # More drops in Autumn & Spring
            active_ratio = float(w[0] * 0.65 + w[1] * 0.28 + w[2] * 1.00 + w[3] * 0.05)
            n_active = int(self.n_drops * active_ratio)
            drop_col_a = fol_lit * (1.0 - blossom_lvl * 0.65) + blos_col * (blossom_lvl * 0.65)
            drop_col_b = fol_mid * (1.0 - autumn_lvl * 0.4) + np.array([0.96, 0.32, 0.10], dtype=np.float32) * (autumn_lvl * 0.4)
            for i in range(n_active):
                cycle = self.drop_dur[i] + 2.2
                age = (t + self.drop_t0[i]) % cycle
                dur = self.drop_dur[i]
                if age < dur:
                    u = age / dur
                    dx = (
                        self.drop_x0[i]
                        + self.drop_drift[i] * u
                        + self.drop_amp[i] * math.sin(u * TAU * self.drop_freq[i] + self.drop_phase[i])
                    )
                    dy = self.drop_y0[i] + (self.drop_y1[i] - self.drop_y0[i]) * u
                    ix, iy = int(round(dx)), int(round(dy))
                    if 0 <= ix < W and 0 <= iy < H:
                        col = drop_col_a if (i % 2 == 0) else drop_col_b
                        img[iy, ix] = col
                        if ix + 1 < W and math.sin(t * 5.0 + i) > 0.1:
                            img[iy, ix + 1] = col * 0.78
                else:
                    # If the drop landed on water, spawn a gentle ripple!
                    lx = self.drop_x0[i] + self.drop_drift[i] + self.drop_amp[i] * math.sin(TAU * self.drop_freq[i] + self.drop_phase[i])
                    ly = self.drop_y1[i]
                    ilx = int(np.clip(round(lx), 0, W - 1))
                    if self.y_horizon + 2 < ly < self.shore_y[ilx] - 2:
                        active_ripples.append(Ripple(lx, ly, age - dur, max_r=6.5, duration=1.4))

        # Render all active water ripples (elliptical perspective rings)
        for rp in active_ripples:
            if 0.0 <= rp.t0 <= rp.duration:
                u = rp.t0 / rp.duration
                r = 1.2 + u * rp.max_r
                alpha = (1.0 - u) * 0.48
                # Only compute in a small bounding box around the ripple for speed
                x0 = max(0, int(rp.x - r - 2))
                x1 = min(W, int(rp.x + r + 3))
                y0 = max(int(self.y_horizon), int(rp.y - r * 0.45 - 2))
                y1 = min(H, int(rp.y + r * 0.45 + 3))
                if x1 > x0 and y1 > y0:
                    sub_x = XX[y0:y1, x0:x1]
                    sub_y = YY[y0:y1, x0:x1]
                    d = np.hypot(sub_x - rp.x, (sub_y - rp.y) * 2.6)
                    ring = np.exp(-((d - r) / 0.85) ** 2) * alpha
                    ring = ring * self.is_water[y0:y1, x0:x1]
                    img[y0:y1, x0:x1] = (
                        img[y0:y1, x0:x1] * (1.0 - ring[..., None])
                        + (sky_hor * 0.65 + 0.35) * ring[..., None]
                    )

        # ---------------------------------------------------------------
        # 9. Fluttering Butterfly (Spring / Summer / early Autumn)
        # ---------------------------------------------------------------
        if snow_lvl < 0.25:
            bx = 74.0 + 28.0 * math.sin(t * 0.45) + 9.0 * math.cos(t * 1.15)
            by = 86.0 + 10.0 * math.sin(t * 0.92 + 0.7) + 4.0 * math.sin(t * 2.7)
            flap = 1 if math.sin(t * 14.0) > 0 else 0
            bcol = np.array([1.0, 0.88, 0.36], dtype=np.float32) if summer_lvl > 0.3 else np.array([1.0, 0.74, 0.86], dtype=np.float32)
            ibx, iby = int(round(bx)), int(round(by))
            for dx, dy in ((0, 0), (-1, -flap), (1, -flap)):
                px, py = ibx + dx, iby + dy
                if 0 <= px < W and 0 <= py < H:
                    img[py, px] = bcol

        # ---------------------------------------------------------------
        # 10. Summer Fireflies / Golden Pollen Sparkles
        # ---------------------------------------------------------------
        if summer_lvl + blossom_lvl > 0.15:
            ff_strength = float(summer_lvl * 0.9 + blossom_lvl * 0.35)
            ff_col = np.array([0.98, 1.0, 0.62], dtype=np.float32)
            for i in range(self.n_fireflies):
                pulse = 0.5 + 0.5 * math.sin(t * 3.2 * self.ff_spd[i] + self.ff_ph[i])
                if pulse > 0.62:
                    fx = int(round(self.ff_x[i] + 4.5 * math.sin(t * 0.6 + self.ff_ph[i])))
                    fy = int(round(self.ff_y[i] + 3.0 * math.cos(t * 0.8 + self.ff_ph[i])))
                    if 0 <= fx < W and 0 <= fy < H:
                        a = (pulse - 0.62) / 0.38 * ff_strength * 0.85
                        img[fy, fx] = np.clip(img[fy, fx] + ff_col * a, 0.0, 1.0)

        # ---------------------------------------------------------------
        # 11. Winter Snowflakes
        # ---------------------------------------------------------------
        if snow_lvl > 0.05:
            n_active_snow = int(self.n_snow * snow_lvl)
            sf_col = np.array([0.94, 0.97, 1.00], dtype=np.float32)
            for i in range(n_active_snow):
                sx = (self.snow_x0[i] + wd * 8.0 * (t % 30.0) + self.snow_amp[i] * math.sin(t * 1.4 + self.snow_ph[i])) % W
                sy = (self.snow_y0[i] + self.snow_spd[i] * t) % H
                ix, iy = int(sx), int(sy)
                img[iy, ix] = img[iy, ix] * 0.2 + sf_col * 0.8
                if self.snow_size[i] and ix + 1 < W and iy + 1 < H:
                    img[iy, ix + 1] = img[iy, ix + 1] * 0.55 + sf_col * 0.45

        # ---------------------------------------------------------------
        # 12. Soft Diagonal Sunbeams (God Rays)
        # ---------------------------------------------------------------
        beam_strength = float(w[0] * 0.10 + w[1] * 0.13 + w[2] * 0.12 + w[3] * 0.04)
        if beam_strength > 0.02:
            beam_col = mix_pal("beam", w)
            # Diagonal rays radiating from upper-left sun through willow canopy
            ray_coord = (XX - sun_x) * 0.72 - (YY - sun_y) * 0.46
            rays = (
                smoothstep(0.35, 0.95, np.sin(ray_coord * 0.19 + 0.4) * 0.5 + 0.5)
                * smoothstep(0.25, 0.85, np.sin(ray_coord * 0.09 - t * 0.25) * 0.5 + 0.5)
            )
            ray_env = smoothstep(10.0, 42.0, YY) * smoothstep(126.0, 62.0, YY) * smoothstep(155.0, 45.0, XX)
            img = img + beam_col * (rays * ray_env * beam_strength)[..., None]

        img = np.clip(img, 0.0, 1.0)

        # HUD metadata
        dom_idx = int(np.argmax(w))
        meta = {
            "season": SEASON_NAMES[dom_idx],
            "season_vi": SEASON_LABELS_VI[dom_idx],
            "weights": w,
            "swing_deg": math.degrees(theta),
            "progress": (t % CYCLE_LEN) / CYCLE_LEN,
        }
        return img, meta


# ---------------------------------------------------------------------------
# Dot-Matrix / Bayer Dither / Dreamy Bloom Display Pipeline
# ---------------------------------------------------------------------------
class DisplayPipeline:
    MODES = ("DOT-MATRIX", "CRT-SCAN", "SOFT-PIXEL")

    def __init__(self, out_w: int, out_h: int):
        self.out_w = out_w
        self.out_h = out_h
        self.mode_idx = 0
        self._build_masks(out_w, out_h)

    def _build_masks(self, out_w: int, out_h: int):
        self.out_w = out_w
        self.out_h = out_h
        cell_x = max(2, out_w // W)
        cell_y = max(2, out_h // H)

        # Build a glowing LED / dot-matrix multiplicative mask
        yy, xx = np.mgrid[0:out_h, 0:out_w].astype(np.float32)
        fx = ((xx % cell_x) + 0.5) / cell_x - 0.5
        fy = ((yy % cell_y) + 0.5) / cell_y - 0.5
        r = np.hypot(fx, fy)
        # Soft rounded square/dot bright in center, dark gaps between dots
        dot = np.clip(1.0 - smoothstep(0.26, 0.54, r), 0.14, 1.0)
        dot_rgb = np.repeat((dot * 255.0).astype(np.uint8)[:, :, None], 3, axis=2)
        self.dot_mask = pygame.surfarray.make_surface(dot_rgb.transpose(1, 0, 2))

        # Build subtle CRT scanline mask
        scan = np.where((yy.astype(np.int32) % max(2, cell_y // 2)) == 0, 0.72, 1.0).astype(np.float32)
        scan_rgb = np.repeat((scan * 255.0).astype(np.uint8)[:, :, None], 3, axis=2)
        self.scan_mask = pygame.surfarray.make_surface(scan_rgb.transpose(1, 0, 2))

    def resize(self, out_w: int, out_h: int):
        if out_w != self.out_w or out_h != self.out_h:
            self._build_masks(out_w, out_h)

    @property
    def mode_name(self) -> str:
        return self.MODES[self.mode_idx]

    def cycle_mode(self):
        self.mode_idx = (self.mode_idx + 1) % len(self.MODES)

    def present(self, target: pygame.Surface, img: np.ndarray):
        w_out, h_out = target.get_size()
        self.resize(w_out, h_out)

        # 1. Ordered Bayer dithering + subtle quantization for tactile digital look
        levels = 14.0 if self.mode_idx == 0 else 20.0
        dithered = np.clip(img + BAYER[..., None] / levels, 0.0, 1.0)
        quant = np.round(dithered * levels) / levels
        rgb_u8 = (quant * 255.0).astype(np.uint8)

        # Create small surface (pygame surfarray expects (W, H, 3))
        small = pygame.surfarray.make_surface(rgb_u8.transpose(1, 0, 2))

        # 2. Upscale sharply to preserve crisp cells
        base = pygame.transform.scale(small, (w_out, h_out))

        # 3. Apply dot-matrix or scanline mask
        if self.mode_idx == 0:
            base.blit(self.dot_mask, (0, 0), special_flags=pygame.BLEND_RGB_MULT)
        elif self.mode_idx == 1:
            base.blit(self.scan_mask, (0, 0), special_flags=pygame.BLEND_RGB_MULT)

        target.blit(base, (0, 0))

        # 4. Soft atmospheric haze (fills dark gaps between dots gently)
        haze_small = pygame.transform.smoothscale(small, (W // 2, H // 2))
        haze = pygame.transform.smoothscale(haze_small, (w_out, h_out))
        haze.set_alpha(44 if self.mode_idx == 0 else 24)
        target.blit(haze, (0, 0))

        # 5. Multi-scale dreamy bloom on bright highlights only (sun, shimmer, blossoms)
        bright = np.clip((img - 0.76) * 2.4, 0.0, 1.0)
        bright_u8 = (bright * 255.0).astype(np.uint8)
        b_surf = pygame.surfarray.make_surface(bright_u8.transpose(1, 0, 2))

        bloom_tight = pygame.transform.smoothscale(
            pygame.transform.smoothscale(b_surf, (W // 3, H // 3)), (w_out, h_out)
        )
        bloom_tight.set_alpha(72)
        target.blit(bloom_tight, (0, 0), special_flags=pygame.BLEND_RGB_ADD)

        bloom_wide = pygame.transform.smoothscale(
            pygame.transform.smoothscale(b_surf, (W // 7, H // 7)), (w_out, h_out)
        )
        bloom_wide.set_alpha(48)
        target.blit(bloom_wide, (0, 0), special_flags=pygame.BLEND_RGB_ADD)


# ---------------------------------------------------------------------------
# Compact HUD Overlay
# ---------------------------------------------------------------------------
def draw_hud(
    surface: pygame.Surface,
    font: pygame.font.Font,
    meta: dict,
    fps: float,
    mode_name: str,
    speed: float,
    paused: bool,
):
    w_out, h_out = surface.get_size()
    pad = 14
    bar_h = 30

    # Subtle translucent dark pill at bottom
    pill = pygame.Surface((w_out - pad * 2, bar_h), pygame.SRCALPHA)
    pill.fill((10, 14, 20, 135))
    pygame.draw.rect(pill, (255, 255, 255, 28), pill.get_rect(), width=1, border_radius=8)
    surface.blit(pill, (pad, h_out - bar_h - pad))

    y_text = h_out - bar_h - pad + 7
    status = "PAUSED" if paused else f"{speed:.1f}x"
    left_txt = (
        f"  {meta['season']:<6}  |  swing {meta['swing_deg']:+4.1f} deg  |  "
        f"{mode_name}  |  {status}"
    )
    right_txt = f"{fps:4.1f} fps  |  [1-4] Season  [M] Mode  [F] Full  [H] HUD  "

    surf_l = font.render(left_txt, True, (228, 236, 242))
    surf_r = font.render(right_txt, True, (170, 184, 198))
    surface.blit(surf_l, (pad + 4, y_text))
    surface.blit(surf_r, (w_out - pad - surf_r.get_width() - 4, y_text))

    # Thin 4-season progress indicator along the top edge of the HUD pill
    prog_w = int((w_out - pad * 2 - 16) * meta["progress"])
    if prog_w > 0:
        pygame.draw.line(
            surface,
            (240, 224, 168),
            (pad + 8, h_out - bar_h - pad + 1),
            (pad + 8 + prog_w, h_out - bar_h - pad + 1),
            2,
        )


# ---------------------------------------------------------------------------
# Preview Renderer (for automated visual QA)
# ---------------------------------------------------------------------------
def render_previews(out_dir: str):
    os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
    pygame.init()
    os.makedirs(out_dir, exist_ok=True)
    win_w, win_h = W * SCALE, H * SCALE
    surf = pygame.Surface((win_w, win_h))
    font = pygame.font.SysFont("consolas", 14)
    scene = LakesideScene()
    pipe = DisplayPipeline(win_w, win_h)

    sample_times = [
        ("spring", 1.8),
        ("summer", SEASON_LEN + 2.2),
        ("autumn", SEASON_LEN * 2.0 + 2.0),
        ("winter", SEASON_LEN * 3.0 + 2.4),
    ]
    for name, ts in sample_times:
        img, meta = scene.render(ts)
        pipe.present(surf, img)
        draw_hud(surf, font, meta, 30.0, pipe.mode_name, 1.0, False)
        path = os.path.join(out_dir, f"preview_{name}.png")
        pygame.image.save(surf, path)
        print(f"Saved {path}")
    pygame.quit()


# ---------------------------------------------------------------------------
# Main Interactive Loop
# ---------------------------------------------------------------------------
def main():
    parser = argparse.ArgumentParser(description="Four-Season Lakeside Dot-Matrix Art")
    parser.add_argument("--render-preview", metavar="DIR", help="Render 4-season preview PNGs and exit")
    parser.add_argument("--fullscreen", action="store_true", help="Start in fullscreen mode")
    args = parser.parse_args()

    if args.render_preview:
        render_previews(args.render_preview)
        return

    pygame.init()
    pygame.display.set_caption("Lakeside Four Seasons — Procedural Dot-Matrix Art")

    flags = pygame.RESIZABLE
    win_w, win_h = W * SCALE, H * SCALE
    fullscreen = args.fullscreen
    if fullscreen:
        screen = pygame.display.set_mode((0, 0), pygame.FULLSCREEN)
    else:
        screen = pygame.display.set_mode((win_w, win_h), flags)

    clock = pygame.time.Clock()
    font = pygame.font.SysFont("consolas", 14)

    scene = LakesideScene()
    pipe = DisplayPipeline(*screen.get_size())

    sim_t = SEASON_LEN * 1.0 + 1.0  # Start in vibrant Summer
    speed = 1.0
    paused = False
    show_hud = True

    running = True
    while running:
        dt = clock.tick(FPS_TARGET) / 1000.0
        for event in pygame.event.get():
            if event.type == pygame.QUIT:
                running = False
            elif event.type == pygame.KEYDOWN:
                k = event.key
                if k in (pygame.K_ESCAPE, pygame.K_q):
                    running = False
                elif k == pygame.K_SPACE:
                    paused = not paused
                elif k == pygame.K_h:
                    show_hud = not show_hud
                elif k == pygame.K_m:
                    pipe.cycle_mode()
                elif k in (pygame.K_f, pygame.K_F11):
                    fullscreen = not fullscreen
                    if fullscreen:
                        screen = pygame.display.set_mode((0, 0), pygame.FULLSCREEN)
                    else:
                        screen = pygame.display.set_mode((win_w, win_h), flags)
                elif k == pygame.K_1:
                    sim_t = 1.2
                elif k == pygame.K_2:
                    sim_t = SEASON_LEN * 1.0 + 1.2
                elif k == pygame.K_3:
                    sim_t = SEASON_LEN * 2.0 + 1.2
                elif k == pygame.K_4:
                    sim_t = SEASON_LEN * 3.0 + 1.2
                elif k == pygame.K_RIGHT:
                    sim_t += 1.5
                elif k == pygame.K_LEFT:
                    sim_t = max(0.0, sim_t - 1.5)
                elif k == pygame.K_UP:
                    speed = min(4.0, round(speed + 0.25, 2))
                elif k == pygame.K_DOWN:
                    speed = max(0.25, round(speed - 0.25, 2))
                elif k == pygame.K_s:
                    fname = f"lakeside_{int(time.time())}.png"
                    pygame.image.save(screen, fname)
                    print(f"Saved screenshot: {fname}")

        if not paused:
            sim_t += dt * speed

        img, meta = scene.render(sim_t)
        pipe.present(screen, img)

        if show_hud:
            draw_hud(screen, font, meta, clock.get_fps(), pipe.mode_name, speed, paused)

        pygame.display.flip()

    pygame.quit()


if __name__ == "__main__":
    main()
