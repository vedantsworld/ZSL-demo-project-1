extends Control
# Heads-up display: hearts (HP), hunger bar, and event flash frame.
# Text is handled by Label nodes owned by Main; this only draws graphics.

var main = null

func _ready():
	rect_position = Vector2(0, 0)
	rect_size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	if main == null:
		return
	if main.hud_hidden():
		return

	# --- Sandstorm whiteout (drawn over the world, under the HUD) ---
	if main.event_name == "sandstorm":
		_draw_sandstorm()

	# --- Snare struggle meter ---
	if main.p_trapped:
		var sw = 130
		var sx0 = 175
		var sy0 = 118
		draw_rect(Rect2(sx0 - 2, sy0 - 2, sw + 4, 12), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(sx0, sy0, sw, 8), Color(0.22, 0.16, 0.12, 1))
		var pf = clamp(main.trap_struggle / main.trap_needed(), 0.0, 1.0)
		draw_rect(Rect2(sx0, sy0, sw * pf, 8), Color(0.90, 0.75, 0.20, 1))
		# pulsing edge to sell the panic
		var pa = 0.35 + 0.25 * sin(main.time_total * 14.0)
		draw_rect(Rect2(sx0 - 2, sy0 - 2, sw + 4, 12), Color(0.9, 0.2, 0.1, pa), false)

	# --- Hearts (HP) ---
	var full = main.tex("heart_full")
	var empty = main.tex("heart_empty")
	for i in range(main.max_hp()):
		var tex = full if i < int(ceil(main.hp)) else empty
		if tex != null:
			draw_texture(tex, Vector2(8 + i * 12, 8))

	# --- Hunger bar ---
	var bx = 8
	var by = 20
	var bw = 70
	var bh = 7
	draw_rect(Rect2(bx - 1, by - 1, bw + 2, bh + 2), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(bx, by, bw, bh), Color(0.25, 0.18, 0.12, 1))
	var frac = clamp(main.hunger / 100.0, 0.0, 1.0)
	var col = Color(0.55, 0.78, 0.3, 1)
	if frac < 0.5:
		col = Color(0.85, 0.7, 0.25, 1)
	if frac < 0.22:
		col = Color(0.85, 0.25, 0.2, 1)
	draw_rect(Rect2(bx, by, bw * frac, bh), col)

	# --- Low-hunger vignette pulse ---
	if main.hunger < 20:
		var a = 0.12 + 0.10 * sin(main.time_total * 6.0)
		draw_rect(Rect2(0, 0, 480, 270), Color(0.6, 0.0, 0.0, a))

	# --- Damage flash ---
	if main.hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, 480, 270), Color(1, 0, 0, min(0.5, main.hurt_flash)))

func _draw_sandstorm():
	# Near-total whiteout — the world all but vanishes behind driving sand.
	var t = main.time_total
	draw_rect(Rect2(0, 0, 480, 270), Color(0.80, 0.66, 0.42, 0.92))
	for i in range(110):
		var sx = fmod(i * 71 + t * 620.0, 560.0) - 40.0
		var sy = fmod(i * 43, 270)
		var w = 10 + (i % 5) * 5
		draw_rect(Rect2(sx, sy, w, 1), Color(0.96, 0.87, 0.62, 0.55))
	for i in range(28):
		var gx = fmod(i * 137 + t * 300.0, 540.0) - 30.0
		var gy = fmod(i * 91, 270)
		draw_rect(Rect2(gx, gy, 26, 3), Color(0.72, 0.58, 0.36, 0.7))
