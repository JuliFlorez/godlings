extends RefCounted
class_name VillagerIdle
## Los ratos libres: cuando un aldeano se queda quieto un rato (ver Villager._walk_ai) no se queda
## parado nomás, hace algo según cómo anda. Se sienta en la arena (y si está triste, se sienta
## bajoneado, con la cabeza gacha), se estira, bosteza tapándose la boca (con sueño), se rasca la
## cabeza, se queda mirando el horizonte con las manos atrás o, contento, se pone a bailar (y los
## amigos que andan cerca, a veces, se suman). Si pasa cerca un amigo, lo saluda con la mano y el
## otro le contesta. Si pasa algo (lo llaman a charlar, le da hambre, se asusta, lo agarrás...), lo
## deja y sigue con lo suyo. Cómo se ve cada cosa lo dibuja RigIdle.
## Además reacciona a lo que hacés (ver react): festeja saltando y aplaudiendo cuando curás o
## resucitás a alguien o nace un bebé, y si cae un rayo cerca se tira al piso tapándose la cara.
## Eso sí lo deja todo (hasta caminando o charlando) y lo hace aunque no esté tranquilo.
## Pescando (ver VillagerFish) también es un rato libre: el que lo empieza y lo termina es VillagerFish.
## Y llorando en la tumba de alguien que quería (ver VillagerGrief): al quedarse quieto, capaz que
## va (ver start), y se arrodilla al lado de la tumba.
## Y los juegos de los chicos (la mancha, el castillo de arena, chapotear; ver VillagerPlay), y trabajar en la huerta (ver
## VillagerFarm) o en la obra de una choza (ver VillagerBuild).
## Es una parte del aldeano (Villager la crea en _init): v es él. No se guarda.

enum Act { NONE, SIT, SULK, STRETCH, YAWN, SCRATCH, GAZE, WAVE, DANCE, CHEER, DUCK, FISH, MOURN,
		TAG_IT, TAG_RUN, BUILD, SPLASH, WATER, PICK, HAMMER, SPIT, ROW }

## Lo que dura cada uno (los que se repiten, entre x e y segundos), sin contar lo que tarda en
## terminar (OUTRO: levantarse, bajar los brazos).
const TIME := {
	Act.SIT: Vector2(7.0, 15.0), Act.SULK: Vector2(7.0, 14.0), Act.GAZE: Vector2(4.0, 8.0),
	Act.DANCE: Vector2(5.0, 8.0), Act.STRETCH: Vector2(2.6, 2.6), Act.YAWN: Vector2(2.4, 2.4),
	Act.SCRATCH: Vector2(1.8, 1.8), Act.WAVE: Vector2(1.8, 1.8),
	Act.CHEER: Vector2(2.7, 2.7), Act.DUCK: Vector2(2.6, 2.6),
	Act.FISH: Vector2(3.0, 3.0),   # (Pescando dura lo que diga VillagerFish: ver fish)
	Act.MOURN: Vector2(6.0, 9.0),
	# (Los de los juegos duran lo que diga VillagerPlay: ver play)
	Act.TAG_IT: Vector2(3.0, 3.0), Act.TAG_RUN: Vector2(3.0, 3.0), Act.BUILD: Vector2(5.0, 5.0),
	Act.SPLASH: Vector2(4.0, 4.0),
	Act.WATER: Vector2(2.0, 2.0), Act.PICK: Vector2(1.3, 1.3),   # (Los de la huerta, lo que diga VillagerFarm)
	Act.HAMMER: Vector2(5.0, 5.0),   # (Hasta que se termine la obra: ver VillagerBuild)
	Act.SPIT: Vector2(1.5, 1.5),   # (Un hereje, a tu estatua: ver VillagerStatue)
	Act.ROW: Vector2(5.0, 5.0),   # (Hasta que llegue: ver VillagerCanoe)
}
const OUTRO := { Act.SIT: 0.6, Act.SULK: 0.7, Act.GAZE: 0.45, Act.DANCE: 0.4, Act.MOURN: 1.3,
		Act.BUILD: 0.5, Act.SPLASH: 0.3 }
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
const CHEER_WAIT := 30.0      # Si no puede festejar ahora (está en su choza), lo hace al salir si es antes de esto
const CHEER_FRIEND := 0.85   # Festeja lo que le hiciste a un amigo, si lo vio...
const CHEER_SEEN := 0.6      # ...y si te cree, lo que le hiciste a cualquiera (bien de cerca; de lejos, menos)
const CLAPS := [1.12, 1.4, 1.68, 1.96, 2.24]   # Cuándo choca las manos festejando (ver RigIdle._cheer)
const CLAP_DB := -14.0
const DUCK_RADIUS := 230.0    # Se tira al piso si el rayo cae así de cerca...
const DUCK_LAG := 1.0 / 1800.0   # ...un poquito después cuanto más lejos (segundos por px)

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
var _claps := 0               # Las palmas que ya sonaron
var _pending := Act.NONE      # El festejo que quedó para cuando pueda...
var _pending_t := 0.0         # ...si es antes de esto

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
	if v._grief.try_go():
		return   # Va a llorar a una tumba
	if v._play.try_start():
		return   # Se pone a jugar (los chicos)
	if v._statue.try_start():
		return   # Va a rezarle a tu estatua, o a escupirla
	if v._canoe.try_start():
		return   # Sale a pescar en la canoa
	if v._farm.try_start():
		return   # Se pone a trabajar en la huerta
	if v._fish.try_fish_for_fire():
		return   # Va a pescar para la fogata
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

## Llegó a la orilla con la lanza (ver VillagerFish): pesca hasta que saque algo (lo termina
## VillagerFish).
func fish() -> void:
	stop()
	_begin(Act.FISH)
	length = INF   # (Hasta que saque un pez: lo termina VillagerFish)

## Un juego de chicos (ver VillagerPlay) o algo en la fogata (ver VillagerCamp) o en la huerta (ver VillagerFarm), que dura how_long (INF: hasta que lo corten).
func play(a: Act, how_long: float) -> void:
	stop()
	_begin(a)
	length = how_long

## Imita a o (un chico a su mamá o su papá, ver VillagerPlay), mirando para el mismo lado.
func copy(o: VillagerIdle) -> void:
	if o.act == Act.DANCE:
		join_dance(o)
	elif _free():
		_begin(o.act)
		if o.act in [Act.SIT, Act.SULK, Act.GAZE]:
			length = maxf(o.length - o.t, 2.0)   # Se levantan más o menos juntos
	v.rig.set_facing_left(o.v.rig.facing() < 0.0)

## Llegó a la tumba (ver VillagerGrief): se arrodilla a llorar.
func mourn() -> void:
	stop()
	_begin(Act.MOURN)

## Un amigo se puso a bailar al lado: se suma, al mismo compás.
func join_dance(o: VillagerIdle) -> void:
	if busy() or not _free():
		return
	_begin(Act.DANCE)
	t = o.t
	length = o.length
	_beat = floori(t * DANCE_BEAT / DANCE_TURN)
	v.rig.set_facing_left(o.v.global_position.x < v.global_position.x)   # Mirando al que empezó

## Reacciona a algo que hiciste (a dentro de delay segundos): festeja (CHEER) o se tira al piso
## (DUCK). Deja lo que estaba haciendo, aunque estuviera caminando, charlando o comiendo. Si
## ahora no puede festejar (está en su choza), festeja al salir (si sale pronto, ver CHEER_WAIT).
func react(a: Act, delay := 0.0) -> void:
	if act == a or (act == Act.DUCK and a == Act.CHEER):
		return   # Ya lo está haciendo (o está tirado en el piso del susto)
	if not _can_react():
		if a == Act.CHEER and v.is_alive():
			_pending = a
			_pending_t = CHEER_WAIT
		return
	_pending = Act.NONE
	if v.chat_with:
		v.end_chat()
	if v.food:
		v.food.release_eater()
	stop()
	_begin(a)
	t = -delay

## Le hiciste un milagro a people (los curaste, nacieron sus hijos...) en at: festejan ellos (si
## están en su choza, al salir), su familia y sus amigos (los amigos, si lo vieron) y, a veces, los
## que te creen y lo vieron. Los herejes, no.
static func celebrate(people: Array, at: Vector2) -> void:
	for p: Villager in people:
		p.activity.react(Act.CHEER, randf_range(0.2, 0.4))
	if people.is_empty():
		return
	for node in people[0].get_tree().get_nodes_in_group("villager"):
		var o := node as Villager
		if o == null or o in people or not o.is_alive() or o.is_zombie() or o.creed() == VillagerFaith.Creed.HERETIC:
			continue
		var seen := o.witness(at)
		var chance := 0.0
		for p: Villager in people:
			if _kin(o, p):
				chance = 1.0
			elif seen > 0.0 and Relations.kind(o, p) in [Relations.Kind.FRIEND, Relations.Kind.COUPLE]:
				chance = maxf(chance, CHEER_FRIEND)
		if seen > 0.0 and o.creed() in [VillagerFaith.Creed.DEVOUT, VillagerFaith.Creed.ZEALOT]:
			chance = maxf(chance, CHEER_SEEN * seen)
		if randf() < chance:
			o.activity.react(Act.CHEER, randf_range(0.3, 0.8))

## Si cae un rayo en at, los que están cerca se tiran al piso (los más lejos, un poquito después).
static func duck_from(tree: SceneTree, at: Vector2) -> void:
	for node in tree.get_nodes_in_group("villager"):
		var o := node as Villager
		if o == null or not o.is_alive():
			continue
		var d := o.body_center().distance_to(at)
		if d <= DUCK_RADIUS:
			o.activity.react(Act.DUCK, d * DUCK_LAG + randf_range(0.0, 0.08))

## Son familia: padre e hijo, o hermanos.
static func _kin(a: Villager, b: Villager) -> bool:
	return a.id_number in b.parents or b.id_number in a.parents \
			or a.parents.any(func(p: int) -> bool: return p in b.parents)

## Festejando o tirado en el piso (ya arrancó): ni te reza ni se agacha por tu mano (ver
## VillagerFaith.update).
func reacting() -> bool:
	return (act == Act.CHEER or act == Act.DUCK) and t >= 0.0

## Lo deja de una (lo agarraron, se asustó, lo llamaron...): el esqueleto se acomoda solo.
func stop() -> void:
	act = Act.NONE
	ending = false
	_friend = null

func update(dt: float) -> void:
	_wave_cool = maxf(0.0, _wave_cool - dt)
	if _pending != Act.NONE:
		_pending_t -= dt
		if _pending_t <= 0.0 or not v.is_alive():
			_pending = Act.NONE
		elif act != Act.CHEER and act != Act.DUCK and _can_react():
			react(_pending, randf_range(0.3, 0.7))   # Salió de la choza: ahora sí
	if act == Act.NONE:
		_look -= dt
		if _look <= 0.0:
			_look = WAVE_LOOK
			_look_for_friend()
		return
	if act == Act.CHEER or act == Act.DUCK:
		if t >= 0.0 and not _can_react():
			stop()   # Lo agarraron, se prendió fuego...
			return
	elif not _free():
		stop()
		return
	t += dt
	if t < 0.0:
		return
	match act:
		Act.CHEER:
			while _claps < CLAPS.size() and t >= CLAPS[_claps]:
				_claps += 1
				_clap()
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

## Tranquilo en la isla (o en la canoa), sin nada mejor que hacer.
func _free() -> bool:
	return (v.is_idle() or v.body() == Villager.Body.ABOARD) and v.chat_with == null and v.food == null and not v.going_home and not v.on_fire \
			and not v.is_scared() and v._flee <= 0.0 and v._scram <= 0.0 and v.pose == VillagerFaith.Pose.NONE \
			and not v.is_zombie() and not v.is_fighting() and v.zap_state == VillagerBurn.Zap.NONE and v.rig != null

## Puede reaccionar a lo que hiciste: parado o caminando en la isla, sin nada que lo apure (como
## _free, pero charlando, comiendo, asustado o rezando también).
func _can_react() -> bool:
	return v.is_alive() and v.is_idle() and not v.going_home and not v.on_fire and v._flee <= 0.0 \
			and v._scram <= 0.0 and not v.is_zombie() and not v.is_fighting() and not v.is_rising() \
			and v.zap_state == VillagerBurn.Zap.NONE and v.rig != null

## Una palmada (festejando).
func _clap() -> void:
	sound(v, VillagerSounds.clap(), CLAP_DB, randf_range(0.9, 1.12))

## Un ruido suelto que hace who.
static func sound(who: Villager, stream: AudioStream, db: float, pitch: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	who.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _begin(a: Act) -> void:
	act = a
	t = 0.0
	ending = false
	end_t = 0.0
	vary = randf() * TAU
	var span: Vector2 = TIME[a]
	length = randf_range(span.x, span.y)
	_beat = 0
	_claps = 0
	v._resting = true
	match a:
		Act.CHEER:
			if v.bubble == Villager.Bubble.NONE:
				v.say(Villager.Bubble.SMILE, 1.6, false)
		Act.DUCK:
			v.say(Villager.Bubble.EXCLAIM, 1.2, false)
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
