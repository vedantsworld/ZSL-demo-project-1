extends Node2D
# ============================================================================
#  LAST OF THE PACK
#  A 2.5D survival journey as an endangered African wild dog.
#  Godot 3.5.x  —  everything is built in code from generated pixel assets.
#
#  Controls:  ← →  move along the plain      ↑ ↓  step back / forward (depth)
#             SHIFT  run (burns hunger fast)  SPACE  jump (dodge bullets)
#             B or V  bite / attack           ENTER  start / confirm
# ============================================================================

# ---- Phases ----
const PHASE_TITLE = 0
const PHASE_INTRO = 1
const PHASE_DESERT = 2
const PHASE_WIN = 3
const PHASE_GAMEOVER = 4

# ---- World / rendering ----
const HORIZON = 150
const GROUND_DEPTH = 100
const MAX_HP = 3

# ---- Movement ----
const WALK = 60.0
const RUN = 120.0
const DEPTH_SPEED = 0.9
const GRAV = 900.0
const JUMP_V = 300.0

# ---- Progression (tuned for a ~30 minute journey; adjust GOAL_X to taste) ----
const AGE_ADULT = 450.0        # seconds of survival to become an adult (~7.5 min)
const GOAL_X = 60000.0         # world distance to the new pack

# ---- Hunger ----
const HUNGER_BASE = 0.55
const HUNGER_RUN = 1.1
const STARVE_TICK = 5.0
const REGEN_TIME = 14.0
const FOOD_RAT = 11.0          # a rat is barely a mouthful
const FOOD_GAZELLE = 40.0
const FOOD_IMPALA = 58.0

# ---- Combat ----
const ATTACK_CD = 0.35
const ATTACK_ACTIVE = 0.16
const ATTACK_REACH = 30.0

# ---- Events (frequent, to keep the plain dangerous) ----
const EVENT_MIN = 22.0
const EVENT_MAX = 38.0

# ---- Prey ----
const PREY_MIN = 3.0
const PREY_MAX = 6.0
const MAX_PREY = 7
const GAZELLE_HP = 2
const GAZELLE_SPRINT = 132.0   # outruns you...
const GAZELLE_TIRED = 62.0     # ...until it blows its stamina (endurance hunting)
const GAZELLE_STAM = 3.5
const GAZELLE_REST = 4.0
const IMPALA_HP = 2
const IMPALA_SPEED = 90.0
const IMPALA_KICK_CD = 1.5

# ---- Humans ----
const HUMAN_SPEED = 72.0
const HUMAN_RANGE = 140.0
const HUMAN_FIRE_CD = 2.0
const HUMAN_HP = 5
const BULLET_SPEED = 240.0
const ESCAPE_DIST = 360.0

# ---- Wolves / rival pack ----
const WOLF_SPEED = 104.0
const WOLF_BITE_CD = 1.3
const WOLF_HP = 3

# ---- Lions (apex competitor — lions are a leading killer of wild dogs) ----
const LION_SPEED = 116.0       # just slower than your sprint: fleeing works, barely
const LION_BITE_CD = 1.1
const LION_HP = 10             # effectively unkillable — you are meant to run

# ---- Hyenas (kleptoparasites — they steal your food) ----
const HYENA_SPEED = 108.0
const HYENA_BITE_CD = 1.4
const HYENA_HP = 4
const HYENA_STEAL = 7.0

# ---- Snare trap ----
const TRAP_STRUGGLE = 14.0     # B/V presses needed to tear free
const TRAP_DMG_TICK = 7.0

# ---- Bushfire ----
const FIRE_SPEED = 88.0

# ---- Seasons ----
const SEASON_LEN = 120.0
var SEASON_NAMES = ["Summer", "Autumn", "Winter", "Spring"]

# per-dog coat tints so littermates read as individuals
var PACK_TINTS = [
	Color(1.0, 1.0, 1.0),
	Color(0.90, 0.80, 0.68),
	Color(0.82, 0.78, 0.74),
	Color(1.0, 0.90, 0.74)
]

# ---- Intro timing ----
const INTRO_ROAM = 14.0
const INTRO_ATTACK = 9.0
const INTRO_FLEE = 8.0

# ============================================================================
#  State
# ============================================================================
var phase = PHASE_TITLE
var time_total = 0.0

# player
var p_wx = 0.0
var p_depth = 0.6
var p_jy = 0.0
var p_vy = 0.0
var p_on_ground = true
var p_facing = 1
var p_moving = false
var p_running = false
var hunger = 100.0
var hp = MAX_HP
var age = 0.0
var age_scale = 0.6
var is_adult = false
var p_sprite = null
var p_frame_t = 0.0
var invuln = 0.0
var hurt_flash = 0.0
var attack_cd = 0.0
var attack_timer = 0.0
var starve_timer = 0.0
var regen_timer = 0.0
var p_trapped = false
var trap_struggle = 0.0
var trap_dmg_timer = 0.0

# world timers
var season_time = 0.0
var prey_timer = 4.0
var event_timer = 20.0
var event_name = ""
var event_time = 0.0
var flee_timer = 0.0
var hb_timer = 0.0

# intro
var intro_t = 0.0
var intro_state = "roam"
var intro_kills = 0

# entities
var entities = []
var frontier = 0.0
var back_frontier = 0.0

# checkpoint
var checkpoint = {}

# nodes
var world = null
var cam = null
var bg_node = null
var hud_node = null
var lbl_title = null
var lbl_prompt = null
var lbl_banner = null
var lbl_info = null
var lbl_dist = null
var banner_timer = 0.0
var cam_shake = 0.0
var death_reason = ""

# caches
var _tex_cache = {}
var _stream_cache = {}
var sfx_players = []
var wind_player = null

# ============================================================================
#  Setup
# ============================================================================
func _ready():
	randomize()
	world = Node2D.new()
	add_child(world)

	cam = Camera2D.new()
	cam.current = true
	cam.position = Vector2(0, 135)
	add_child(cam)

	# background layer (behind everything)
	var bg_layer = CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	bg_node = load("res://BG.gd").new()
	bg_node.main = self
	bg_layer.add_child(bg_node)

	# HUD layer (in front of everything)
	var hud_layer = CanvasLayer.new()
	hud_layer.layer = 100
	add_child(hud_layer)
	hud_node = load("res://HUD.gd").new()
	hud_node.main = self
	hud_layer.add_child(hud_node)

	_make_labels(hud_layer)
	_make_audio()

	p_sprite = Sprite.new()
	p_sprite.texture = tex("dog_pup_0")
	p_sprite.centered = true
	world.add_child(p_sprite)

	_start_title()

func _make_labels(parent):
	lbl_title = Label.new()
	lbl_title.rect_position = Vector2(-200, 44)   # -200 so 2x-scaled centered text lands at x=240
	lbl_title.rect_size = Vector2(440, 60)
	lbl_title.align = Label.ALIGN_CENTER
	lbl_title.rect_scale = Vector2(2, 2)
	lbl_title.add_color_override("font_color", Color(0.15, 0.1, 0.05))
	parent.add_child(lbl_title)

	lbl_prompt = Label.new()
	lbl_prompt.rect_position = Vector2(20, 232)
	lbl_prompt.rect_size = Vector2(440, 20)
	lbl_prompt.align = Label.ALIGN_CENTER
	lbl_prompt.autowrap = true
	lbl_prompt.add_color_override("font_color", Color(0.1, 0.08, 0.04))
	parent.add_child(lbl_prompt)

	lbl_banner = Label.new()
	lbl_banner.rect_position = Vector2(20, 40)
	lbl_banner.rect_size = Vector2(440, 40)
	lbl_banner.align = Label.ALIGN_CENTER
	lbl_banner.autowrap = true
	lbl_banner.add_color_override("font_color", Color(0.12, 0.06, 0.03))
	lbl_banner.add_color_override("font_color_shadow", Color(1, 1, 1, 0.6))
	parent.add_child(lbl_banner)

	lbl_info = Label.new()
	lbl_info.rect_position = Vector2(330, 8)
	lbl_info.rect_size = Vector2(142, 40)
	lbl_info.align = Label.ALIGN_RIGHT
	lbl_info.add_color_override("font_color", Color(0.12, 0.08, 0.04))
	parent.add_child(lbl_info)

	lbl_dist = Label.new()
	lbl_dist.rect_position = Vector2(120, 8)
	lbl_dist.rect_size = Vector2(240, 20)
	lbl_dist.align = Label.ALIGN_CENTER
	lbl_dist.add_color_override("font_color", Color(0.12, 0.08, 0.04))
	parent.add_child(lbl_dist)

func _make_audio():
	for i in range(8):
		var a = AudioStreamPlayer.new()
		add_child(a)
		sfx_players.append(a)
	wind_player = AudioStreamPlayer.new()
	add_child(wind_player)
	var w = _stream("wind")
	if w != null:
		if w is AudioStreamSample:
			w.loop_mode = AudioStreamSample.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.data.size() / 2)
		wind_player.stream = w
		wind_player.volume_db = -14
		wind_player.play()

# ============================================================================
#  Asset helpers
# ============================================================================
func tex(name):
	if _tex_cache.has(name):
		return _tex_cache[name]
	var t = load("res://assets/" + name + ".png")
	_tex_cache[name] = t
	return t

func _stream(name):
	if _stream_cache.has(name):
		return _stream_cache[name]
	var s = load("res://assets/" + name + ".wav")
	_stream_cache[name] = s
	return s

func play_sfx(name, vol=0.0):
	var st = _stream(name)
	if st == null:
		return
	for a in sfx_players:
		if not a.playing:
			a.stream = st
			a.volume_db = vol
			a.play()
			return
	sfx_players[0].stream = st
	sfx_players[0].volume_db = vol
	sfx_players[0].play()

# ============================================================================
#  Season / weather accessors (used by BG and HUD)
# ============================================================================
func hud_hidden():
	return phase == PHASE_TITLE or phase == PHASE_WIN or phase == PHASE_GAMEOVER

func max_hp():
	return MAX_HP

func trap_needed():
	return TRAP_STRUGGLE

func season_index():
	return int(season_time / SEASON_LEN) % 4

func season_name():
	return SEASON_NAMES[season_index()]

func heat_mult():
	var s = season_index()
	if s == 0: return 1.5      # summer
	if s == 2: return 0.75     # winter
	return 1.0

func spawn_interval_mult():
	var s = season_index()
	if s == 2: return 1.9      # winter — fewer animals
	if s == 0: return 1.0
	return 1.1

func ground_col():
	var s = season_index()
	if s == 0: return Color(0.87, 0.74, 0.47)
	if s == 1: return Color(0.80, 0.62, 0.36)
	if s == 2: return Color(0.90, 0.90, 0.93)
	return Color(0.80, 0.76, 0.50)

func sky_tint():
	if event_name == "heatwave":
		return Color(1.08, 0.86, 0.72)
	if event_name == "duststorm":
		return Color(0.92, 0.82, 0.66)
	if event_name == "sandstorm":
		return Color(0.85, 0.72, 0.50)
	if event_name == "bushfire":
		return Color(1.0, 0.72, 0.55)
	if event_name == "coldsnap":
		return Color(0.9, 0.94, 1.0)
	return Color(1, 1, 1)

# ============================================================================
#  Geometry helpers
# ============================================================================
func screen_y(depth):
	return HORIZON + depth * GROUND_DEPTH

func dscale(depth):
	return 0.5 + depth * 0.9

func base_scale(type):
	if type == "rat": return 0.85
	if type == "human": return 1.12
	if type == "wolf": return 1.02
	if type == "lion": return 1.35
	if type == "hyena": return 1.08
	if type == "gazelle": return 1.0
	if type == "impala": return 1.12
	if type == "bullet": return 1.0
	if type == "fire": return 1.25
	if type == "trap": return 0.9
	if type == "packdog": return 1.0
	return 1.0

# ============================================================================
#  Main loop
# ============================================================================
func _process(delta):
	time_total += delta
	if hurt_flash > 0.0: hurt_flash = max(0.0, hurt_flash - delta * 1.5)
	if invuln > 0.0: invuln -= delta
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			lbl_banner.text = ""

	if phase == PHASE_TITLE:
		_update_title(delta)
	elif phase == PHASE_INTRO:
		_update_intro(delta)
	elif phase == PHASE_DESERT:
		_update_desert(delta)
	elif phase == PHASE_WIN:
		_update_win(delta)
	elif phase == PHASE_GAMEOVER:
		pass

	# camera follow + shake
	var shake = Vector2(0, 0)
	if cam_shake > 0.0:
		cam_shake = max(0.0, cam_shake - delta * 4.0)
		shake = Vector2(rand_range(-cam_shake, cam_shake), rand_range(-cam_shake, cam_shake)) * 6.0
	cam.position = Vector2(round(p_wx) + shake.x, 135 + shake.y)

	bg_node.update()
	hud_node.update()

# ============================================================================
#  Input (discrete actions)
# ============================================================================
func _input(event):
	if not (event is InputEventKey) or event.echo:
		return
	if not event.pressed:
		return
	var k = event.scancode
	if k == KEY_ENTER or k == KEY_KP_ENTER:
		if phase == PHASE_TITLE:
			_start_intro()
		elif phase == PHASE_GAMEOVER:
			_respawn()
		elif phase == PHASE_WIN:
			_start_title()
	elif k == KEY_ESCAPE:
		get_tree().quit()
	elif phase == PHASE_INTRO or phase == PHASE_DESERT:
		if k == KEY_SPACE:
			if p_on_ground and not p_trapped:
				p_vy = JUMP_V
				p_on_ground = false
		elif k == KEY_B or k == KEY_V:
			_do_attack()

# ============================================================================
#  TITLE
# ============================================================================
func _start_title():
	phase = PHASE_TITLE
	_clear_entities()
	p_wx = 0.0
	p_depth = 0.6
	age = 0.0
	age_scale = 1.0
	is_adult = true
	p_sprite.texture = tex("dog_adult_0")
	p_sprite.visible = true
	event_name = ""
	lbl_title.text = "LAST OF THE PACK"
	lbl_prompt.text = "An African wild dog's journey       Press ENTER"
	lbl_banner.text = ""
	lbl_info.text = ""
	lbl_dist.text = ""

func _update_title(delta):
	# gently trot the hero dog on the spot
	p_frame_t += delta
	var f = 0 if int(p_frame_t * 4) % 2 == 0 else 1
	p_sprite.texture = tex("dog_adult_" + str(f))
	p_depth = 0.75
	_place_sprite(p_sprite, p_wx, p_depth, 0.0, age_scale, false)

# ============================================================================
#  INTRO — travelling as a pup with the pack, then the hunters come.
# ============================================================================
func _start_intro():
	phase = PHASE_INTRO
	_clear_entities()
	p_wx = 0.0
	p_depth = 0.55
	p_jy = 0.0
	p_vy = 0.0
	p_on_ground = true
	p_facing = 1
	hunger = 100.0
	hp = MAX_HP
	age = 0.0
	age_scale = 0.6
	is_adult = false
	invuln = 0.0
	intro_t = 0.0
	intro_state = "roam"
	intro_kills = 0
	season_time = 0.0
	checkpoint = {"event": "intro"}
	# generate some scenery
	frontier = -400.0
	back_frontier = 0.0
	_generate_props(1200.0)
	# spawn the pack (pup littermates) around the player — each roams on its own
	var offs = [-75, -40, 45, 85]
	for i in range(offs.size()):
		var e = _spawn("packdog", p_wx + offs[i], rand_range(0.35, 0.9), "dog_pup_0")
		e.data = {
			"mode": "follow", "bob": rand_range(0.0, 6.28), "fade": 0.0,
			"turn": rand_range(0.3, 1.5), "tdepth": rand_range(0.3, 0.9),
			"tint": PACK_TINTS[i % PACK_TINTS.size()]
		}
		e.vx = rand_range(-20.0, 20.0)
		e.hp = 1
	lbl_title.text = ""
	lbl_prompt.text = ""
	lbl_info.text = ""
	lbl_dist.text = ""
	_banner("The pack roams the open plains...  (Arrows move, run with SHIFT)", 6.0)

func _update_intro(delta):
	intro_t += delta
	_handle_movement(delta, false)
	_age_visual()
	_update_player_sprite(delta)
	_update_entities(delta)

	if intro_state == "roam":
		if intro_t >= INTRO_ROAM:
			intro_state = "attack"
			intro_t = 0.0
			# hunters arrive from the right
			for i in range(2):
				var h = _spawn("human", p_wx + 260 + i * 60, rand_range(0.45, 0.75), "human_0")
				h.hp = HUMAN_HP
				h.cd = 1.0 + i * 0.5
				h.data = {"flash": 0.0}
			cam_shake = 1.0
			play_sfx("gunshot")
			_banner("HUNTERS!  They open fire on the pack!", 5.0)
	elif intro_state == "attack":
		# kill pack members one by one
		var want = int(intro_t / 2.0) + 1
		if intro_kills < want:
			_kill_next_packdog()
		if intro_t >= INTRO_ATTACK:
			intro_state = "flee"
			intro_t = 0.0
			_banner("You are the last pup.  RUN!  (hold SHIFT, dodge with SPACE)", 6.0)
	elif intro_state == "flee":
		if intro_t >= INTRO_FLEE:
			_enter_desert()

	_cull_entities()

func _kill_next_packdog():
	for e in entities:
		if e.type == "packdog" and e.data.mode == "follow":
			e.data.mode = "dead"
			e.data.fade = 0.0
			play_sfx("yelp")
			intro_kills += 1
			cam_shake = max(cam_shake, 0.6)
			return

# ============================================================================
#  DESERT — the open-world survival journey.
# ============================================================================
func _enter_desert():
	phase = PHASE_DESERT
	_clear_entities()
	p_wx = 0.0
	p_depth = 0.6
	p_jy = 0.0
	p_vy = 0.0
	p_on_ground = true
	hunger = 90.0
	hp = MAX_HP
	invuln = 0.0
	season_time = 0.0
	prey_timer = 3.0
	event_timer = 18.0
	event_name = ""
	p_trapped = false
	trap_struggle = 0.0
	trap_dmg_timer = 0.0
	frontier = -400.0
	_generate_props(1400.0)
	_save_checkpoint("")
	_banner("Alone in the desert. Hunt to survive. Grow strong. Find a new pack.", 7.0)

func _update_desert(delta):
	# survival clocks
	season_time += delta
	age += delta
	_age_visual()

	_handle_movement(delta, true)
	_update_player_sprite(delta)

	# hunger
	var drain = HUNGER_BASE
	if p_running and p_moving:
		drain += HUNGER_RUN
	drain *= heat_mult()
	if event_name == "heatwave":
		drain *= 2.2
	elif event_name == "sandstorm":
		drain *= 1.5
	elif event_name == "disease":
		drain *= 1.9
	hunger -= drain * delta
	if hunger <= 0.0:
		hunger = 0.0
		starve_timer += delta
		if starve_timer >= STARVE_TICK:
			starve_timer = 0.0
			_damage_player(1, "starvation")
	else:
		starve_timer = 0.0

	# passive HP regen once well fed (disease shuts it down)
	if hunger > 60.0 and hp < MAX_HP and event_name != "disease":
		regen_timer += delta
		if regen_timer >= REGEN_TIME:
			regen_timer = 0.0
			hp += 1
			play_sfx("blip", -6.0)
	else:
		regen_timer = 0.0

	# low-hunger heartbeat
	if hunger < 20.0:
		hb_timer += delta
		if hb_timer >= 1.1:
			hb_timer = 0.0
			play_sfx("heartbeat", -8.0)

	# spawning + events
	_generate_props(p_wx + 700.0)
	_spawn_prey(delta)
	_update_events(delta)
	_update_entities(delta)
	_cull_entities()
	_update_hud_text()

	# win
	if p_wx >= GOAL_X and is_adult:
		_start_win()

func _age_visual():
	age_scale = lerp(0.6, 1.0, clamp(age / AGE_ADULT, 0.0, 1.0))
	is_adult = age >= AGE_ADULT

# ============================================================================
#  Player movement & sprite
# ============================================================================
func _handle_movement(delta, allow_depth):
	if p_trapped:
		# the wire holds you fast — only struggling (B/V) matters now
		p_moving = false
		p_running = false
		p_jy = 0.0
		p_vy = 0.0
		p_on_ground = true
		if attack_cd > 0.0: attack_cd -= delta
		if attack_timer > 0.0: attack_timer -= delta
		return
	var mv = 0
	if Input.is_key_pressed(KEY_LEFT): mv -= 1
	if Input.is_key_pressed(KEY_RIGHT): mv += 1
	p_running = Input.is_key_pressed(KEY_SHIFT) and mv != 0
	p_moving = mv != 0
	var spd = RUN if p_running else WALK
	p_wx += mv * spd * delta
	if mv != 0:
		p_facing = mv

	if allow_depth or true:
		var dz = 0
		if Input.is_key_pressed(KEY_UP): dz -= 1     # step back -> smaller
		if Input.is_key_pressed(KEY_DOWN): dz += 1   # step forward -> bigger
		p_depth = clamp(p_depth + dz * DEPTH_SPEED * delta, 0.08, 1.0)

	# jump physics
	if not p_on_ground:
		p_vy -= GRAV * delta
		p_jy += p_vy * delta
		if p_jy <= 0.0:
			p_jy = 0.0
			p_vy = 0.0
			p_on_ground = true
			play_sfx("step", -12.0)

	if attack_cd > 0.0: attack_cd -= delta
	if attack_timer > 0.0: attack_timer -= delta

func _update_player_sprite(delta):
	var setn = "dog_adult" if age >= AGE_ADULT * 0.5 else "dog_pup"
	var key = setn + "_0"
	if not p_on_ground:
		key = setn + "_jump"
	elif p_moving:
		p_frame_t += delta * (10.0 if p_running else 6.0)
		key = setn + "_" + str(int(p_frame_t) % 2)
	else:
		key = setn + "_0"
	p_sprite.texture = tex(key)
	var lunge = 0.0
	if attack_timer > 0.0:
		lunge = 4.0 * p_facing
	_place_sprite(p_sprite, p_wx + lunge, p_depth, p_jy, age_scale, p_facing < 0)
	p_sprite.z_index = int(p_depth * 100) + 1

func _place_sprite(spr, wx, depth, jy, extra_scale, flip):
	var sc = dscale(depth) * extra_scale
	spr.scale = Vector2(sc, sc)
	var h = spr.texture.get_height() * sc
	spr.position = Vector2(round(wx), round(screen_y(depth) - h * 0.5 - jy))
	spr.flip_h = flip

# ============================================================================
#  Attack
# ============================================================================
func _do_attack():
	if attack_cd > 0.0:
		return
	if p_trapped:
		# mash to tear free of the snare
		attack_cd = 0.10
		trap_struggle += 1.0
		play_sfx("bite", -8.0)
		cam_shake = max(cam_shake, 0.25)
		if trap_struggle >= TRAP_STRUGGLE:
			_free_from_trap()
		return
	attack_cd = ATTACK_CD
	attack_timer = ATTACK_ACTIVE
	play_sfx("bite")
	var n = entities.size()
	for idx in range(n):
		var e = entities[idx]
		if e.dead:
			continue
		if _is_attackable(e.type):
			var dx = e.wx - p_wx
			if abs(dx) <= ATTACK_REACH and abs(e.depth - p_depth) <= 0.18:
				_hit_entity(e, dx)

func _is_attackable(type):
	return (type == "rat" or type == "gazelle" or type == "impala"
		or type == "wolf" or type == "human" or type == "lion" or type == "hyena")

func _hit_entity(e, dx):
	if e.type == "rat":
		e.dead = true
		_eat(FOOD_RAT)
	elif e.type == "gazelle":
		e.hp -= 1
		e.wx += sign(dx) * 8.0
		e.data.alert = 2.5
		if e.hp <= 0:
			e.dead = true
			_eat(FOOD_GAZELLE)
	elif e.type == "impala":
		e.hp -= 1
		e.wx += sign(dx) * 8.0
		if e.hp <= 0:
			e.dead = true
			_eat(FOOD_IMPALA)
	elif e.type == "wolf" or e.type == "hyena" or e.type == "lion":
		e.hp -= 1
		e.wx += sign(dx) * 10.0    # knockback
		if e.hp <= 0:
			e.dead = true
	elif e.type == "human":
		e.hp -= 1
		e.wx += sign(dx) * 6.0
		if e.hp <= 0:
			e.dead = true

func _free_from_trap():
	p_trapped = false
	trap_struggle = 0.0
	trap_dmg_timer = 0.0
	_despawn_type("trap")
	play_sfx("yelp", -4.0)
	_banner("You tear free of the wire, bloodied but alive.", 4.0)
	_end_event()

func _eat(amount):
	hunger = min(100.0, hunger + amount)
	play_sfx("eat")

# ============================================================================
#  Prey spawning
# ============================================================================
func _count_prey():
	return _count("rat") + _count("gazelle") + _count("impala")

func _spawn_prey(delta):
	prey_timer -= delta
	if prey_timer > 0.0:
		return
	prey_timer = rand_range(PREY_MIN, PREY_MAX) * spawn_interval_mult()
	if event_name == "duststorm" or event_name == "coldsnap":
		prey_timer *= 1.5
	if event_name == "sandstorm":
		return                      # nothing moves in a sandstorm
	if _count_prey() >= MAX_PREY:
		return
	var side = 1 if randf() < 0.6 else -1
	var wx = p_wx + side * rand_range(200.0, 320.0)
	var roll = randf()
	if roll < 0.46:
		var r = _spawn("rat", wx, rand_range(0.2, 0.95), "rat_0")
		r.hp = 1
		r.vx = rand_range(-12.0, 12.0)
		r.data = {"turn": rand_range(1.0, 3.0)}
	elif roll < 0.78:
		var g = _spawn("gazelle", wx, rand_range(0.2, 0.95), "gazelle_0")
		g.hp = GAZELLE_HP
		g.vx = rand_range(-14.0, 14.0)
		g.data = {"turn": rand_range(1.5, 3.5), "alert": 0.0,
			"stam": GAZELLE_STAM, "rest": GAZELLE_REST}
	else:
		var im = _spawn("impala", wx, rand_range(0.2, 0.95), "impala_0")
		im.hp = IMPALA_HP
		im.vx = rand_range(-12.0, 12.0)
		im.data = {"turn": rand_range(1.5, 3.5)}
		im.cd = 0.6

# ============================================================================
#  Events
# ============================================================================
func _hostile_type(evt):
	if evt == "humans": return "human"
	if evt == "wolves": return "wolf"
	if evt == "lions": return "lion"
	if evt == "hyenas": return "hyena"
	return ""

func _kill_banner(evt):
	if evt == "humans": return "The hunters lie still. You survived... this time."
	if evt == "wolves": return "The rival pack is driven off!"
	if evt == "lions": return "You brought down a lion. Almost nothing ever does."
	if evt == "hyenas": return "The hyenas scatter. Your kill is your own."
	return "The danger passes."

func _escape_banner(evt):
	if evt == "humans": return "You lost the hunters in the dunes."
	if evt == "wolves": return "You outran the rival pack."
	if evt == "lions": return "The lion gives up the chase. You are lucky to breathe."
	if evt == "hyenas": return "The hyenas fall behind, cackling."
	return "You escaped."

func _update_events(delta):
	if event_name == "":
		event_timer -= delta
		if event_timer <= 0.0:
			_trigger_random_event()
		return

	event_time -= delta

	# --- snare: only struggling frees you ---
	if event_name == "trap":
		trap_dmg_timer += delta
		if trap_dmg_timer >= TRAP_DMG_TICK:
			trap_dmg_timer = 0.0
			_damage_player(1, "a poacher's snare")
		return

	# --- pursuing hostiles: kill them all, or open enough distance ---
	var ht = _hostile_type(event_name)
	if ht != "":
		if _count(ht) == 0:
			_banner(_kill_banner(event_name), 4.0)
			_end_event()
		else:
			if _nearest_dist(ht) > ESCAPE_DIST:
				flee_timer += delta
				if flee_timer > 2.0:
					_despawn_type(ht)
					if event_name == "humans":
						_despawn_type("bullet")
					_banner(_escape_banner(event_name), 4.0)
					_end_event()
			else:
				flee_timer = 0.0
		return

	# --- timed weather / disease events ---
	if event_time <= 0.0:
		if event_name == "bushfire":
			_despawn_type("fire")
			_banner("The fire burns itself out behind you.", 4.0)
		elif event_name == "sandstorm":
			_banner("The sand settles. You can see again.", 4.0)
		elif event_name == "disease":
			_banner("The sickness passes. You are gaunt but alive.", 4.0)
		_end_event()

func _trigger_random_event():
	var roll = randf()
	if roll < 0.13:
		_trigger_event("humans")
	elif roll < 0.24:
		_trigger_event("wolves")
	elif roll < 0.34:
		_trigger_event("lions")
	elif roll < 0.44:
		_trigger_event("hyenas")
	elif roll < 0.55:
		_trigger_event("trap")
	elif roll < 0.66:
		_trigger_event("sandstorm")
	elif roll < 0.74:
		_trigger_event("bushfire")
	elif roll < 0.82:
		_trigger_event("disease")
	elif roll < 0.92:
		_trigger_event("heatwave")
	elif roll < 0.96:
		_trigger_event("duststorm")
	else:
		_trigger_event("coldsnap")

func _trigger_event(type):
	event_name = type
	flee_timer = 0.0
	if type == "heatwave":
		event_time = 22.0
		_banner("HEATWAVE!  The climate turns cruel — hunger burns away.", 5.0)
	elif type == "duststorm":
		event_time = 18.0
		_banner("A dust storm rolls in. Prey goes to ground.", 5.0)
	elif type == "coldsnap":
		event_time = 20.0
		_banner("A cold snap grips the plain. The hunt grows lean.", 5.0)
	elif type == "sandstorm":
		event_time = 20.0
		_banner("SANDSTORM! You are blind. Keep moving.", 5.0)
	elif type == "disease":
		event_time = 45.0
		_banner("Distemper burns through you. You cannot heal, and hunger bites deeper.", 6.0)
	elif type == "trap":
		event_time = 999.0
		_save_checkpoint("trap")
		p_trapped = true
		trap_struggle = 0.0
		trap_dmg_timer = 0.0
		var tr = _spawn("trap", p_wx + 2, p_depth, "trap")
		tr.hp = 1
		play_sfx("yelp")
		cam_shake = 1.0
		_banner("A POACHER'S SNARE bites into your leg! Mash B / V to tear free!", 6.0)
	elif type == "bushfire":
		event_time = 30.0
		_save_checkpoint("bushfire")
		for i in range(5):
			var fdep = 0.12 + i * 0.21
			var fe = _spawn("fire", p_wx - 280.0, fdep, "fire_0")
			fe.hp = 999
		_banner("BUSHFIRE! A wall of flame is coming. RUN — go right!", 6.0)
	elif type == "lions":
		event_time = 999.0
		_save_checkpoint("lions")
		var l = _spawn("lion", p_wx + 230 * (1 if randf() < 0.5 else -1), rand_range(0.4, 0.8), "lion_0")
		l.hp = LION_HP
		l.cd = 1.0
		play_sfx("growl")
		cam_shake = 0.6
		_banner("A LION! It kills dogs like you for sport. RUN.", 5.0)
	elif type == "hyenas":
		event_time = 999.0
		_save_checkpoint("hyenas")
		var hcount = 2 + (randi() % 2)
		for i in range(hcount):
			var hy = _spawn("hyena", p_wx + (170 + i * 55) * (1 if randf() < 0.5 else -1), rand_range(0.3, 0.85), "hyena_0")
			hy.hp = HYENA_HP
			hy.cd = rand_range(0.5, 1.3)
		play_sfx("growl", -3.0)
		_banner("Hyenas! They will rob you of every mouthful. Drive them off or run.", 5.0)
	elif type == "humans":
		event_time = 999.0
		_save_checkpoint("humans")
		for i in range(2):
			var h = _spawn("human", p_wx + (200 + i * 70) * (1 if randf() < 0.5 else -1), rand_range(0.45, 0.8), "human_0")
			h.hp = HUMAN_HP
			h.cd = 1.2 + i * 0.6
			h.data = {"flash": 0.0}
		play_sfx("gunshot")
		cam_shake = 0.8
		_banner("POACHERS!  Guns drawn. Flee — or die.", 5.0)
	elif type == "wolves":
		event_time = 999.0
		_save_checkpoint("wolves")
		var count = 2 + (randi() % 2)
		for i in range(count):
			var w = _spawn("wolf", p_wx + (150 + i * 50) * (1 if randf() < 0.5 else -1), rand_range(0.3, 0.85), "wolf_0")
			w.hp = WOLF_HP
			w.cd = rand_range(0.4, 1.2)
		play_sfx("growl")
		_banner("A rival pack ambushes you!  Fight or flee!", 5.0)

func _end_event():
	event_name = ""
	event_time = 0.0
	flee_timer = 0.0
	event_timer = rand_range(EVENT_MIN, EVENT_MAX)

# ============================================================================
#  Entity update dispatch
# ============================================================================
func _update_entities(delta):
	var n = entities.size()
	for idx in range(n):
		var e = entities[idx]
		if e.dead and e.type != "packdog":
			continue
		e.t += delta
		if e.type == "rat":
			_update_rat(e, delta)
		elif e.type == "gazelle":
			_update_gazelle(e, delta)
		elif e.type == "impala":
			_update_impala(e, delta)
		elif e.type == "human":
			_update_human(e, delta)
		elif e.type == "wolf":
			_update_predator(e, delta, WOLF_SPEED, WOLF_BITE_CD, 1, "wolf", 0.0, "the rival pack")
		elif e.type == "lion":
			_update_predator(e, delta, LION_SPEED, LION_BITE_CD, 2, "lion", 0.0, "a lion")
		elif e.type == "hyena":
			_update_predator(e, delta, HYENA_SPEED, HYENA_BITE_CD, 1, "hyena", HYENA_STEAL, "hyenas")
		elif e.type == "bullet":
			_update_bullet(e, delta)
		elif e.type == "packdog":
			_update_packdog(e, delta)
		elif e.type == "fire":
			_update_fire(e, delta)
		elif e.type == "trap":
			_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("trap"), false)
			e.sprite.z_index = int(e.depth * 100) + 1
		elif e.type == "prop":
			_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale(e.type) * e.sc, false)
			e.sprite.z_index = int(e.depth * 100)

func _update_rat(e, delta):
	# wander with occasional turns; flee the player when close
	e.data.turn -= delta
	if e.data.turn <= 0.0:
		e.data.turn = rand_range(1.0, 3.0)
		e.vx = rand_range(-14.0, 14.0)
		e.depth = clamp(e.depth + rand_range(-0.08, 0.08), 0.2, 0.98)
	var dx = p_wx - e.wx
	if abs(dx) < 70.0 and abs(e.depth - p_depth) < 0.3:
		e.vx = -sign(dx) * 46.0            # flee
	var slow = 0.6 if event_name == "duststorm" else 1.0
	e.wx += e.vx * slow * delta
	if e.vx != 0: e.facing = 1 if e.vx > 0 else -1
	var f = int(e.t * 8) % 2
	e.sprite.texture = tex("rat_" + str(f))
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("rat"), e.facing < 0)
	e.sprite.z_index = int(e.depth * 100)

func _update_human(e, delta):
	var dx = p_wx - e.wx
	e.facing = 1 if dx > 0 else -1
	if abs(dx) > HUMAN_RANGE:
		e.wx += sign(dx) * HUMAN_SPEED * delta
		e.depth = clamp(e.depth + sign(p_depth - e.depth) * 0.15 * delta, 0.1, 1.0)
	else:
		e.cd -= delta
		if e.cd <= 0.0:
			e.cd = HUMAN_FIRE_CD
			_fire_bullet(e)
			e.data.flash = 0.12
	if e.data.flash > 0.0:
		e.data.flash -= delta
		e.sprite.texture = tex("human_shoot")
	else:
		e.sprite.texture = tex("human_0")
	# human base sprite faces LEFT, so flip when facing right
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("human"), e.facing > 0)
	e.sprite.z_index = int(e.depth * 100)

func _fire_bullet(shooter):
	var dir = 1 if p_wx > shooter.wx else -1
	var b = _spawn("bullet", shooter.wx + dir * 8, shooter.depth, "bullet")
	b.vx = dir * BULLET_SPEED
	b.facing = dir
	b.data = {"life": 4.0}
	play_sfx("gunshot", -3.0)
	cam_shake = max(cam_shake, 0.5)

func _update_bullet(e, delta):
	e.wx += e.vx * delta
	e.data.life -= delta
	if e.data.life <= 0.0:
		e.dead = true
	# hit test: same depth band, close x, and player not jumping over it
	if abs(e.wx - p_wx) < 9.0 and abs(e.depth - p_depth) < 0.16 and p_jy < 18.0:
		e.dead = true
		_damage_player(2, "gunfire")
	_place_sprite(e.sprite, e.wx, e.depth, 6.0, base_scale("bullet"), e.facing < 0)
	e.sprite.z_index = int(e.depth * 100) + 2

func _update_predator(e, delta, speed, bite_cd, dmg, prefix, steal, reason):
	# shared chase-and-bite AI for wolves, lions and hyenas
	var dx = p_wx - e.wx
	e.facing = 1 if dx > 0 else -1
	if abs(dx) > 18.0 or abs(e.depth - p_depth) > 0.16:
		e.wx += sign(dx) * speed * delta
		e.depth = clamp(e.depth + sign(p_depth - e.depth) * 0.5 * delta, 0.1, 1.0)
		e.state = "chase"
	else:
		e.cd -= delta
		if e.cd <= 0.0:
			e.cd = bite_cd
			play_sfx("growl", -4.0)
			_damage_player(dmg, reason)
			if steal > 0.0 and hunger > 0.0:
				hunger = max(0.0, hunger - steal)   # hyenas rob your meal
	var f = int(e.t * 9) % 2
	e.sprite.texture = tex(prefix + "_" + str(f))
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale(e.type), e.facing < 0)
	e.sprite.z_index = int(e.depth * 100)

func _update_gazelle(e, delta):
	# Sprints faster than you can run, but burns stamina and must slow down.
	# Wild dogs are endurance hunters — outlast it.
	var dx = p_wx - e.wx
	if abs(dx) < 150.0 and abs(e.depth - p_depth) < 0.4:
		e.data.alert = 2.5
	if e.data.alert > 0.0:
		e.data.alert -= delta
		if e.data.stam > 0.0:
			e.data.stam -= delta
			e.vx = -sign(dx) * GAZELLE_SPRINT
		else:
			e.vx = -sign(dx) * GAZELLE_TIRED
			e.data.rest -= delta
			if e.data.rest <= 0.0:
				e.data.stam = GAZELLE_STAM
				e.data.rest = GAZELLE_REST
	else:
		e.data.turn -= delta
		if e.data.turn <= 0.0:
			e.data.turn = rand_range(1.5, 3.5)
			e.vx = rand_range(-18.0, 18.0)
			e.depth = clamp(e.depth + rand_range(-0.1, 0.1), 0.2, 0.98)
		e.data.stam = min(GAZELLE_STAM, e.data.stam + delta * 0.5)
	var slow = 0.6 if event_name == "duststorm" else 1.0
	e.wx += e.vx * slow * delta
	if e.vx != 0: e.facing = 1 if e.vx > 0 else -1
	var f = int(e.t * 10) % 2
	e.sprite.texture = tex("gazelle_" + str(f))
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("gazelle"), e.facing < 0)
	e.sprite.z_index = int(e.depth * 100)

func _update_impala(e, delta):
	# Slower than a gazelle, but it kicks back hard. Worth the most food.
	var dx = p_wx - e.wx
	var d = abs(dx)
	if d < 26.0 and abs(e.depth - p_depth) < 0.2:
		e.vx = 0.0
		e.cd -= delta
		if e.cd <= 0.0:
			e.cd = IMPALA_KICK_CD
			play_sfx("bite", -3.0)
			_damage_player(1, "an impala's kick")
	elif d < 140.0 and abs(e.depth - p_depth) < 0.4:
		e.vx = -sign(dx) * IMPALA_SPEED
	else:
		e.data.turn -= delta
		if e.data.turn <= 0.0:
			e.data.turn = rand_range(1.5, 3.5)
			e.vx = rand_range(-16.0, 16.0)
			e.depth = clamp(e.depth + rand_range(-0.1, 0.1), 0.2, 0.98)
	var slow = 0.6 if event_name == "duststorm" else 1.0
	e.wx += e.vx * slow * delta
	if e.vx != 0: e.facing = 1 if e.vx > 0 else -1
	var f = int(e.t * 9) % 2
	e.sprite.texture = tex("impala_" + str(f))
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("impala"), e.facing < 0)
	e.sprite.z_index = int(e.depth * 100)

func _update_fire(e, delta):
	e.wx += FIRE_SPEED * delta
	if p_wx < e.wx + 14.0 and p_wx > e.wx - 260.0 and abs(e.depth - p_depth) < 0.34:
		_damage_player(1, "the bushfire")
	var f = int(e.t * 12) % 2
	e.sprite.texture = tex("fire_" + str(f))
	_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("fire"), false)
	e.sprite.z_index = int(e.depth * 100) + 3

func _update_packdog(e, delta):
	if e.data.mode == "dead":
		# slump and fade
		e.data.fade += delta
		var m = clamp(1.0 - e.data.fade * 0.6, 0.0, 1.0)
		e.sprite.modulate = Color(0.6, 0.45, 0.4, m)
		_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("packdog") * 0.6, e.facing < 0)
		e.sprite.z_index = int(e.depth * 100)
		if m <= 0.0:
			e.dead = true
			e.sprite.visible = false
		return

	e.sprite.modulate = e.data.tint

	if e.data.mode == "follow":
		# Each littermate has its own wandering AI: it roams freely in x and in
		# depth, and is only pulled back when it strays too far from you.
		e.data.turn -= delta
		if e.data.turn <= 0.0:
			e.data.turn = rand_range(0.7, 2.2)
			e.vx = rand_range(-30.0, 30.0)
			e.data.tdepth = clamp(e.data.tdepth + rand_range(-0.28, 0.28), 0.25, 0.95)
		var dx = p_wx - e.wx
		if abs(dx) > 120.0:                       # strayed — trot back toward the pack
			e.vx = sign(dx) * rand_range(60.0, 85.0)
			e.data.turn = min(e.data.turn, 0.6)
		e.wx += e.vx * delta
		var dd = e.data.tdepth - e.depth
		if abs(dd) > 0.01:
			e.depth = clamp(e.depth + sign(dd) * 0.28 * delta, 0.2, 0.98)
		var mvg = abs(e.vx) > 4.0
		if mvg:
			e.facing = 1 if e.vx > 0 else -1
			e.data.bob += delta * 6.0
		var jy = (abs(sin(e.data.bob)) * 2.0) if mvg else 0.0
		var f = (int(e.data.bob) % 2) if mvg else 0
		e.sprite.texture = tex("dog_pup_" + str(f))
		_place_sprite(e.sprite, e.wx, e.depth, jy, base_scale("packdog") * 0.6, e.facing < 0)
		e.sprite.z_index = int(e.depth * 100)
	elif e.data.mode == "approach":
		var dx2 = p_wx - e.wx
		if abs(dx2) > 45.0:
			e.wx += sign(dx2) * 55.0 * delta
			e.data.bob += delta * 6.0
		e.facing = 1 if dx2 > 0 else -1
		var jy2 = abs(sin(e.data.bob)) * 3.0
		e.sprite.texture = tex("dog_adult_" + str(int(e.data.bob) % 2))
		_place_sprite(e.sprite, e.wx, e.depth, jy2, base_scale("packdog"), e.facing < 0)
		e.sprite.z_index = int(e.depth * 100)

# ============================================================================
#  Entity utilities
# ============================================================================
func _spawn(type, wx, depth, tex_key):
	var s = Sprite.new()
	s.texture = tex(tex_key)
	s.centered = true
	world.add_child(s)
	var e = {
		"type": type, "wx": wx, "depth": depth, "jy": 0.0, "vy": 0.0,
		"vx": 0.0, "hp": 1, "sprite": s, "facing": -1, "t": 0.0,
		"state": "idle", "cd": 0.0, "dead": false, "sc": 1.0, "data": {}
	}
	entities.append(e)
	return e

func _count(type):
	var c = 0
	for e in entities:
		if e.type == type and not e.dead:
			c += 1
	return c

func _nearest_dist(type):
	var best = 1e9
	for e in entities:
		if e.type == type and not e.dead:
			best = min(best, abs(e.wx - p_wx))
	return best

func _despawn_type(type):
	for e in entities:
		if e.type == type:
			e.dead = true

func _cull_entities():
	var i = entities.size() - 1
	while i >= 0:
		var e = entities[i]
		var behind = e.wx < p_wx - 560.0 or e.wx > p_wx + 900.0
		if e.type == "prop" or e.type == "rat" or e.type == "gazelle" or e.type == "impala":
			if behind:
				e.dead = true
		if e.dead:
			if is_instance_valid(e.sprite):
				e.sprite.queue_free()
			entities.remove(i)
		i -= 1

func _clear_entities():
	for e in entities:
		if is_instance_valid(e.sprite):
			e.sprite.queue_free()
	entities = []

# ============================================================================
#  Props / scenery
# ============================================================================
func _generate_props(until_x):
	while frontier < until_x:
		frontier += rand_range(55.0, 150.0)
		if randf() < 0.55:
			var keys = ["cactus", "rock", "bush", "rock", "bush"]
			var k = keys[randi() % keys.size()]
			var e = _spawn("prop", frontier, rand_range(0.12, 0.98), k)
			e.sc = rand_range(0.8, 1.3)
			_place_sprite(e.sprite, e.wx, e.depth, 0.0, base_scale("prop") * e.sc, randf() < 0.5)
			e.sprite.z_index = int(e.depth * 100)

# ============================================================================
#  Damage / death / respawn
# ============================================================================
func _damage_player(amount, reason):
	if invuln > 0.0 and reason != "starvation":
		return
	hp -= amount
	invuln = 0.9
	hurt_flash = 0.5
	cam_shake = max(cam_shake, 0.7)
	play_sfx("yelp")
	if hp <= 0:
		hp = 0
		_on_death(reason)

func _on_death(reason):
	phase = PHASE_GAMEOVER
	death_reason = reason
	play_sfx("death")
	lbl_title.text = "YOU DIED"
	lbl_banner.text = "Killed by " + reason + "."
	lbl_prompt.text = "Press ENTER to return to the last checkpoint"
	lbl_info.text = ""
	lbl_dist.text = ""

func _save_checkpoint(evt):
	checkpoint = {
		"wx": p_wx, "depth": p_depth, "hunger": hunger, "hp": hp,
		"age": age, "season_time": season_time, "event": evt
	}

func _respawn():
	if checkpoint.empty():
		_enter_desert()
		return
	if checkpoint.get("event", "") == "intro":
		_start_intro()
		return
	phase = PHASE_DESERT
	_despawn_type("human")
	_despawn_type("wolf")
	_despawn_type("lion")
	_despawn_type("hyena")
	_despawn_type("bullet")
	_despawn_type("fire")
	_despawn_type("trap")
	p_trapped = false
	trap_struggle = 0.0
	trap_dmg_timer = 0.0
	p_wx = checkpoint.wx
	p_depth = checkpoint.depth
	hunger = checkpoint.hunger
	hp = max(1, int(checkpoint.hp))
	age = checkpoint.age
	season_time = checkpoint.season_time
	p_jy = 0.0
	p_vy = 0.0
	p_on_ground = true
	invuln = 1.2
	event_name = ""
	event_timer = 6.0
	lbl_title.text = ""
	lbl_prompt.text = ""
	_age_visual()
	# restart the event that killed us, if any
	var evt = checkpoint.event
	if evt == "humans" or evt == "wolves" or evt == "lions" or evt == "hyenas" \
			or evt == "trap" or evt == "bushfire":
		_banner("You return to the danger. Survive it this time.", 4.0)
		_trigger_event(evt)
	else:
		_banner("You press on across the sands.", 3.0)

# ============================================================================
#  WIN
# ============================================================================
func _start_win():
	phase = PHASE_WIN
	_despawn_type("human")
	_despawn_type("wolf")
	_despawn_type("lion")
	_despawn_type("hyena")
	_despawn_type("bullet")
	_despawn_type("fire")
	play_sfx("win")
	# a new pack appears to greet you
	var offs = [140, 175, 210, 245]
	for i in range(offs.size()):
		var e = _spawn("packdog", p_wx + offs[i], rand_range(0.5, 0.8), "dog_adult_0")
		e.data = {
			"mode": "approach", "bob": rand_range(0.0, 6.0), "fade": 0.0,
			"turn": 1.0, "tdepth": 0.6, "tint": PACK_TINTS[i % PACK_TINTS.size()]
		}
	lbl_title.text = "A NEW PACK!"
	lbl_banner.text = "You survived the desert and grew strong. You will run with a pack again."
	lbl_prompt.text = "Press ENTER to return to the title"
	lbl_info.text = ""
	lbl_dist.text = ""

func _update_win(delta):
	_update_player_sprite(delta)
	_update_entities(delta)

# ============================================================================
#  HUD text + banners
# ============================================================================
func _banner(text, dur):
	lbl_banner.text = text
	banner_timer = dur

func _update_hud_text():
	var stage = "Pup"
	if age >= AGE_ADULT:
		stage = "Adult"
	elif age >= AGE_ADULT * 0.5:
		stage = "Juvenile"
	var meters = int(max(0.0, (GOAL_X - p_wx)) / 100.0)
	lbl_dist.text = "New pack: " + str(meters) + "m      [" + stage + "]"
	var weather = ""
	if event_name == "heatwave": weather = " - Heatwave!"
	elif event_name == "duststorm": weather = " - Dust storm"
	elif event_name == "sandstorm": weather = " - SANDSTORM!"
	elif event_name == "coldsnap": weather = " - Cold snap"
	elif event_name == "disease": weather = " - Distemper"
	elif event_name == "bushfire": weather = " - BUSHFIRE!"
	elif event_name == "trap": weather = " - SNARED!"
	elif event_name == "humans": weather = " - POACHERS!"
	elif event_name == "wolves": weather = " - Rival pack!"
	elif event_name == "lions": weather = " - LION!"
	elif event_name == "hyenas": weather = " - Hyenas!"
	lbl_info.text = season_name() + weather
