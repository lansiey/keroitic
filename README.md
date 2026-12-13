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
