extends RefCounted
class_name RigIdle
## Cómo se ven en el esqueleto (ver VillagerRig) los ratos libres del aldeano (también pescar, llorar
## en una tumba y los juegos de los chicos) y sus reacciones (festejar, tirarse al piso; ver
## VillagerIdle).
## Cada uno es una pose que se arma con claves en el tiempo (ver _k): con anticipación (antes de
## estirarse se encoge, antes de sentarse se agacha), pasándose un poco y volviendo, y temblando
## donde hace fuerza. Se mezcla con la de caminar (w) y los resortes de las articulaciones hacen el
## resto: los brazos llegan un poco atrasados y se sacuden al frenar. Para llevarse la mano a la boca
## el brazo se dibuja delante de la cabeza (los dos, para taparse la cara), y mirando el horizonte
## los brazos van detrás de la espalda (ver _order).
## Los ángulos de los brazos son cuánto bajan desde la pose T (rad; negativo, para arriba), igual
## para los dos: el esqueleto se espeja al darse vuelta, así que el derecho es el de adelante.

const BLEND_IN := 5.0         # Por segundo: entra en la pose...
const BLEND_OUT := 4.0        # ...y sale si la deja de golpe
const ARM_REST := VillagerRig.ARM_DOWN
const ARM_K := 260.0          # Rigidez de los brazos en los gestos (saludando y bailando van firmes)

# Sentado en la arena, con las piernas abiertas para los costados (un nene sentado en el piso)
const SIT_DROP := 72.0        # Cuánto baja la cadera (px de la imagen)
const SIT_SPLAY := 1.0        # Lo que se abren las piernas (rad)
const SIT_LAP := 1.45         # Las manos en el regazo...
const SIT_EASY := 1.15        # ...o los brazos sueltos al costado
const SIT_SWAP := 0.45        # Rad/s: cada tanto cambia de una a la otra
# Bajoneado: más hundido, los brazos colgando entre las piernas, la cabeza gacha y suspirando
const SULK_DROP := 80.0
const SULK_ARMS := 1.75
const SULK_HEAD := 26.0
const SIGH_EVERY := 4.5       # Segundos entre suspiros
# Mirando el horizonte: las manos atrás, balanceándose en los talones
const GAZE_ARMS := 1.62
const GAZE_ROCK := 4.0        # px de la imagen
const GAZE_ROCK_RATE := 1.7
# Bailando: un saltito por golpe (ver VillagerIdle.DANCE_BEAT), pisando con un pie y con el otro
const DANCE_HOP := 18.0
const DANCE_LIFT := 0.45
const DANCE_SWAY := 0.14
const DANCE_ARMS := 0.75      # Lo que suben y bajan los brazos, uno y otro...
const DANCE_FIGURE := 8       # ...y cada tantos golpes, los dos arriba sacudiéndolos
# Festejando: dos saltos con los brazos arriba y aplausos delante de la panza
const CHEER_HOP := 44.0
const CHEER_ARMS := 0.55      # Los brazos arriba y abiertos (para arriba desde la pose T; más, la cabeza los tapa)
const CHEER_REACH := 1.2
const CLAP_OPEN := 1.25       # Aplaudiendo: las manos separadas...
const CLAP_SHUT := 1.95       # ...y juntas (pasadas de la vertical: se cruzan por delante)
const CLAP_REACH := 0.9
# Tirado al piso del susto: agachado, tapándose la cara con las dos manos
const DUCK_DROP := 78.0
const DUCK_ARMS := 2.05       # Las manos en la cara, tapándose los ojos (para arriba, pasadas de la vertical)...
const DUCK_PEEK := 2.3        # ...y un poco más abajo, espiando por arriba
const DUCK_REACH := 1.1
# Pescando (ver VillagerFish): la lanza en la mano de adelante, apuntando al agua. Los ángulos de
# la lanza son desde adelante (rad; positivo, para abajo)
const SPEAR_CARRY := -1.35     # Caminando la lleva parada, un poco inclinada para adelante
const SPEAR_AIM := 0.95        # Apuntando al agua...
const SPEAR_STAB := 1.15       # ...el lanzazo...
const SPEAR_SHOW := -1.2       # ...y mostrando el pez, para arriba
const SPEAR_SHOW_SPEED := 6.0  # Por segundo: aparece y desaparece de la mano
const FISH_ARM := 0.35         # El brazo de la lanza, apuntando
const FISH_LEAN := 0.08        # Inclinado para el agua, mirando
# Llorando en una tumba (ver VillagerGrief): arrodillado al costado, con la cara entre las manos,
# sollozando; al irse, estira el brazo y le deja una flor
const MOURN_DROP := VillagerRig.KNEEL_DROP + 12.0   # De rodillas (un poco más hundido que rezando)
const MOURN_ARMS := 2.0       # Las manos en la cara (como tirado al piso del susto)
const MOURN_REACH := 1.1
const MOURN_HEAD := 16.0
const SOB_RATE := 0.9         # Sollozos por segundo...
const SOB_HEAVE := 5.0        # ...y lo que suben los hombros en cada uno (px de la imagen)
const FLOWER_ARM := 0.55      # El brazo estirado hacia la tumba, dejando la flor
const FLOWER_REACH := 1.15
# Los juegos de los chicos (ver VillagerPlay). Corriendo, las piernas son las de caminar
const RUN_ARMS := -0.48       # Escapándose: los brazos arriba (por delante de la cabeza, si no los tapa)...
const RUN_FLAIL := 0.4        # ...sacudiéndolos
const RUN_RATE := 13.0        # rad/s
const CHASE_REACH := 0.05     # El que la tiene: el brazo de adelante estirado para tocar
const BUILD_DROP := 78.0      # Agachado haciendo el castillo...
const BUILD_PAT := 3.2        # ...dando palmaditas, tantas por segundo
# En la huerta (ver VillagerFarm): regando, la calabaza en la mano de adelante, inclinada
const GOURD_ARM := 0.12
const GOURD_POUR := 0.95
# Construyendo (ver VillagerBuild): cómo lleva el palo yendo para la obra
const POLE_CARRY := -0.35
const ROW_DROP := 40.0         # Remando, sentado en la canoa (ver VillagerCanoe)
const SPLASH_HOP := 38.0      # Chapoteando: saltos (uno cada VillagerPlay.SPLASH_EVERY)

var r: VillagerRig
var w := 0.0                  # 0 = la pose de caminar, 1 = la del rato libre
var _act := VillagerIdle.Act.NONE
var _front := false           # El brazo de adelante se dibuja delante de la cabeza
var _both := false            # Los dos, delante de la cabeza
var _behind := false          # Los dos brazos, detrás del cuerpo

# Lo que le suma al esqueleto, ya mezclado (ver VillagerRig._process)
var rise := 0.0               # px de la imagen, para arriba
var lean := 0.0               # Inclinación del cuerpo (rad)
var lift_l := 0.0             # Pies levantados (veces VillagerRig.LIFT)
var lift_r := 0.0

# La pose sin mezclar
var _rise := 0.0
var _lean := 0.0
var _lift_l := 0.0
var _lift_r := 0.0
var _sit := 0.0               # 0 parado .. 1 sentado (las piernas van con la cadera, abiertas)
var _squat := 0.0             # 0 parado .. 1 agachado (las rodillas un poco abiertas, el cuerpo las tapa)
var _head_drop := 0.0         # px de la imagen, para abajo
var _head_tilt := 0.0
var _arm_l := ARM_REST
var _arm_r := ARM_REST
var _len_l := 1.0             # Largo de los brazos (menos: vienen hacia la cámara)
var _len_r := 1.0
var _arm_k := VillagerRig.ARM_WALK_K
var _mouth := 0.0
var _smile := NAN             # Cara que pone (ver VillagerRig.Mouth.mood; NAN: la suya)
var _eyes_shut := false
var _want_front := false
var _want_both := false
var _spear_angle := SPEAR_CARRY
var _spear_thrust := 0.0       # Lo que la empuja a lo largo (px de la imagen)
var _spear: Spear
var _mallet_angle := 0.0
var _mallet: Mallet
var _mallet_on := 0.0          # 0 no la tiene .. 1 en la mano
var _gourd_angle := 0.0
var _gourd: Gourd
var _gourd_on := 0.0           # 0 no la tiene .. 1 en la mano
var _spear_on := 0.0           # 0 no la tiene .. 1 en la mano
var _want_behind := false
var _paddle_angle := 0.75
var _paddle: Paddle
var _paddle_on := 0.0          # 0 no lo tiene .. 1 en la mano

func _init(rig: VillagerRig) -> void:
	r = rig

## Antes de poner la cadera (ver VillagerRig._process): arma la pose de ahora.
func update(dt: float) -> void:
	var idle := r.villager.activity
	var want := idle.act if idle.t >= 0.0 else VillagerIdle.Act.NONE
	if want != _act:
		# Primero sale de la que tenía (si la terminó bien, ya está en la pose de caminar)
		w = move_toward(w, 0.0, BLEND_OUT * dt)
		if w <= 0.0:
			_act = want
	else:
		w = move_toward(w, 1.0 if want != VillagerIdle.Act.NONE else 0.0, BLEND_IN * dt)
	if _act == idle.act and _act != VillagerIdle.Act.NONE:
		_pose(idle)
	var k := smoothstep(0.0, 1.0, w)
	rise = _rise * k
	lean = _lean * k
	lift_l = _lift_l * k
	lift_r = _lift_r * k

## Después de poner las piernas y la cabeza: sentado, las piernas van con la cadera.
func place() -> void:
	if w <= 0.0:
		return
	var sit := _sit * smoothstep(0.0, 1.0, w)
	if sit > 0.0:
		r.leg_l.position = r.leg_l.position.lerp(r.leg_l_rest, sit)
		r.leg_r.position = r.leg_r.position.lerp(r.leg_r_rest, sit)
	r.head.position.y += _head_drop * smoothstep(0.0, 1.0, w)

## Después de la pose de caminar: los brazos, la cabeza, las piernas, la boca y los ojos.
func aim() -> void:
	_order(_want_front and w > 0.0, _want_both and w > 0.0, _want_behind and w > 0.0)
	if w <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, w)
	r.j_arm_l.target = lerpf(r.j_arm_l.target, -_arm_l, k)
	r.j_arm_r.target = lerpf(r.j_arm_r.target, _arm_r, k)
	r.arm_l.scale.x *= lerpf(1.0, _len_l, k)
	r.arm_r.scale.x *= lerpf(1.0, _len_r, k)
	r.j_arm_l.walk_k = lerpf(r.j_arm_l.walk_k, _arm_k, k)
	r.j_arm_r.walk_k = r.j_arm_l.walk_k
	r.j_head.target += _head_tilt * k
	var sit := _sit * k
	r.j_leg_l.target = lerpf(r.j_leg_l.target, SIT_SPLAY, sit)
	r.j_leg_r.target = lerpf(r.j_leg_r.target, -SIT_SPLAY, sit)
	var squat := _squat * k   # Agachado: las rodillas un poco abiertas, en el lugar
	r.j_leg_l.target = lerpf(r.j_leg_l.target, VillagerRig.KNEEL_SPLAY, squat)
	r.j_leg_r.target = lerpf(r.j_leg_r.target, -VillagerRig.KNEEL_SPLAY, squat)
	r._mouth.target = maxf(r._mouth.target, _mouth * k)
	if not is_nan(_smile):
		r._mouth.mood = lerpf(r._mouth.mood, _smile, k)
	if _eyes_shut and k > 0.5 and is_instance_valid(r._blink):
		r._blink.asleep = true

## Qué se dibuja encima de qué: el brazo de adelante delante de la cabeza (la mano en la boca), los
## dos (tapándose la cara), o los dos brazos detrás del cuerpo (las manos atrás). Lo de siempre: el
## cuerpo, los brazos y la cabeza encima de todo.
func _order(front: bool, both: bool, behind: bool) -> void:
	var hip := r.hip
	var body: Node = hip.get_node("Sprite")
	if both != _both:
		_both = both
		if both:
			_front = false   # (El de adelante va último igual)
			hip.move_child(r.arm_l, hip.get_child_count() - 1)
			hip.move_child(r.arm_r, hip.get_child_count() - 1)
		else:
			hip.move_child(r.arm_l, r.head.get_index())
			hip.move_child(r.arm_r, r.head.get_index())
	if both:
		return
	if front != _front:
		_front = front
		hip.move_child(r.arm_r, hip.get_child_count() - 1 if front else r.head.get_index())
	if behind != _behind:
		_behind = behind
		if behind:
			hip.move_child(r.arm_l, body.get_index())
			hip.move_child(r.arm_r, body.get_index())
		else:
			hip.move_child(r.arm_r, body.get_index())
			hip.move_child(r.arm_l, body.get_index())

func _reset() -> void:
	_rise = 0.0
	_lean = 0.0
	_lift_l = 0.0
	_lift_r = 0.0
	_sit = 0.0
	_head_drop = 0.0
	_head_tilt = 0.0
	_arm_l = ARM_REST
	_arm_r = ARM_REST
	_len_l = 1.0
	_len_r = 1.0
	_arm_k = VillagerRig.ARM_WALK_K
	_mouth = 0.0
	_smile = NAN
	_eyes_shut = false
	_want_front = false
	_want_both = false
	_squat = 0.0
	_spear_angle = SPEAR_CARRY
	_spear_thrust = 0.0
	_gourd_angle = 0.0
	_mallet_angle = 0.0
	_want_behind = false

func _pose(i: VillagerIdle) -> void:
	_reset()
	match _act:
		VillagerIdle.Act.SIT:
			_sitting(i, false)
		VillagerIdle.Act.SULK:
			_sitting(i, true)
		VillagerIdle.Act.STRETCH:
			_stretch(i.t)
		VillagerIdle.Act.YAWN:
			_yawn(i.t)
		VillagerIdle.Act.SCRATCH:
			_scratch(i.t)
		VillagerIdle.Act.GAZE:
			_gaze(i)
		VillagerIdle.Act.WAVE:
			_wave(i.t)
		VillagerIdle.Act.DANCE:
			_dance(i)
		VillagerIdle.Act.CHEER:
			_cheer(i.t)
		VillagerIdle.Act.FISH:
			_fish(i)
		VillagerIdle.Act.DUCK:
			_duck(i.t)
		VillagerIdle.Act.MOURN:
			_mourn(i)
		VillagerIdle.Act.TAG_IT:
			_chase(i.t)
		VillagerIdle.Act.TAG_RUN:
			_run_away(i)
		VillagerIdle.Act.BUILD:
			_build(i)
		VillagerIdle.Act.SPLASH:
			_splash(i)
		VillagerIdle.Act.WATER:
			_water(i)
		VillagerIdle.Act.PICK:
			_pick(i.t)
		VillagerIdle.Act.HAMMER:
			_hammer(i)
		VillagerIdle.Act.SPIT:
			_spit(i.t)
		VillagerIdle.Act.ROW:
			_row()

## Se sienta en la arena: se agacha un poco, se deja caer (rebota apenas) y se queda sentado
## con las piernas abiertas, cambiando cada tanto de las manos en el regazo a los brazos sueltos,
## mirando para los costados. Para levantarse carga el peso de un lado y sube de un empujón.
## Bajoneado (sad): más hundido, la cabeza gacha, los brazos colgando y suspirando.
func _sitting(i: VillagerIdle, sad: bool) -> void:
	var drop := SULK_DROP if sad else SIT_DROP
	var rest := SULK_ARMS if sad else lerpf(SIT_LAP, SIT_EASY, smoothstep(-0.4, 0.4, sin(i.t * SIT_SWAP + i.vary)))
	var t := i.t
	if i.ending:
		var e := i.end_t
		_rise = _k(e, [Vector2(0.0, -drop), Vector2(0.18, -drop - 8.0), Vector2(0.45, 7.0), Vector2(0.6, 0.0)])
		_lean = _k(e, [Vector2(0.0, 0.0), Vector2(0.18, 0.14), Vector2(0.45, -0.04), Vector2(0.6, 0.0)])
		_sit = _k(e, [Vector2(0.0, 1.0), Vector2(0.18, 1.0), Vector2(0.42, 0.0)])
		_arm_r = _k(e, [Vector2(0.0, rest), Vector2(0.18, 0.9), Vector2(0.45, 1.05), Vector2(0.6, ARM_REST)])
		_arm_l = _k(e, [Vector2(0.0, rest), Vector2(0.18, 1.5), Vector2(0.45, 1.0), Vector2(0.6, ARM_REST)])
		_head_drop = _k(e, [Vector2(0.0, SULK_HEAD if sad else 0.0), Vector2(0.3, 0.0)])
		return
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.18, -12.0), Vector2(0.5, -drop - 8.0), Vector2(0.68, -drop)])
	_lean = _k(t, [Vector2(0.0, 0.0), Vector2(0.18, 0.06), Vector2(0.5, -0.07), Vector2(0.8, 0.0)])
	_sit = _k(t, [Vector2(0.15, 0.0), Vector2(0.48, 1.0)])
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.35, 0.75), Vector2(0.7, rest + 0.1), Vector2(0.95, rest)])
	_arm_l = arms
	_arm_r = arms
	if sad:
		_len_l = _k(t, [Vector2(0.4, 1.0), Vector2(0.9, 0.85)])
		_len_r = _len_l
		var sigh := pow(maxf(0.0, sin(t * TAU / SIGH_EVERY + i.vary)), 6.0)   # Un suspiro cada tanto
		_rise += 7.0 * sigh
		_head_drop = _k(t, [Vector2(0.3, 0.0), Vector2(1.0, SULK_HEAD)]) - 12.0 * sigh
		_head_tilt = 0.1 * signf(sin(i.vary))
		_smile = -0.8
	else:
		# Cada tanto se echa un poco para atrás y levanta la cabeza
		var back := smoothstep(0.6, 1.0, sin(t * 0.31 + i.vary * 2.0)) * smoothstep(0.7, 1.2, t)
		_lean += -0.05 * back
		_head_drop = -6.0 * back

## Se estira: se encoge un instante, sube los brazos bien abiertos parándose en puntas de pie,
## con los ojos cerrados y la boca abierta, tiembla un poco de la fuerza y los suelta de golpe.
func _stretch(t: float) -> void:
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.3, 1.5), Vector2(0.95, -0.5), Vector2(1.55, -0.58),
			Vector2(1.85, 1.42), Vector2(2.25, 1.18), Vector2(2.6, ARM_REST)])
	var reach := _k(t, [Vector2(0.0, 1.0), Vector2(0.3, 0.94), Vector2(0.95, 1.15), Vector2(1.55, 1.18),
			Vector2(1.85, 1.0)])
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.3, -10.0), Vector2(0.95, 20.0), Vector2(1.55, 24.0),
			Vector2(1.85, -8.0), Vector2(2.25, 2.0), Vector2(2.6, 0.0)])
	var effort := smoothstep(0.9, 1.1, t) * (1.0 - smoothstep(1.5, 1.7, t))
	arms += sin(t * 41.0) * 0.035 * effort
	_rise += sin(t * 37.0) * 1.5 * effort
	_arm_l = arms
	_arm_r = arms + sin(t * 39.0) * 0.02 * effort
	_len_l = reach
	_len_r = reach
	_lean = _k(t, [Vector2(0.95, 0.0), Vector2(1.25, 0.07), Vector2(1.55, -0.05), Vector2(1.85, 0.0)])
	_head_drop = _k(t, [Vector2(0.0, 0.0), Vector2(0.3, 6.0), Vector2(0.95, -10.0), Vector2(1.55, -12.0),
			Vector2(1.85, 4.0), Vector2(2.6, 0.0)])
	_mouth = _k(t, [Vector2(0.7, 0.0), Vector2(1.1, 0.55), Vector2(1.5, 0.6), Vector2(1.8, 0.0)])
	_eyes_shut = t > 0.8 and t < 1.75
	_tiptoe()

## Bosteza: toma aire, abre la boca bien grande cerrando los ojos y se la tapa con la mano
## (dándose unas palmaditas), y al final sacude la cabeza para despabilarse.
func _yawn(t: float) -> void:
	_arm_r = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.35, 1.0), Vector2(0.9, -2.15), Vector2(1.5, -2.2),
			Vector2(1.95, 1.35), Vector2(2.4, ARM_REST)])
	var pat := smoothstep(0.95, 1.05, t) * (1.0 - smoothstep(1.4, 1.5, t))
	_arm_r += sin((t - 1.0) * TAU * 5.0) * 0.1 * pat
	_len_r = _k(t, [Vector2(0.0, 1.0), Vector2(0.35, 0.95), Vector2(0.9, 0.75), Vector2(1.5, 0.75), Vector2(1.95, 1.0)])
	_arm_l = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.5, 0.95), Vector2(1.4, 0.9), Vector2(1.95, 1.3),
			Vector2(2.4, ARM_REST)])
	_mouth = _k(t, [Vector2(0.0, 0.0), Vector2(0.3, 0.25), Vector2(0.85, 1.0), Vector2(1.5, 1.0), Vector2(1.8, 0.0)])
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.35, 8.0), Vector2(0.9, 10.0), Vector2(1.5, 6.0), Vector2(1.8, -4.0),
			Vector2(2.4, 0.0)])
	_head_drop = _k(t, [Vector2(0.0, 0.0), Vector2(0.4, -8.0), Vector2(0.9, -12.0), Vector2(1.5, -8.0),
			Vector2(1.8, 2.0), Vector2(2.4, 0.0)])
	var shake := clampf((t - 1.75) / 0.6, 0.0, 1.0)
	if shake > 0.0 and shake < 1.0:
		_head_tilt = sin(shake * TAU * 2.7) * 0.14 * (1.0 - shake)
	_eyes_shut = t > 0.55 and t < 1.75
	_want_front = t > 0.15 and t < 2.2   # Con el brazo todavía abajo: no se nota el cambio

## Se rasca la cabeza: sube la mano hasta la sien (por delante, la cabeza es grande y la taparía),
## se rasca rápido ladeando la cabeza para el otro lado, pensando, y la baja.
func _scratch(t: float) -> void:
	_arm_r = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.3, 1.35), Vector2(0.65, -0.72), Vector2(1.35, -0.7),
			Vector2(1.65, 1.35), Vector2(1.8, ARM_REST)])
	_len_r = _k(t, [Vector2(0.0, 1.0), Vector2(0.65, 1.45), Vector2(1.35, 1.45), Vector2(1.65, 1.0)])
	var rub := smoothstep(0.6, 0.7, t) * (1.0 - smoothstep(1.3, 1.4, t))
	_arm_r += sin(t * TAU * 6.0) * 0.09 * rub
	_len_r += sin(t * TAU * 6.0 + 1.0) * 0.05 * rub
	_head_tilt = _k(t, [Vector2(0.0, 0.0), Vector2(0.6, -0.12), Vector2(1.35, -0.14), Vector2(1.7, 0.0)])
	_arm_l = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.6, 1.35), Vector2(1.5, 1.35), Vector2(1.8, ARM_REST)])
	_arm_k = 160.0
	_want_front = t > 0.1 and t < 1.75   # Con el brazo todavía abajo: no se nota el cambio

## Mirando el horizonte: las manos atrás de la espalda, balanceándose en los talones, la cabeza
## que va despacio de un lado al otro y, cada tanto, un respiro hondo.
func _gaze(i: VillagerIdle) -> void:
	var t := i.t
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.5, GAZE_ARMS)])
	var reach := _k(t, [Vector2(0.0, 1.0), Vector2(0.5, 0.78)])
	if i.ending:
		arms = _k(i.end_t, [Vector2(0.0, GAZE_ARMS), Vector2(0.45, ARM_REST)])
		reach = _k(i.end_t, [Vector2(0.0, 0.78), Vector2(0.45, 1.0)])
	_arm_l = arms
	_arm_r = arms
	_len_l = reach
	_len_r = reach
	_want_behind = arms > ARM_REST + 0.05
	var on := smoothstep(0.3, 1.0, t) * (1.0 - (smoothstep(0.0, 0.3, i.end_t) if i.ending else 0.0))
	var breath := pow(maxf(0.0, sin(t * TAU / 6.0 + i.vary)), 4.0)
	_rise = (sin(t * GAZE_ROCK_RATE) * GAZE_ROCK + 6.0 * breath) * on
	_lift_l = maxf(0.0, _rise) * 0.5 / VillagerRig.LIFT
	_lift_r = _lift_l
	_head_tilt = 0.1 * sin(t * 0.5 + i.vary) * on
	_lean = 0.02 * sin(t * 0.5 + i.vary + 1.0) * on

## Saluda a un amigo: un saltito, levanta la mano bien alto y la mueve de un lado al otro
## sonriendo (y le dice "¡hola!" con la boca), y la baja.
func _wave(t: float) -> void:
	_arm_r = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.25, -0.75), Vector2(0.38, -0.55), Vector2(1.25, -0.6),
			Vector2(1.55, 1.4), Vector2(1.8, ARM_REST)])
	var wave := smoothstep(0.3, 0.4, t) * (1.0 - smoothstep(1.15, 1.3, t))
	_arm_r += sin((t - 0.35) * TAU * 2.6) * 0.26 * wave
	_len_r = _k(t, [Vector2(0.0, 1.0), Vector2(0.3, 1.2), Vector2(1.3, 1.2), Vector2(1.6, 1.0)])
	_want_front = t > 0.05 and t < 1.7   # La mano delante de la cabeza (detrás no se vería)
	_arm_l = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.3, 1.1), Vector2(1.4, 1.1), Vector2(1.8, ARM_REST)])
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.12, -6.0), Vector2(0.3, 10.0), Vector2(0.45, 0.0)])
	_head_tilt = _k(t, [Vector2(0.0, 0.0), Vector2(0.3, 0.1), Vector2(1.25, 0.1), Vector2(1.6, 0.0)])
	_mouth = _k(t, [Vector2(0.3, 0.0), Vector2(0.42, 0.35), Vector2(0.62, 0.05), Vector2(0.78, 0.3), Vector2(0.95, 0.0)])
	_smile = 0.9
	_arm_k = ARM_K

## Baila: un saltito en cada golpe pisando con un pie y con el otro, el cuerpo y la cabeza que se
## mecen al revés, los brazos subiendo y bajando uno y otro, y cada tanto los dos arriba,
## sacudiéndolos. Cantando, contento.
func _dance(i: VillagerIdle) -> void:
	var t := i.t
	var b := t * VillagerIdle.DANCE_BEAT
	var ph := b * PI                      # sin(ph): un golpe para cada lado
	var on := smoothstep(0.0, 0.4, t)
	if i.ending:
		on *= 1.0 - smoothstep(0.0, VillagerIdle.OUTRO[VillagerIdle.Act.DANCE], i.end_t)
	var s := sin(ph)
	var hop := absf(s)
	_rise = (DANCE_HOP * hop - 4.0) * on
	_lift_l = maxf(0.0, s) * DANCE_LIFT * on
	_lift_r = maxf(0.0, -s) * DANCE_LIFT * on
	_lean = DANCE_SWAY * s * on
	_head_tilt = -0.12 * sin(ph - 0.4) * on
	_head_drop = 6.0 * absf(sin(ph - 0.5)) * on
	var arm := sin(ph + 0.5)
	var up := 1.0 if floori(b / DANCE_FIGURE) % 2 == 1 else 0.0   # Los dos arriba
	var shimmy := sin(t * TAU * 5.0) * 0.15
	_arm_l = lerpf(lerpf(ARM_REST, 0.3 - DANCE_ARMS * arm, on), -0.55 + shimmy, up * on)
	_arm_r = lerpf(lerpf(ARM_REST, 0.3 + DANCE_ARMS * arm, on), -0.55 - shimmy, up * on)
	_len_l = lerpf(1.0, 1.05, on)
	_len_r = _len_l
	_mouth = 0.25 * maxf(0.0, sin(ph * 2.0)) * on
	_smile = 0.9
	_arm_k = ARM_K

## Festeja (ver VillagerIdle.react): se agacha, pega dos saltos con los brazos bien arriba y
## abiertos, y aplaude delante de la panza, rebotando en cada palmada (suenan en
## VillagerIdle.CLAPS). Con la boca abierta, contento.
func _cheer(t: float) -> void:
	var claps: Array = VillagerIdle.CLAPS
	var first: float = claps[0]
	var last: float = claps[claps.size() - 1]
	var every: float = claps[1] - first
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.12, -12.0), Vector2(0.32, CHEER_HOP), Vector2(0.5, -9.0),
			Vector2(0.6, -10.0), Vector2(0.8, CHEER_HOP * 0.85), Vector2(0.98, -6.0), Vector2(1.1, 0.0)])
	var air := maxf(0.0, _rise) / VillagerRig.LIFT
	_lift_l = air * 0.9
	_lift_r = air * 0.8
	var up := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.12, 1.5), Vector2(0.3, -CHEER_ARMS), Vector2(0.5, -CHEER_ARMS + 0.3),
			Vector2(0.8, -CHEER_ARMS), Vector2(0.95, -CHEER_ARMS + 0.25)])
	# Aplaudiendo: de las manos separadas a juntas, con un golpe en cada palmada
	var ph := (t - first) / every
	var hit := pow(0.5 + 0.5 * cos(ph * TAU), 4.0)
	var clap := lerpf(CLAP_OPEN, CLAP_SHUT, hit)
	var clapping := smoothstep(0.92, 1.08, t) * (1.0 - smoothstep(last + 0.1, last + 0.35, t))
	var arms := lerpf(up, clap, clapping)
	arms = lerpf(arms, ARM_REST, smoothstep(last + 0.1, last + 0.45, t))
	_arm_l = arms
	_arm_r = arms
	_len_l = lerpf(_k(t, [Vector2(0.12, 1.0), Vector2(0.3, CHEER_REACH)]), CLAP_REACH, clapping)
	_len_r = _len_l
	if t > first - 0.1:
		_rise += 4.0 * hit * clapping
	_head_drop = _k(t, [Vector2(0.1, 0.0), Vector2(0.32, -8.0), Vector2(0.5, 3.0), Vector2(0.8, -8.0), Vector2(1.0, 0.0)]) \
			+ 3.0 * hit * clapping
	_head_tilt = 0.08 * sin(t * 5.0) * clapping
	# "¡Eh!" en cada salto
	_mouth = _k(t, [Vector2(0.1, 0.0), Vector2(0.3, 0.3), Vector2(0.5, 0.1), Vector2(0.8, 0.3), Vector2(1.0, 0.0)])
	_smile = 1.0
	_arm_k = ARM_K * 1.4

## Se tira al piso (le cayó un rayo cerca, ver VillagerIdle.react): pega un respingo, se agacha
## de golpe tapándose la cara con las dos manos y se queda temblando con los ojos cerrados. Después
## espía entre los dedos para los dos lados y, de a poco, se levanta.
func _duck(t: float) -> void:
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.08, 10.0), Vector2(0.3, -DUCK_DROP - 6.0), Vector2(0.4, -DUCK_DROP),
			Vector2(1.95, -DUCK_DROP), Vector2(2.4, 3.0), Vector2(2.6, 0.0)])
	_squat = _k(t, [Vector2(0.08, 0.0), Vector2(0.3, 1.0), Vector2(1.95, 1.0), Vector2(2.35, 0.0)])
	var shake := smoothstep(0.35, 0.5, t) * (1.0 - smoothstep(1.3, 1.5, t))
	_rise += sin(t * 47.0) * 2.0 * shake
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.08, 0.2), Vector2(0.32, -DUCK_ARMS), Vector2(1.45, -DUCK_ARMS),
			Vector2(1.6, -DUCK_PEEK), Vector2(1.95, -DUCK_PEEK), Vector2(2.3, 1.0), Vector2(2.6, ARM_REST)])
	_arm_l = arms + sin(t * 43.0) * 0.04 * shake
	_arm_r = arms + sin(t * 39.0 + 1.0) * 0.04 * shake
	var reach := _k(t, [Vector2(0.08, 1.0), Vector2(0.32, DUCK_REACH), Vector2(1.95, DUCK_REACH), Vector2(2.3, 1.0)])
	_len_l = reach
	_len_r = reach
	_want_both = t > 0.06 and t < 2.35
	_head_drop = _k(t, [Vector2(0.08, -4.0), Vector2(0.35, 10.0), Vector2(1.45, 10.0), Vector2(1.7, 2.0), Vector2(2.4, 0.0)])
	# Espiando: mira para un lado y para el otro
	var peek := smoothstep(1.5, 1.6, t) * (1.0 - smoothstep(1.9, 2.05, t))
	_head_tilt = sin((t - 1.55) * TAU * 1.4) * 0.12 * peek
	_lean = _k(t, [Vector2(0.08, -0.05), Vector2(0.35, 0.06), Vector2(1.9, 0.06), Vector2(2.3, 0.0)])
	_mouth = _k(t, [Vector2(0.0, 0.0), Vector2(0.06, 0.8), Vector2(0.3, 0.4), Vector2(1.9, 0.3), Vector2(2.3, 0.0)])
	_smile = -0.7
	_eyes_shut = t > 0.3 and t < 1.55
	_arm_k = ARM_K * 1.4

## Llora en una tumba (ver VillagerGrief): mira la tumba con la cabeza gacha, se arrodilla, se
## tapa la cara con las dos manos y solloza (los hombros suben y bajan). Al irse baja las manos,
## estira el brazo hacia la tumba (le deja una flor, ver VillagerGrief.FLOWER_AT) y se levanta.
func _mourn(i: VillagerIdle) -> void:
	_arm_k = ARM_K
	_smile = -1.0
	if i.ending:
		var e := i.end_t
		_rise = _k(e, [Vector2(0.0, -MOURN_DROP), Vector2(0.75, -MOURN_DROP), Vector2(1.05, 4.0), Vector2(1.3, 0.0)])
		_squat = _k(e, [Vector2(0.0, 1.0), Vector2(0.75, 1.0), Vector2(1.05, 0.0)])
		_arm_r = _k(e, [Vector2(0.0, -MOURN_ARMS), Vector2(0.3, 1.2), Vector2(0.5, FLOWER_ARM), Vector2(0.65, FLOWER_ARM),
				Vector2(0.85, 1.1), Vector2(1.3, ARM_REST)])
		_arm_l = _k(e, [Vector2(0.0, -MOURN_ARMS), Vector2(0.3, 1.3), Vector2(1.3, ARM_REST)])
		_len_r = _k(e, [Vector2(0.0, MOURN_REACH), Vector2(0.3, 1.0), Vector2(0.5, FLOWER_REACH), Vector2(0.65, FLOWER_REACH),
				Vector2(0.85, 1.0)])
		_len_l = _k(e, [Vector2(0.0, MOURN_REACH), Vector2(0.3, 1.0)])
		_want_both = e < 0.2
		_lean = _k(e, [Vector2(0.0, 0.12), Vector2(0.5, 0.16), Vector2(0.75, 0.08), Vector2(1.1, 0.0)])
		_head_drop = _k(e, [Vector2(0.0, MOURN_HEAD), Vector2(0.5, MOURN_HEAD * 0.6), Vector2(1.2, 0.0)])
		return
	var t := i.t
	var sob := pow(maxf(0.0, sin((t - 1.3) * TAU * SOB_RATE + i.vary)), 4.0) * smoothstep(1.2, 1.6, t)
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.6, 6.0), Vector2(0.85, -MOURN_DROP - 6.0),
			Vector2(1.0, -MOURN_DROP)]) + sob * SOB_HEAVE
	_squat = _k(t, [Vector2(0.55, 0.0), Vector2(0.85, 1.0)])
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(0.85, 1.1), Vector2(1.25, -MOURN_ARMS)])
	_arm_l = arms - sob * 0.08
	_arm_r = arms - sob * 0.08
	var reach := _k(t, [Vector2(0.85, 1.0), Vector2(1.25, MOURN_REACH)])
	_len_l = reach
	_len_r = reach
	_want_both = t > 1.0
	_lean = _k(t, [Vector2(0.0, 0.0), Vector2(0.5, 0.05), Vector2(1.0, 0.12)]) + sob * 0.03   # Encorvado hacia la tumba
	_head_drop = _k(t, [Vector2(0.0, 0.0), Vector2(0.45, MOURN_HEAD * 0.6), Vector2(1.2, MOURN_HEAD)]) + sob * 2.0
	_head_tilt = _k(t, [Vector2(0.0, 0.0), Vector2(0.45, 0.06), Vector2(1.2, 0.0)])
	_mouth = 0.12 + sob * 0.25
	_eyes_shut = t > 1.15

## Pesca (ver VillagerFish): inclinado hacia el agua, con la cabeza gacha, apunta con la lanza y
## cada VillagerFish.CYCLE segundos tira un lanzazo (la levanta un poco, la clava con todo el cuerpo
## y la saca despacio). Si saca un pez, lo levanta bien alto con los dos brazos, contento.
func _fish(i: VillagerIdle) -> void:
	var on_boat := r.villager.boat != null   # (En la canoa, lo que sacó lo sabe VillagerCanoe)
	var caught: bool = r.villager._canoe.caught if on_boat else r.villager._fish.caught
	_arm_k = ARM_K
	if caught:
		var c: float = r.villager._canoe.caught_t if on_boat else r.villager._fish.caught_t
		_arm_r = _k(c, [Vector2(0.0, 0.9), Vector2(0.35, -0.55), Vector2(1.3, -0.5)])
		_arm_l = _k(c, [Vector2(0.0, 0.95), Vector2(0.4, -0.4), Vector2(1.3, -0.35)])
		_spear_angle = _k(c, [Vector2(0.0, SPEAR_STAB), Vector2(0.35, SPEAR_SHOW)])
		_spear_thrust = _k(c, [Vector2(0.0, 80.0), Vector2(0.35, -40.0)])
		_rise = _k(c, [Vector2(0.25, 0.0), Vector2(0.4, 14.0), Vector2(0.6, 0.0)])
		_lean = _k(c, [Vector2(0.0, FISH_LEAN + 0.08), Vector2(0.35, -0.04)])
		_head_drop = _k(c, [Vector2(0.0, 8.0), Vector2(0.35, -6.0)])
		_mouth = _k(c, [Vector2(0.3, 0.0), Vector2(0.45, 0.45), Vector2(0.8, 0.1)])
		_smile = 1.0
		return
	var s := VillagerFish.STAB_AT
	var ct := fposmod(i.t, VillagerFish.CYCLE)
	_arm_r = _k(ct, [Vector2(s - 0.35, FISH_ARM), Vector2(s - 0.12, -0.2), Vector2(s + 0.03, 0.95), Vector2(s + 0.25, 0.9),
			Vector2(s + 0.8, FISH_ARM)])
	_arm_l = _k(ct, [Vector2(s - 0.35, 0.95), Vector2(s - 0.12, 0.7), Vector2(s + 0.03, 1.2), Vector2(s + 0.8, 0.95)])
	_spear_angle = _k(ct, [Vector2(s - 0.35, SPEAR_AIM), Vector2(s - 0.12, SPEAR_AIM - 0.2), Vector2(s + 0.03, SPEAR_STAB),
			Vector2(s + 0.25, SPEAR_STAB), Vector2(s + 0.8, SPEAR_AIM)])
	_spear_thrust = _k(ct, [Vector2(s - 0.35, 0.0), Vector2(s - 0.12, -90.0), Vector2(s + 0.03, 130.0), Vector2(s + 0.25, 115.0),
			Vector2(s + 0.8, 0.0)])
	_lean = FISH_LEAN + _k(ct, [Vector2(s - 0.35, 0.0), Vector2(s - 0.12, -0.08), Vector2(s + 0.03, 0.1), Vector2(s + 0.25, 0.08),
			Vector2(s + 0.8, 0.0)])
	_rise = _k(ct, [Vector2(s - 0.35, 0.0), Vector2(s - 0.12, 5.0), Vector2(s + 0.03, -8.0), Vector2(s + 0.3, -6.0),
			Vector2(s + 0.8, 0.0)])
	# Mirando el agua: la cabeza gacha, moviéndose apenas (en el lanzazo, quieta)
	var still := smoothstep(s - 0.45, s - 0.3, ct) * (1.0 - smoothstep(s + 0.3, s + 0.6, ct))
	_head_drop = 8.0
	_head_tilt = 0.07 * sin(i.t * 1.3 + i.vary) * (1.0 - still)
	_mouth = _k(ct, [Vector2(s - 0.05, 0.0), Vector2(s + 0.05, 0.4), Vector2(s + 0.3, 0.0)])

## Juega a la mancha y la tiene: corre inclinado para adelante, con el brazo de adelante estirado
## para tocar y el otro bombeando.
func _chase(t: float) -> void:
	_arm_k = ARM_K
	_arm_r = CHASE_REACH + sin(t * RUN_RATE) * 0.12
	_arm_l = 1.3 + sin(t * RUN_RATE) * 0.45
	_len_r = 1.3
	_len_l = 0.9
	_lean = 0.16
	_mouth = 0.2 + 0.12 * absf(sin(t * RUN_RATE * 0.5))
	_smile = 0.9
	_head_tilt = 0.05 * sin(t * RUN_RATE * 0.5)

## Juega a la mancha y se escapa: los brazos arriba sacudiéndose, riéndose, y cada tanto da un
## saltito y ladea la cabeza.
func _run_away(i: VillagerIdle) -> void:
	var t := i.t
	var s := sin(t * RUN_RATE + i.vary)
	_arm_k = ARM_K
	_arm_l = RUN_ARMS + RUN_FLAIL * s
	_arm_r = RUN_ARMS - RUN_FLAIL * s
	_len_l = 1.2
	_len_r = 1.2
	_want_both = i.t > 0.1   # (Con los brazos todavía abajo: no se nota el cambio)
	_lean = 0.08
	_rise = pow(maxf(0.0, sin(t * 2.3 + i.vary)), 8.0) * 14.0
	_head_tilt = -0.1 * sin(t * 2.3 + i.vary)
	_smile = 1.0   # La boca cerrada: abierta en "o" parece asustado

## Hace un castillo de arena (ver VillagerPlay): agachado al lado, da palmaditas con una mano y la
## otra, concentrado, y cada tanto levanta la cabeza a mirarlo, contento.
func _build(i: VillagerIdle) -> void:
	_arm_k = ARM_K
	var t := i.t
	if i.ending:
		var e := i.end_t
		_rise = _k(e, [Vector2(0.0, -BUILD_DROP), Vector2(0.3, 5.0), Vector2(0.5, 0.0)])
		_squat = _k(e, [Vector2(0.0, 1.0), Vector2(0.3, 0.0)])
		_arm_r = _k(e, [Vector2(0.0, 0.8), Vector2(0.4, ARM_REST)])
		_arm_l = _k(e, [Vector2(0.0, 1.1), Vector2(0.4, ARM_REST)])
		_smile = 1.0
		return
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.15, 5.0), Vector2(0.45, -BUILD_DROP - 6.0), Vector2(0.6, -BUILD_DROP)])
	_squat = _k(t, [Vector2(0.15, 0.0), Vector2(0.45, 1.0)])
	var on := smoothstep(0.5, 0.8, t)
	# Cada tanto para y lo mira
	var look := smoothstep(0.75, 0.95, sin(t * 1.1 + i.vary)) * on
	var pat := sin(t * TAU * BUILD_PAT * 0.5) * (1.0 - look) * on
	_arm_r = lerpf(ARM_REST, 0.55 + 0.35 * pat, on)
	_arm_l = lerpf(ARM_REST, 1.05 - 0.25 * pat, on)
	_len_r = 1.0 + 0.15 * on
	_lean = 0.1 * on - 0.04 * look
	_rise += 3.0 * absf(pat)
	_head_drop = 12.0 * on - 14.0 * look
	_head_tilt = 0.08 * sin(t * 0.9 + i.vary)
	_mouth = 0.3 * look
	_smile = 0.3 + 0.7 * look

## Chapotea en la orilla: salta en el lugar (cae con cada salpicada, ver VillagerPlay) aleteando
## los brazos y riéndose.
func _splash(i: VillagerIdle) -> void:
	_arm_k = ARM_K
	var t := i.t
	var on := smoothstep(0.0, 0.25, t)
	if i.ending:
		on *= 1.0 - smoothstep(0.0, VillagerIdle.OUTRO[VillagerIdle.Act.SPLASH], i.end_t)
	var hop := absf(sin(t / VillagerPlay.SPLASH_EVERY * PI))
	_rise = (SPLASH_HOP * hop - 6.0 * pow(1.0 - hop, 6.0)) * on
	_lift_l = hop * 0.8 * on
	_lift_r = hop * 0.65 * on
	var flap := lerpf(0.9, -0.35, hop)
	_arm_l = lerpf(ARM_REST, flap, on)
	_arm_r = lerpf(ARM_REST, flap, on)
	_lean = 0.05 * on
	_head_drop = -6.0 * hop * on
	_mouth = 0.45 * hop * on
	_smile = 1.0

## Riega (ver VillagerFarm): estira el brazo con la calabaza sobre la planta, la inclina y la pasea
## mientras cae el agua, mirándola; después la endereza.
func _water(i: VillagerIdle) -> void:
	_arm_k = ARM_K
	var t := i.t
	var end := VillagerFarm.POUR.y
	var on := _k(t, [Vector2(0.0, 0.0), Vector2(0.4, 1.0), Vector2(end, 1.0), Vector2(end + 0.3, 0.3)])
	var pour := _k(t, [Vector2(0.25, 0.0), Vector2(VillagerFarm.POUR.x, 1.0), Vector2(end - 0.1, 1.0), Vector2(end + 0.15, 0.0)])
	var wave := sin(t * 5.0) * pour
	_arm_r = lerpf(ARM_REST, GOURD_ARM + 0.08 * wave, on)
	_arm_l = lerpf(ARM_REST, 1.0, on)
	_len_r = 1.0 + 0.1 * on
	_gourd_angle = GOURD_POUR * pour + 0.06 * wave
	_lean = 0.1 * on
	_head_drop = 8.0 * on
	_head_tilt = 0.05 * wave
	_smile = 0.7

## Cosecha: se estira hasta el choclo, tira y lo arranca de golpe (en VillagerFarm.PICK_AT), y lo revolea
## para el canasto.
func _pick(t: float) -> void:
	_arm_k = ARM_K
	var at := VillagerFarm.PICK_AT
	_arm_r = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.35, 0.3), Vector2(at - 0.05, 0.4), Vector2(at + 0.14, -0.5),
			Vector2(at + 0.5, ARM_REST)])
	_arm_l = _k(t, [Vector2(0.0, ARM_REST), Vector2(0.35, 0.8), Vector2(at + 0.14, 1.0), Vector2(at + 0.5, ARM_REST)])
	_len_r = _k(t, [Vector2(0.0, 1.0), Vector2(0.35, 1.2), Vector2(at + 0.14, 1.0)])
	_lean = _k(t, [Vector2(0.0, 0.0), Vector2(0.35, 0.12), Vector2(at - 0.05, 0.02), Vector2(at + 0.14, -0.1), Vector2(at + 0.5, 0.0)])
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(0.35, -8.0), Vector2(at - 0.05, -12.0), Vector2(at + 0.14, 10.0), Vector2(at + 0.4, 0.0)])
	_head_drop = _k(t, [Vector2(0.0, 0.0), Vector2(0.35, 8.0), Vector2(at + 0.14, -4.0), Vector2(at + 0.5, 0.0)])
	_smile = _k(t, [Vector2(at - 0.05, 0.2), Vector2(at + 0.14, 1.0)])

## Martilla (ver VillagerBuild): sube la maza para atrás, estirándose, y la baja de golpe (pega en
## HIT_AT); rebota apenas y vuelve a subir. Cada tanto ladea la cabeza para ver cómo va.
func _hammer(i: VillagerIdle) -> void:
	_arm_k = ARM_K * 1.6
	var c := fposmod(i.t, VillagerBuild.CYCLE)
	var hit := VillagerBuild.HIT_AT
	var end := VillagerBuild.CYCLE
	_arm_r = _k(c, [Vector2(0.0, 0.3), Vector2(hit - 0.14, -0.75), Vector2(hit, 0.5), Vector2(hit + 0.1, 0.4), Vector2(end, 0.3)])
	_mallet_angle = _k(c, [Vector2(0.0, -0.3), Vector2(hit - 0.14, -1.9), Vector2(hit, 0.25), Vector2(hit + 0.1, 0.0), Vector2(end, -0.3)])
	_arm_l = _k(c, [Vector2(0.0, 0.9), Vector2(hit - 0.14, 0.6), Vector2(hit, 1.1), Vector2(end, 0.9)])
	_lean = _k(c, [Vector2(0.0, 0.04), Vector2(hit - 0.14, -0.08), Vector2(hit, 0.14), Vector2(end, 0.04)])
	_rise = _k(c, [Vector2(0.0, 0.0), Vector2(hit - 0.14, 10.0), Vector2(hit, -10.0), Vector2(end, 0.0)])
	_head_tilt = 0.08 * sin(i.t * 0.9 + i.vary)
	_mouth = _k(c, [Vector2(hit - 0.1, 0.0), Vector2(hit, 0.25), Vector2(hit + 0.2, 0.0)])
	_smile = 0.6

## Escupe (un hereje, a la estatua: ver VillagerStatue): junta saliva tirando la cabeza para atrás, la
## larga de golpe para adelante (en VillagerStatue.SPIT_AT) y se queda mirándola con los brazos en jarra.
func _spit(t: float) -> void:
	_arm_k = ARM_K
	var at := VillagerStatue.SPIT_AT
	_lean = _k(t, [Vector2(0.0, 0.0), Vector2(at - 0.12, -0.16), Vector2(at + 0.04, 0.2), Vector2(at + 0.4, 0.0)])
	_head_tilt = _k(t, [Vector2(0.0, 0.0), Vector2(at - 0.12, -0.2), Vector2(at + 0.04, 0.16), Vector2(at + 0.4, 0.0)])
	_head_drop = _k(t, [Vector2(0.0, 0.0), Vector2(at - 0.12, -8.0), Vector2(at + 0.04, 14.0), Vector2(at + 0.4, 0.0)])
	_rise = _k(t, [Vector2(0.0, 0.0), Vector2(at - 0.12, 8.0), Vector2(at + 0.04, -6.0), Vector2(at + 0.3, 0.0)])
	var arms := _k(t, [Vector2(0.0, ARM_REST), Vector2(at - 0.12, 0.8), Vector2(at + 0.04, 1.0), Vector2(1.5, ARM_REST)])
	_arm_l = arms
	_arm_r = arms
	_mouth = _k(t, [Vector2(at - 0.1, 0.0), Vector2(at, 0.6), Vector2(at + 0.2, 0.0)])
	_smile = -0.8

## Rema (ver VillagerCanoe): sentado, estira los dos brazos para adelante, mete el remo y tira para
## atrás con todo el cuerpo; después lo saca y vuelve. Si se escapa del tiburón, con la boca abierta.
func _row() -> void:
	var c: VillagerCanoe = r.villager._canoe
	var s := c.stroke
	_arm_k = ARM_K
	_rise = -ROW_DROP
	_sit = 1.0
	_lean = _k(s, [Vector2(0.0, 0.14), Vector2(0.55, -0.08), Vector2(1.0, 0.14)])
	_arm_r = _k(s, [Vector2(0.0, 0.35), Vector2(0.55, 1.05), Vector2(0.8, 0.5), Vector2(1.0, 0.35)])
	_arm_l = _k(s, [Vector2(0.0, 1.0), Vector2(0.55, 1.45), Vector2(1.0, 1.0)])
	_paddle_angle = _k(s, [Vector2(0.0, 0.5), Vector2(0.55, 1.15), Vector2(0.8, 0.6), Vector2(1.0, 0.5)])
	if c.fleeing:
		_mouth = 0.4
		_smile = -0.8

## Lo que lleva en la mano: la lanza, la calabaza, la maza o el remo. Va después de la simulación (ver
## VillagerRig._process), con la mano ya en su lugar.
func tools(dt: float) -> void:
	spear(dt)
	gourd(dt)
	mallet(dt)
	paddle(dt)

## El remo (ver Paddle), mientras rema.
func paddle(dt: float) -> void:
	var v := r.villager
	var want := v.boat != null and v._canoe.rowing() and not v.dead
	_paddle_on = move_toward(_paddle_on, 1.0 if want else 0.0, SPEAR_SHOW_SPEED * dt)
	if _paddle_on <= 0.0:
		if _paddle:
			_paddle.visible = false
		return
	if _paddle == null:
		_paddle = Paddle.new()
		r.hip.add_child(_paddle)
	_in_hand(_paddle, _paddle_angle if _act == VillagerIdle.Act.ROW else 0.75, 0.0, _paddle_on)

## La maza (o el palo, yendo para la obra) del que construye (ver Mallet).
func mallet(dt: float) -> void:
	var v := r.villager
	var want := v._build.busy() and v.is_idle() and not v.dead
	_mallet_on = move_toward(_mallet_on, 1.0 if want else 0.0, SPEAR_SHOW_SPEED * dt)
	if _mallet_on <= 0.0:
		if _mallet:
			_mallet.visible = false
		return
	if _mallet == null:
		_mallet = Mallet.new()
		r.hip.add_child(_mallet)
	if want:
		_mallet.pole = v._build.carrying()
	var k := smoothstep(0.0, 1.0, w) if _act == VillagerIdle.Act.HAMMER else 0.0
	_in_hand(_mallet, lerpf(POLE_CARRY, _mallet_angle, k), 0.0, _mallet_on)

## La calabaza de regar (ver Gourd): colgando de la mano mientras la lleva, e inclinada regando.
func gourd(dt: float) -> void:
	var v := r.villager
	var want := v._farm.has_gourd() and v.is_idle() and not v.dead
	_gourd_on = move_toward(_gourd_on, 1.0 if want else 0.0, SPEAR_SHOW_SPEED * dt)
	if _gourd_on <= 0.0:
		if _gourd:
			_gourd.visible = false
		return
	if _gourd == null:
		_gourd = Gourd.new()
		r.hip.add_child(_gourd)
	var k := smoothstep(0.0, 1.0, w) if _act == VillagerIdle.Act.WATER else 0.0
	_in_hand(_gourd, _gourd_angle * k, 0.0, _gourd_on)
	_gourd.pouring = v._farm.pouring()

## La lanza (ver Spear): en la mano de adelante mientras va a pescar y pesca, y aparece y
## desaparece de a poco.
func spear(dt: float) -> void:
	var v := r.villager
	var fishing := _act == VillagerIdle.Act.FISH and w > 0.0
	var aboard := v.boat != null
	var want := (v._fish.busy() or v._canoe.has_spear() or (fishing and not aboard)) and (v.is_idle() or aboard) and not v.dead
	_spear_on = move_toward(_spear_on, 1.0 if want else 0.0, SPEAR_SHOW_SPEED * dt)
	if _spear_on <= 0.0:
		if _spear:
			_spear.visible = false
		return
	if _spear == null:
		_spear = Spear.new()
		r.hip.add_child(_spear)
	var k := smoothstep(0.0, 1.0, w) if _act == VillagerIdle.Act.FISH else 0.0
	var angle := lerp_angle(SPEAR_CARRY, _spear_angle, k)
	_in_hand(_spear, angle, _spear_thrust * k, _spear_on)
	_spear.fish = v._fish.caught or v._canoe.shows_fish()

## Pone item en la mano de adelante, girado angle y corrido push a lo largo (px de la imagen); show:
## 0 no se ve .. 1 entero. Se calcula en el espacio del rig, donde +x es para adelante.
func _in_hand(item: Node2D, angle: float, push: float, show: float) -> void:
	# Justo delante del brazo (por encima de la mano), aunque los brazos cambien de lugar (ver _order)
	var arm := r.arm_r.get_index()
	if item.get_index() < arm:
		r.hip.move_child(item, arm)
	elif item.get_index() > arm + 1:
		r.hip.move_child(item, arm + 1)
	var to_rig := (r.hip.get_parent() as Node2D).transform * r.hip.transform
	var hand := to_rig * (r.arm_r.transform * VillagerRig.HAND_R.get_center())
	var size := smoothstep(0.0, 1.0, show)
	var at := hand + Vector2.from_angle(angle) * push
	item.transform = to_rig.affine_inverse() * Transform2D(angle, Vector2(size, size), 0.0, at)
	item.visible = true

## La punta de la lanza (coords globales; si no la tiene, donde está él).
func spear_tip() -> Vector2:
	if _spear == null or not _spear.visible:
		return r.villager.global_position
	return _spear.global_transform * Vector2(Spear.TIP, 0.0)

## Puntas de pie: con el cuerpo arriba, los talones se despegan.
func _tiptoe() -> void:
	_lift_l = maxf(0.0, _rise) * 0.5 / VillagerRig.LIFT
	_lift_r = _lift_l

## El valor en t de una pista de claves (Vector2(segundo, valor), en orden), suavizado entre clave
## y clave (arranca y frena despacio). Antes de la primera vale lo de la primera, y después de la
## última, lo de la última.
static func _k(t: float, keys: Array) -> float:
	var a: Vector2 = keys[0]
	if t <= a.x:
		return a.y
	for i in range(1, keys.size()):
		var b: Vector2 = keys[i]
		if t < b.x:
			return lerpf(a.y, b.y, smoothstep(a.x, b.x, t))
		a = b
	return a.y
