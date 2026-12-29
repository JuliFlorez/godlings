extends Power
class_name FoodRain
## Lluvia de comida: se desbloquea en la tienda y se desata desde el HUD o con su tecla (otra vez la
## misma la para). Gasta devoción y durante unos segundos caen frutas del cielo (ver Fruit): una para
## cada uno que tiene hambre, cerca de él, y si son pocos algunas más por la isla, para después. Es la
## comida del cielo de siempre (ver Feed) pero para todos a la vez. Después hay que esperar a que se
## recargue. No se apunta: mientras tanto se puede seguir agarrando aldeanos.

const COST := 25.0               # Devoción
const DURATION := 4.5
const COOLDOWN := 30.0
const LEAST := 5                 # Caen por lo menos estas...
const MOST := 24                 # ...y como mucho estas
const PECKISH := 0.6             # Ya cuenta como que tiene hambre (parte de VillagerHunger.HUNGRY_AT)
const NEAR := 28.0               # Cae así de cerca del que la va a comer

var _time_left := 0.0
var _cooldown := 0.0
var _queue: Array = []           # Lo que falta caer: [para quién (o null), cuándo (lo que queda)]
static var _wav: AudioStreamWAV

func _init() -> void:
	id = "foodrain"
	title = "Lluvia de comida"
	good = true
	accent = UiStyle.C_FRUIT
	aims = false   # No se apunta: cae para los que tienen hambre
	scares = false
	price = 170
	cost = COST
	tooltip = "Hacer llover comida"
	locked_tooltip = "Desbloqueala en la tienda (%d ofrendas)"
	need = "Desbloqueá la lluvia de comida en la tienda"
	unlocked_text = "¡Lluvia de comida desbloqueada! Hacela caer con %s"
	done = "Desbloqueada"
	shop = "Caen frutas del cielo: una para cada uno que tiene hambre. Gasta 25 de devoción."
	hint = "¡Llueve comida para los que tienen hambre! (−%d devoción) · %s para pararla."

func _can_arm() -> bool:
	if _cooldown > 0.0:
		Game.announce(tr("La lluvia de comida se está recargando (%d s)") % ceili(_cooldown), UiStyle.C_WARN)
		return false
	return true

func _on_armed(on: bool) -> void:
	if not on:
		_queue.clear()
		_cooldown = COOLDOWN
		return
	_time_left = DURATION
	_plan()
	_play_sound()
	Game.announce("¡Llueve comida!", UiStyle.C_FRUIT)

## Gasta la devoción al desatarla; si no alcanza, no la saca.
func set_armed(on: bool) -> void:
	if on and unlocked and not armed and _cooldown <= 0.0 and not Game.spend_devotion(COST):
		Game.announce("Devoción insuficiente", UiStyle.C_WARN)
		return
	super(on)

func recharge() -> float:
	return 1.0 - _cooldown / COOLDOWN

## Los que tienen hambre (los que ya van a comer algo, no).
static func hungry(tree: SceneTree) -> Array[Villager]:
	var out: Array[Villager] = []
	for node in tree.get_nodes_in_group("villager"):
		var v := node as Villager
		if v and v.is_alive() and not v.is_zombie() and v.food == null and v.hunger >= VillagerHunger.HUNGRY_AT * PECKISH:
			out.append(v)
	out.sort_custom(func(a: Villager, b: Villager) -> bool: return a.hunger > b.hunger)
	return out

## Reparte las frutas en el tiempo que dura.
func _plan() -> void:
	_queue.clear()
	var who := hungry(get_tree())
	var n := clampi(who.size(), LEAST, MOST)
	for i in n:
		_queue.append([who[i] if i < who.size() else null, DURATION * 0.9 * (i + randf()) / n])

func _process(dt: float) -> void:
	if not armed:
		_cooldown = maxf(0.0, _cooldown - dt)
		return
	_time_left -= dt
	for q: Array in _queue:
		q[1] -= dt
		if q[1] <= 0.0:
			_drop(q[0] if is_instance_valid(q[0]) else null)
	_queue = _queue.filter(func(q: Array) -> bool: return q[1] > 0.0)
	if _time_left <= 0.0:
		set_armed(false)

func _drop(v: Villager) -> void:
	var world := get_parent() as World
	if world == null or world.island_poly_global.is_empty():
		return
	var at := world._island_point()
	if v and v.is_idle():
		var close := v.ground_point() + Vector2(randf_range(-NEAR, NEAR), randf_range(-6.0, 6.0))
		if Geometry2D.is_point_in_polygon(close, world.island_poly_global):
			at = close
	var fruit := Fruit.new()
	fruit.meant_for = v
	world.props.add_child(fruit)
	fruit.drop_at(at)

func _play_sound() -> void:
	if _wav == null:
		_wav = _make_sound()
	var s := AudioStreamPlayer.new()
	s.stream = _wav
	s.volume_db = -11.0
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)

## Una escalerita de campanitas que baja.
static func _make_sound() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.4)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [1046.5, 880.0, 784.0, 659.3, 587.3, 523.3]
	for j in notes.size():
		var start := int(rate * 0.12 * j)
		for i in range(start, n):
			var t := float(i - start) / rate
			buf[i] += sin(TAU * notes[j] * t) * exp(-t * 6.0) * minf(1.0, t * 300.0) * 0.22
	return Synth.wav(buf, rate, 1.0)
