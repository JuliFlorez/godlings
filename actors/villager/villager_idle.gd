extends RefCounted
class_name VillagerIdle
## Los ratos libres: cuando un aldeano se queda quieto un rato (ver Villager._walk_ai) no se queda
## parado nomás, hace algo según cómo anda. Se sienta en la arena (y si está triste, se sienta
## bajoneado, con la cabeza gacha), se estira, bosteza tapándose la boca (con sueño), se rasca la
## cabeza, se queda mirando el horizonte con las manos atrás o, contento, se pone a bailar (y los
## amigos que andan cerca, a veces, se suman). Si pasa cerca un amigo, lo saluda con la mano y el
## otro le contesta. Si pasa algo (lo llaman a charlar, le da hambre, se asusta, lo agarrás...), lo
## deja y sigue con lo suyo. Cómo se ve cada cosa lo dibuja RigIdle.
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum Act { NONE, SIT, SULK, STRETCH, YAWN, SCRATCH, GAZE, WAVE, DANCE }

## Lo que dura cada uno (los que se repiten, entre x e y segundos), sin contar lo que tarda en
## terminar (OUTRO: levantarse, bajar los brazos).
const TIME := {
	Act.SIT: Vector2(7.0, 15.0), Act.SULK: Vector2(7.0, 14.0), Act.GAZE: Vector2(4.0, 8.0),
	Act.DANCE: Vector2(5.0, 8.0), Act.STRETCH: Vector2(2.6, 2.6), Act.YAWN: Vector2(2.4, 2.4),
	Act.SCRATCH: Vector2(1.8, 1.8), Act.WAVE: Vector2(1.8, 1.8),
}
const OUTRO := { Act.SIT: 0.6, Act.SULK: 0.7, Act.GAZE: 0.45, Act.DANCE: 0.4 }
const NOTHING := 1.5          # Peso de quedarse parado nomás (los demás, ver _weights)
const WAVE_RADIUS := 150.0    # Saluda a un amigo que pasa así de cerca...
const WAVE_MIN := 45.0        # ...(si está encima, no: ya están juntos)
const WAVE_COOL := Vector2(30.0, 60.0)   # ...y después de saludar a alguien, un rato no saluda
const WAVE_LOOK := 0.6        # Cada tanto se fija si pasa alguien
const WAVE_BACK := 0.35       # El otro le contesta un poquito después
const DANCE_JOIN := 130.0     # Los amigos que andan así de cerca capaz que se suman al baile...
const DANCE_JOIN_CHANCE := 0.5
const DANCE_BEAT := 2.2       # Golpes por segundo (ver RigIdle)
const DANCE_TURN := 4         # Se da vuelta cada tantos golpes
const SCRATCH_ASK := 0.5      # Rascándose la cabeza, a veces le sale un signo de pregunta
const TIRED_AT := 35.0        # Con este cansancio empieza a bostezar y a sentarse más

var act := Act.NONE
var t := 0.0                  # Segundos desde que empezó (negativo: todavía no arrancó, ver wave_back)
var length := 0.0             # Lo que dura (sin el final)
var ending := false           # Terminando (levantándose, bajando los brazos)...
var end_t := 0.0              # ...hace tanto
var vary := 0.0               # Para que no hagan todos lo mismo al mismo tiempo (ver RigIdle)
var _friend: Villager         # A quién saluda
var _wave_cool := 0.0
var _look := 0.0
var _beat := 0

var v: Villager

func _init(villager: Villager) -> void:
	v = villager
	_wave_cool = randf_range(0.0, WAVE_COOL.x)
	_look = randf() * WAVE_LOOK

## Está haciendo algo (se queda quieto en el lugar, ver Villager._walk_ai).
func busy() -> bool:
	return act != Act.NONE

## Se queda quieto un rato: capaz que hace algo mientras (si no, se queda parado nomás).
func start() -> void:
	if not _free():
		return
	var weights := _weights()
	var total := NOTHING
	for k: Act in weights:
		total += weights[k]
	var pick := randf() * total
	for k: Act in weights:
		pick -= weights[k]
		if pick < 0.0:
			_begin(k)
			if k == Act.DANCE:
				_call_dancers()
			return

## Con sueño, bosteza (ver VillagerSleep.update). false si ahora no puede (está en otra cosa).
func yawn() -> bool:
	if busy() or not _free() or v.is_child():
		return false
	_begin(Act.YAWN)
	return true

## Un amigo lo saludó: le contesta, un poquito después.
func wave_back(o: Villager) -> void:
	if busy() or not _free():
		return
	_friend = o
	_wave_cool = randf_range(WAVE_COOL.x, WAVE_COOL.y)
	_begin(Act.WAVE)
	t = -WAVE_BACK

## Un amigo se puso a bailar al lado: se suma, al mismo compás.
func join_dance(o: VillagerIdle) -> void:
	if busy() or not _free():
		return
	_begin(Act.DANCE)
	t = o.t
	length = o.length
	_beat = floori(t * DANCE_BEAT / DANCE_TURN)
	v.rig.set_facing_left(o.v.global_position.x < v.global_position.x)   # Mirando al que empezó

## Lo deja de una (lo agarraron, se asustó, lo llamaron...): el esqueleto se acomoda solo.
func stop() -> void:
	act = Act.NONE
	ending = false
	_friend = null

func update(dt: float) -> void:
	_wave_cool = maxf(0.0, _wave_cool - dt)
	if act == Act.NONE:
		_look -= dt
		if _look <= 0.0:
			_look = WAVE_LOOK
			_look_for_friend()
		return
	if not _free():
		stop()
		return
	t += dt
	if t < 0.0:
		return
	match act:
		Act.WAVE:
			if is_instance_valid(_friend):
				v.rig.set_facing_left(_friend.global_position.x < v.global_position.x)
		Act.DANCE:
			# Cada tantos golpes se da vuelta (y sigue bailando para el otro lado)
			var beat := floori(t * DANCE_BEAT / DANCE_TURN)
			if beat != _beat and not ending:
				_beat = beat
				v.rig.set_facing_left(v.rig.facing() > 0.0)
	if ending:
		end_t += dt
		if end_t >= OUTRO.get(act, 0.0):
			_done()
	elif t >= length:
		if OUTRO.has(act):
			ending = true
			end_t = 0.0
		else:
			_done()

## Tranquilo en la isla, sin nada mejor que hacer.
func _free() -> bool:
	return v.is_idle() and v.chat_with == null and v.food == null and not v.going_home and not v.on_fire \
			and not v.is_scared() and v._flee <= 0.0 and v._scram <= 0.0 and v.pose == VillagerFaith.Pose.NONE \
			and not v.is_zombie() and not v.is_fighting() and v.zap_state == VillagerBurn.Zap.NONE and v.rig != null

func _begin(a: Act) -> void:
	act = a
	t = 0.0
	ending = false
	end_t = 0.0
	vary = randf() * TAU
	var span: Vector2 = TIME[a]
	length = randf_range(span.x, span.y)
	_beat = 0
	v._resting = true
	match a:
		Act.DANCE:
			v.say(Villager.Bubble.MUSIC, 2.5, false)
		Act.SCRATCH:
			if randf() < SCRATCH_ASK:
				v.say(Villager.Bubble.QUESTION, 1.4, false)
		Act.SULK:
			if v.mood_level() == VillagerMood.Mood.DEPRESSED:
				v.say(Villager.Bubble.TEAR, 2.0, false)

## Terminó: sigue caminando.
func _done() -> void:
	stop()
	v._resting = false
	v._pick_dir()
	v.wander_timer = randf_range(2.0, 5.0)

## Qué le dan ganas de hacer, según cómo anda (y lo que pesa cada cosa).
func _weights() -> Dictionary:
	var w := {Act.SIT: 2.0, Act.STRETCH: 1.0, Act.SCRATCH: 1.0, Act.GAZE: 2.0, Act.DANCE: 0.0, Act.SULK: 0.0}
	var level := v.mood_level()
	if level >= VillagerMood.Mood.HAPPY:
		w[Act.DANCE] = 3.0
	elif level >= VillagerMood.Mood.CONTENT:
		w[Act.DANCE] = 1.2
	elif level <= VillagerMood.Mood.SAD:
		# Triste no tiene ganas de nada: se sienta bajoneado
		w = {Act.SULK: 5.0 if level == VillagerMood.Mood.DEPRESSED else 3.0, Act.GAZE: 1.0, Act.SCRATCH: 0.5}
	if v.tiredness >= TIRED_AT:
		w[Act.SIT] = w.get(Act.SIT, 0.0) + 3.0
		w[Act.YAWN] = 2.0
		w[Act.DANCE] = w.get(Act.DANCE, 0.0) * 0.3
	if v.is_elder():
		w[Act.SIT] = w.get(Act.SIT, 0.0) + 3.0
		w[Act.DANCE] = w.get(Act.DANCE, 0.0) * 0.4
	if v.is_child():
		w[Act.DANCE] = w.get(Act.DANCE, 0.0) + 2.0
		w.erase(Act.YAWN)
	if v.flu == VillagerFlu.Stage.SICK or v.spore_shows() or v.starving():
		w = {Act.SULK: 3.0}   # Enfermo (o muerto de hambre), sentado sin ganas
	return w

## Se fija si pasa cerca un amigo (o su pareja) que no saludó hace poco, y lo saluda.
func _look_for_friend() -> void:
	if _wave_cool > 0.0 or not _free() or v.asleep:
		return
	for o: Villager in v.get_tree().get_nodes_in_group("villager"):
		if o == v or not o.is_alive():
			continue
		var d := o.global_position.distance_to(v.global_position)
		if d > WAVE_RADIUS or d < WAVE_MIN:
			continue
		var k := Relations.kind(v, o)
		if k != Relations.Kind.FRIEND and k != Relations.Kind.COUPLE:
			continue
		if o.activity.busy() or o.activity._wave_cool > 0.0 or not o.activity._free():
			continue
		_friend = o
		_wave_cool = randf_range(WAVE_COOL.x, WAVE_COOL.y)
		_begin(Act.WAVE)
		o.activity.wave_back(v)
		return

## Se puso a bailar: los amigos que andan cerca capaz que se suman.
func _call_dancers() -> void:
	for o: Villager in v.get_tree().get_nodes_in_group("villager"):
		if o == v or not o.is_alive() or o.global_position.distance_to(v.global_position) > DANCE_JOIN:
			continue
		var k := Relations.kind(v, o)
		if (k == Relations.Kind.FRIEND or k == Relations.Kind.COUPLE) and o.mood_level() >= VillagerMood.Mood.OK \
				and randf() < DANCE_JOIN_CHANCE:
			o.activity.join_dance(self)
