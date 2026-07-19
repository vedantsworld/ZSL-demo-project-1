extends Control
# Procedural desert background: sky gradient, sun, parallax dunes, ground band.
# Redrawn every frame by Main via update().

var main = null

func _ready():
	rect_position = Vector2(0, 0)
	rect_size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _lerp_col(a, b, t):
	return Color(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1.0)

func _draw():
	if main == null:
		return
	var horizon = 150
	var camx = main.p_wx
	var tint = main.sky_tint()        # Color multiplier for weather/season
	var ground = main.ground_col()    # season-tinted sand

	# --- Sky gradient (banded) ---
	var sky_top = Color(0.29, 0.52, 0.74)
	var sky_bot = Color(0.86, 0.80, 0.66)
	if main.season_index() == 2:      # winter, paler cold sky
		sky_top = Color(0.55, 0.63, 0.74)
		sky_bot = Color(0.86, 0.88, 0.92)
	var bands = 15
	for i in range(bands):
		var t = float(i) / float(bands - 1)
		var c = _lerp_col(sky_top, sky_bot, t) * tint
		c.a = 1.0
		draw_rect(Rect2(0, horizon * t, 480, horizon / bands + 1), c)

	# --- Sun / heat halo ---
	var sun_tex = main.tex("sun")
	if sun_tex != null:
		var sun_mod = Color(1, 1, 1, 1)
		if main.event_name == "heatwave":
			sun_mod = Color(1.0, 0.7, 0.5, 1)
		draw_texture(sun_tex, Vector2(384, 26), sun_mod)

	# --- Distant dunes (two parallax layers) ---
	var far = Color(0.78, 0.66, 0.45) * tint
	var near = Color(0.70, 0.58, 0.38) * tint
	_draw_dune(camx * 0.15, horizon - 6, 14.0, 0.010, far, 260)
	_draw_dune(camx * 0.30 + 40.0, horizon - 2, 20.0, 0.014, near, 320)

	# --- Ground band ---
	draw_rect(Rect2(0, horizon, 480, 270 - horizon), ground)
	# subtle ground shading rows for depth
	for i in range(6):
		var yy = horizon + i * ((270 - horizon) / 6.0)
		var shade = ground.darkened(0.05 * i)
		draw_rect(Rect2(0, yy, 480, 3), shade)

	# --- Winter snow speckle on ground ---
	if main.season_index() == 2:
		var white = Color(1, 1, 1, 0.5)
		for i in range(60):
			var sx = int(fmod(i * 97 + camx * 0.5, 480))
			var sy = horizon + int(fmod(i * 53, 270 - horizon))
			draw_rect(Rect2(sx, sy, 2, 2), white)

	# --- Heat shimmer / dust overlay ---
	if main.event_name == "heatwave":
		draw_rect(Rect2(0, 0, 480, 270), Color(1.0, 0.45, 0.2, 0.10))
	elif main.event_name == "duststorm":
		draw_rect(Rect2(0, 0, 480, 270), Color(0.75, 0.62, 0.4, 0.30))
	elif main.event_name == "bushfire":
		draw_rect(Rect2(0, 0, 480, 270), Color(0.9, 0.35, 0.1, 0.14))
	elif main.event_name == "disease":
		draw_rect(Rect2(0, 0, 480, 270), Color(0.35, 0.5, 0.3, 0.16))

func _draw_dune(offset, base_y, amp, freq, color, step):
	var pts = PoolVector2Array()
	pts.append(Vector2(0, 270))
	var x = 0.0
	while x <= 480.0:
		var y = base_y + sin((x + offset) * freq) * amp + cos((x + offset) * freq * 0.5) * amp * 0.4
		pts.append(Vector2(x, y))
		x += 8.0
	pts.append(Vector2(480, 270))
	draw_colored_polygon(pts, color)
