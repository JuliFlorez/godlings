extends Decoration
class_name Campfire
## La fogata: una decoración más (ver Decoration) alrededor de la que los aldeanos se juntan cuando
## cae la noche, antes de irse a dormir (ver evening y VillagerCamp). Sentados en ronda (ver SEATS)
## charlan por turnos (y se van queriendo un poco más), cada tanto alguno se para a bailar y otros se
## suman, y se cocinan los peces que trajeron los que fueron a pescar para la fogata (ver Roast y
## VillagerFish.try_fish_for_fire): cuando uno está listo se lo come el que tenga más hambre.
## Está siempre prendida, y de noche ilumina más que una antorcha. La lluvia del diluvio la apaga
## hasta que para, y quema como las antorchas (ver Decoration.burns). Los poderes la rompen (ver smash).

const GATHER_AT := 0.5            # Con la noche así de cerrada (ver Sky.night) se empiezan a juntar...
const EVENING := 45.0             # ...y a los tantos segundos de que salió la luna se van a dormir
## Dónde ponen los pies los que se sientan, desde la base. Es ancha y sin nadie adelante del todo: con
## lo cabezones que son, taparían el fuego
const SEATS: Array[Vector2] = [Vector2(-80, 4), Vector2(80, 4), Vector2(-56, -26), Vector2(56, -26),
		Vector2(-60, 36), Vector2(60, 36), Vector2(-20, -40), Vector2(20, -40)]
const NO_SLEEP := Vector2(75.0, 32.0)   # A menos de esto (a los costados, y para arriba o abajo) nadie se acuesta
const TALK_EVERY := Vector2(1.8, 3.4)   # Cada cuánto dice algo alguno
const TALK_TIME := 1.4
const LAUGH_ALONG := 0.4          # Si uno se ríe, cada uno de los otros capaz que también
const WARMTH := 2.0               # Lo que se quieren de más dos que charlan al lado del fuego
const DANCE_EVERY := Vector2(9.0, 16.0)
const DANCE_TIME := Vector2(5.0, 8.0)
const DANCE_JOIN := 0.4           # Cada uno de los otros, si anda contento, se suma al baile
const STICKS := 3                 # Los peces que entran al fuego a la vez
const SHARE_AT := 8.0             # Con esta hambre ya acepta un pescado
const CRACKLE_EVERY := Vector2(0.15, 0.9)
const HALF := Vector2(26.0, 10.0) # La mitad de lo que ocupa en el piso (en sus medidas; ver footprint_point)
const SMASH_FEAR := 8.0           # La rompió un poder: miedo para los que lo vieron
const CRACKLE_DB := -24.0
const CRACKLE_RATE := 22050

static var _crackle: AudioStreamWAV

var _seats := {}                  # Lugar (índice de SEATS) -> el aldeano que lo tiene (o va yendo)
var _talk_t := 1.0
var _dance_t := DANCE_EVERY.x
var _crackle_t := 0.0
var _sound: AudioStreamPlayer

func _init() -> void:
	kind = "campfire"

func _ready() -> void:
	super()
	if ghost:
		return
	add_to_group("campfire")
	add_to_group("breakable")   # (Ver smash)
	_sound = AudioStreamPlayer.new()
	_sound.stream = _crackle_sound()
	_sound.volume_db = CRACKLE_DB
	add_child(_sound)

func _process(dt: float) -> void:
	super(dt)
	if ghost:
		return
	_update_crackle(dt)
	var people := sitters()
	if people.is_empty() or not usable():
		return
	_update_talk(people, dt)
	_update_dance(people, dt)
	_update_food(people, dt)

## Es la hora de juntarse: desde que oscurece hasta un rato después de que sale la luna. (Al
## amanecer también está oscuro, pero ya no; y con la Luna de Sangre nadie tiene ganas.)
static func evening(sky: Node) -> bool:
	if sky == null or sky.blood_moon:
		return false
	if sky.is_night:
		return sky.clock < EVENING
	return sky.night >= GATHER_AT and sky.phase() > 0.5

## Prendida y en su lugar (no la están moviendo ni la quitaron).
func usable() -> bool:
	return is_in_group("campfire") and not moving and not is_queued_for_deletion() and _lit > 0.5

## Si acostado con los pies en p quedaría encima de alguna fogata (ver VillagerSleep).
static func blocks_sleep(tree: SceneTree, p: Vector2) -> bool:
	for f: Campfire in tree.get_nodes_in_group("campfire"):
		var d := (p - f.global_position - Vector2(0, LIFT)).abs()
		if d.x < NO_SLEEP.x and d.y < NO_SLEEP.y:
			return true
	return false

# ---- Romperse ----
func footprint_point(p: Vector2) -> Vector2:
	var base := door()
	var half := HALF * CAMPFIRE_SCALE
	return p.clamp(base - half, base + half)

## La rompe un poder: vuelan los troncos, las piedras y las brasas. Los de la ronda se levantan (ver
## VillagerCamp) y los peces que se asaban se pierden.
func smash(from: Vector2, force: float, burnt := 0.0) -> void:
	if not is_in_group("campfire") or moving:
		return
	for g: String in ["campfire", "torch", "breakable"]:
		remove_from_group(g)
	_lament("¡Se rompió la fogata!", SMASH_FEAR)
	HutDebris.burst_campfire(self, from, force, burnt, _lit > 0.5)
	queue_free()

# ---- La ronda ----
## Dónde se para v (su centro) para quedar en el lugar i.
func seat_spot(i: int, v: Villager) -> Vector2:
	return global_position + Vector2(0, LIFT) + SEATS[i] - Vector2(0, (Villager.FEET - 2.0) * v.scale.y)

## El lugar libre que le queda más cerca a v, o -1 (los que quedan afuera de la isla no cuentan).
func free_seat(v: Villager) -> int:
	_clean_seats()
	var best := -1
	var best_d := INF
	for i in SEATS.size():
		var spot := seat_spot(i, v)
		if _seats.has(i) or (v.island_poly.size() > 0 and not Geometry2D.is_point_in_polygon(spot, v.island_poly)):
			continue
		var d := spot.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = i
	return best

func take_seat(i: int, v: Villager) -> void:
	_seats[i] = v

func leave_seat(v: Villager) -> void:
	for i: int in _seats.keys():
		if is_same(_seats[i], v):
			_seats.erase(i)

## Los que ya están sentados (los que van yendo, no).
func sitters() -> Array[Villager]:
	_clean_seats()
	var out: Array[Villager] = []
	for v: Villager in _seats.values():
		if v._camp.sitting():
			out.append(v)
	return out

func _clean_seats() -> void:
	for i: int in _seats.keys():
		if not is_instance_valid(_seats[i]):
			_seats.erase(i)

## Sentado nomás: ni bailando, ni comiendo, ni festejando.
static func _just_sitting(v: Villager) -> bool:
	return v.food == null and v.activity.act == VillagerIdle.Act.SIT and not v.activity.ending

## Cada tanto alguno dice algo; el que lo escucha lo quiere un poco más.
func _update_talk(people: Array[Villager], dt: float) -> void:
	_talk_t -= dt
	if _talk_t > 0.0 or people.size() < 2:
		return
	_talk_t = randf_range(TALK_EVERY.x, TALK_EVERY.y)
	var able := people.filter(func(v: Villager) -> bool: return _just_sitting(v) and v.bubble_t <= 0.0)
	if able.is_empty():
		return
	var who: Villager = able.pick_random()
	var topic: Villager.Bubble = [Villager.Bubble.DOTS, Villager.Bubble.LAUGH, Villager.Bubble.MUSIC,
			Villager.Bubble.EXCLAIM, Villager.Bubble.QUESTION].pick_random()
	who.say(topic, TALK_TIME)
	var others := people.filter(func(v: Villager) -> bool: return v != who)
	if topic == Villager.Bubble.LAUGH:
		for o: Villager in others:
			if o.bubble_t <= 0.0 and randf() < LAUGH_ALONG:
				o.say(Villager.Bubble.LAUGH, TALK_TIME, false)
	var news := Relations.news(Relations.change(who, others.pick_random(), WARMTH))
	if news[0] != "":
		Game.say(news[0], get_global_transform_with_canvas().origin + Vector2(0, -70), news[1])

## Cada tanto uno que anda contento se para a bailar, y otros se suman al mismo compás.
func _update_dance(people: Array[Villager], dt: float) -> void:
	_dance_t -= dt
	if _dance_t > 0.0:
		return
	_dance_t = randf_range(DANCE_EVERY.x, DANCE_EVERY.y)
	var able := people.filter(func(v: Villager) -> bool:
		return _just_sitting(v) and v.mood_level() >= VillagerMood.Mood.CONTENT and v.tiredness < VillagerSleep.SLEEPY_AT)
	if able.is_empty():
		return
	able.shuffle()
	var time := randf_range(DANCE_TIME.x, DANCE_TIME.y)
	for i in able.size():
		if i == 0 or randf() < DANCE_JOIN:
			(able[i] as Villager).activity.play(VillagerIdle.Act.DANCE, time)

# ---- Los peces ----
func roasts() -> Array[Roast]:
	var out: Array[Roast] = []
	for c in get_children():
		if c is Roast and not c.is_queued_for_deletion():
			out.append(c)
	return out

## Cuántos peces más entran, contando los que alguien está pescando o trayendo.
func free_sticks() -> int:
	var n := STICKS - roasts().size()
	if not is_inside_tree():
		return n
	for v: Villager in get_tree().get_nodes_in_group("villager"):
		if v._fish.fire == self:
			n -= 1
	return n

## Pone un pez crudo en un palito, al lado del fuego.
func hang_fish() -> void:
	var taken := roasts().map(func(r: Roast) -> int: return r.slot)
	for i in STICKS:
		if not i in taken:
			var r := Roast.new()
			r.fire = self
			r.slot = i
			add_child(r)
			return

## Los peces se cocinan con la gente alrededor (así llegan a la noche). El que está listo es para el
## que tenga más hambre.
func _update_food(people: Array[Villager], dt: float) -> void:
	for r in roasts():
		r.cook(dt)
		if not r.available():
			continue
		var best: Villager = null
		for v in people:
			if _just_sitting(v) and v.hunger >= SHARE_AT and (best == null or v.hunger > best.hunger):
				best = v
		if best:
			best.go_eat(r)

# ---- El ruido ----
## De noche (o con gente alrededor) se la escucha crepitar.
func _update_crackle(dt: float) -> void:
	var night: float = _sky.night if _sky else 0.0
	if _lit < 0.5 or (night < GATHER_AT and _seats.is_empty()):
		return
	_crackle_t -= dt
	if _crackle_t <= 0.0:
		_crackle_t = randf_range(CRACKLE_EVERY.x, CRACKLE_EVERY.y)
		_sound.pitch_scale = randf_range(0.7, 1.5)
		_sound.play()

## Un chasquido de leña: dos o tres golpecitos de ruido muy cortos.
static func _crackle_sound() -> AudioStreamWAV:
	if _crackle == null:
		var samples := PackedFloat32Array()
		samples.resize(int(CRACKLE_RATE * 0.12))
		for i in samples.size():
			var t := float(i) / CRACKLE_RATE
			var env := 0.0
			for hit: Vector2 in [Vector2(0.0, 1.0), Vector2(0.035, 0.5), Vector2(0.07, 0.3)]:
				if t >= hit.x:
					env += hit.y * exp(-(t - hit.x) * 260.0)
			samples[i] = randf_range(-1.0, 1.0) * env
		_crackle = Synth.wav(samples, CRACKLE_RATE, 0.8)
	return _crackle

## Un pez en un palito al lado del fuego (ver Food). Crudo no se come; cocinado, es de cualquiera
## con hambre: el que está en la ronda se lo come en su lugar y el que viene de afuera, al costado.
class Roast extends Food:
	const COOK_TIME := 14.0
	const NUTRITION := 55.0           # Cocinado llena más que crudo (ver Fish.NUTRITION)
	const SIZE := 1.1
	## Dónde queda cada pez, desde la base de la fogata, y dónde está clavado su palito
	const SLOTS: Array[Vector2] = [Vector2(-23, -30), Vector2(23, -30), Vector2(-33, -17)]
	const STUCK: Array[Vector2] = [Vector2(-35, 4), Vector2(35, 4), Vector2(-42, 6)]
	const HAND := Vector2(13.0, -30.0)   # Comiéndoselo: adelante de él, desde los pies

	var fire: Campfire
	var slot := 0
	var cooked := 0.0                 # 0 crudo .. 1 listo
	var _eaten := 0.0

	func _init() -> void:
		nutrition = NUTRITION

	func _ready() -> void:
		add_to_group("food")
		position = Vector2(0, LIFT) + SLOTS[slot]

	func cook(dt: float) -> void:
		cooked = minf(1.0, cooked + dt / (COOK_TIME * (1.0 + slot * 0.35)))   # De a uno

	func available() -> bool:
		return cooked >= 1.0 and is_free() and fire.is_in_group("campfire") and not fire.moving

	func _process(dt: float) -> void:
		super(dt)
		var held := _in_hand()
		z_index = 1 if held else 0
		if held:
			var side := -1.0 if eater.rig and eater.rig.facing() < 0.0 else 1.0
			global_position = _feet(eater) + Vector2(HAND.x * side, HAND.y) * eater.scale.y
		else:
			position = Vector2(0, LIFT) + SLOTS[slot]
		queue_redraw()

	## Ya se lo están comiendo (mientras vienen a buscarlo sigue en el fuego).
	func _in_hand() -> bool:
		return _eaten > 0.0 and is_instance_valid(eater)

	static func _feet(v: Villager) -> Vector2:
		return v.global_position + Vector2(0, Villager.BODY_BOTTOM * v.scale.y)

	## La base de la fogata: para ese lado mira el que se lo come.
	func point() -> Vector2:
		return fire.global_position + Vector2(0, LIFT)

	func eat_spot(v: Villager) -> Vector2:
		if v._camp.sitting():
			return v.global_position   # Ya está en la ronda
		var side := 1.0 if v.global_position.x >= point().x else -1.0
		return point() + Vector2(side * 46.0, 4.0 - Villager.BODY_BOTTOM * v.scale.y)

	func nibble(progress: float) -> void:
		_eaten = clampf(progress, 0.0, 1.0)

	func finish_eating(v: Villager) -> void:
		v.add_mood(VillagerMood.MOOD_ROAST, "Comió pescado asado")
		super(v)

	func _lost_eater() -> void:
		_eaten = 0.0

	func _draw() -> void:
		var wood := Color(0.42, 0.26, 0.12)
		if _in_hand():
			draw_line(Vector2(0, 13), Vector2(0, -8), wood, 1.8, true)
		else:
			draw_line(STUCK[slot] - SLOTS[slot], Vector2(0, -3), wood, 1.8, true)
		Fish.paint(self, Vector2.ZERO, SIZE, -PI * 0.5 if _in_hand() else 0.0, 0.0, _eaten, cooked)
		if cooked >= 1.0 and not _in_hand():
			# Listo: sale humito
			for i in 2:
				var k := fposmod(World.anim_time * 0.6 + i * 0.5 + slot * 0.3, 1.0)
				draw_circle(Vector2(sin(k * 6.0 + i) * 2.5, -5.0 - k * 14.0), 1.5 + k * 1.5,
						Color(1, 1, 1, 0.35 * (1.0 - k)), true, -1.0, true)
