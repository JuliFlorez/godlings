extends CanvasLayer
## Ciclo día/noche: mientras se juega (ver running) es automático: el sol sale, cruza el cielo
## despacio y al final del día (DAY_LENGTH) baja hasta el horizonte y se pone; sale la luna, y
## al final de la noche (NIGHT_LENGTH) se pone ella y vuelve a salir el sol (y es otro día, ver
## day). También se los puede arrastrar: bajás el sol hasta el horizonte y sale la luna (y al
## revés), y soltándolo más arriba o más abajo cambia la hora (ver _on_released: de mañana,
## más abajo es más temprano; de tarde, más tarde); queda donde lo soltaste y sigue desde ahí.
## El color del cielo, el de las nubes y el tinte del mundo dependen de qué tan bajo está el sol.
## Con la Luna de Sangre en el cielo todo se tiñe de rojo, y cuanto más se la
## alimenta, más rojo. Cada rayo ilumina todo un instante (ver flash). Con el diluvio
## (ver storm) se pone gris y oscuro, y las nubes tapan al sol y a la luna. Y a veces hay un
## eclipse (ver start_eclipse): la luna pasa por delante del sol y se hace de noche un ratito.
## Con la cámara en el cielo (menú de inicio, ver lift) se ve el colchón de nubes de allá
## arriba (CloudBank) y el cielo de arriba es más oscuro.

signal blood_moon_changed(active: bool)

@export var horizon_y := 408.0
@export var night_tint_path: NodePath

const BLOOD_FADE := 0.5     # Por segundo: qué tan rápido entra/sale el rojo
const LEVEL_FADE := 0.8     # Por segundo: qué tan rápido se enrojece al comer
const FLASH_FADE := 14.0    # Por segundo: qué tan rápido se apaga el destello de un rayo
const C_FLASH_SKY := Color(0.86, 0.9, 1.0)
const BIRDS_PARALLAX := 0.7 # Cuánto se mueven las gaviotas con la cámara (1 = igual que la isla)
## Cielo de altura: desde HIGH_FROM px de cámara arriba se va oscureciendo, hasta
## HIGH_DARK en HIGH_FULL (arriba de la pantalla; abajo, cerca de las nubes, no).
const HIGH_FROM := 300.0
const HIGH_FULL := 1500.0
const HIGH_DARK := 0.5
## Diluvio (ver Storm): con la tormenta el cielo se pone gris y todo se oscurece.
const C_STORM_SKY := Color(0.33, 0.38, 0.45)
const C_STORM_TINT := Color(0.62, 0.66, 0.74)   # Multiplica el tinte de ahora (de día y de noche)
const STORM_HIDE := 0.8          # Cuánto tapan las nubes de tormenta al sol y a la luna
## El eclipse: un disco negro cruza el sol de costado; en el medio lo tapa entero un rato.
const ECLIPSE_CROSS := 6.0       # Lo que tarda en taparlo (y en destaparlo)...
const ECLIPSE_HOLD := 7.0        # ...y lo que queda tapado
const ECLIPSE_R := 45.0          # El tamaño del disco
const ECLIPSE_HOURS := Vector2(0.08, 0.62)   # Entre qué horas del día puede pasar (ver phase)
const C_ECLIPSE_SKY := Color(0.06, 0.06, 0.17)
const C_ECLIPSE_TINT := Color(0.42, 0.42, 0.62)
## El día y la noche solos
const DAY_LENGTH := 240.0        # Segundos de día (de que sale el sol a que se pone)...
const NIGHT_LENGTH := 120.0      # ...y de noche
const RISE := 0.1                # Lo que tarda en subir el sol (o la luna) desde el horizonte, en parte del día (o de la noche)...
const DUSK := 0.7                # ...y desde dónde va bajando hasta el horizonte
const PATH_X := Vector2(860.0, 990.0)   # Mientras tanto cruza el cielo de acá hasta acá
const FULL_DAY := DAY_LENGTH + NIGHT_LENGTH   # Un día entero, con su noche

@onready var background: ColorRect = $Background
@onready var stars: Node2D = $Stars
@onready var clouds: Clouds = $Clouds
@onready var birds: Birds = $Birds
@onready var sun: Celestial = $Sun
@onready var moon: Moon = $Moon
@onready var night_tint: CanvasModulate = get_node_or_null(night_tint_path)

var night := 0.0   # 0 = mediodía, 1 = noche cerrada
## Si la partida está de noche (lo que se guarda): desde que se termina de poner el sol
## hasta que se termina de poner la luna, o desde que se carga una partida de noche.
var is_night := false
var blood_moon := false
## Lo pone World: el día y la noche pasan solos mientras se juega (en el menú de inicio, no).
var running := false
var clock := 0.0   # Segundos desde que salió el sol (o la luna)
var day := 1       # Qué día es: sube con cada amanecer
var resume := -1.0 # Al cargar una partida de noche: la hora de la noche (ver _start_night)
## Lo que pasó en este cuadro, en días (con esto envejecen los aldeanos, ver Villager): la hora
## que corre, y también lo que te salteás adelantando el sol o la luna (atrasarlos no devuelve días).
var passed := 0.0
var _skipped := 0.0
var _drift := Vector2.ZERO   # Lo soltaste fuera de su camino: lo que se corrió (se le va pasando al bajar)
## Cuánto llueve (lo pone Storm): 0 despejado, 1 tormenta cerrada.
var storm := 0.0
var bank: CloudBank
## Cuánto oscurece el eclipse: 0 nada, 1 el sol tapado entero.
var eclipse := 0.0
var _eclipse_t := -1.0   # Segundos desde que empezó (-1: no hay)
## Cuánto subió la cámara (ver World.lift). Lo lejano se mueve menos: el sol, la luna y
## las estrellas nada; las nubes y las gaviotas menos que la isla; el colchón de nubes,
## igual que la isla.
var lift := 0.0:
	set(v):
		lift = v
		clouds.camera_lift = v
		birds.position.y = v * BIRDS_PARALLAX
		bank.position.y = v

var _sky := Gradient.new()
var _tint := Gradient.new()
var _blood_sky := Gradient.new()
var _blood_tint := Gradient.new()
var _blood := 0.0   # 0 = cielo normal, 1 = teñido del todo
var _level := 0.0   # Qué tan alimentada está la luna (suavizado)
var _flash := 0.0   # Destello de un rayo: 1 = todo iluminado

func _ready() -> void:
	add_to_group("sky")   # Las antorchas leen `night` para saber cuándo prenderse
	# Pasa por lila y rosa para que el azul -> naranja no se vuelva gris
	_sky.offsets = PackedFloat32Array([0.0, 0.3, 0.45, 0.6, 0.8, 1.0])
	_sky.colors = PackedColorArray([
		Color(0.035, 0.627, 1.0),   # día
		Color(0.55, 0.62, 1.0),     # lila
		Color(1.0, 0.62, 0.72),     # rosa
		Color(1.0, 0.55, 0.3),      # atardecer
		Color(0.3, 0.14, 0.38),     # crepúsculo
		Color(0.02, 0.03, 0.12),    # noche
	])
	_tint.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	_tint.colors = PackedColorArray([
		Color(1, 1, 1),
		Color(1.0, 0.82, 0.7),
		Color(0.38, 0.42, 0.7),
	])
	# Luna de Sangre: de bordó oscuro (recién transformada) a rojo sangre (bien alimentada)
	_blood_sky.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_blood_sky.colors = PackedColorArray([
		Color(0.24, 0.03, 0.06),
		Color(0.45, 0.04, 0.05),
		Color(0.7, 0.05, 0.03),
	])
	_blood_tint.offsets = PackedFloat32Array([0.0, 1.0])
	_blood_tint.colors = PackedColorArray([
		Color(0.62, 0.4, 0.45),
		Color(0.95, 0.32, 0.28),
	])

	sun.horizon_y = horizon_y
	moon.horizon_y = horizon_y
	stars.max_y = horizon_y - 10.0
	clouds.max_y = horizon_y - 58.0
	moon.hide_below()

	sun.has_set.connect(_start_night)
	moon.has_set.connect(_start_day)
	sun.released.connect(_on_released.bind(sun))
	moon.released.connect(_on_released.bind(moon))

	# Encima de todo lo del cielo: al atravesarlo tapa también al sol y a la luna
	bank = CloudBank.new()
	add_child(bank)
	# El cielo de altura, sobre el fondo y debajo de todo lo demás
	var high := Painter.new()
	high.paint = _paint_high
	add_child(high)
	move_child(high, background.get_index() + 1)
	# El disco del eclipse, justo delante del sol
	var disc := Painter.new()
	disc.paint = _paint_eclipse
	add_child(disc)
	move_child(disc, sun.get_index() + 1)
	# El arcoíris de después del diluvio: detrás de las nubes
	var rainbow := Rainbow.new()
	rainbow.sky = self
	add_child(rainbow)
	move_child(rainbow, stars.get_index() + 1)

## Partida guardada de noche: mientras la cámara baja a la isla, el sol se pone (en
## sunset segundos) y después sale la luna.
func start_at_night(sunset: float) -> void:
	is_night = true
	sun.sink(sunset)

## Se puso el sol: sale la luna.
func _start_night() -> void:
	_skip(DAY_LENGTH - clock)   # Si lo bajaste antes de hora
	is_night = true
	_drift = Vector2.ZERO
	clock = maxf(resume, 0.0)
	resume = -1.0
	moon.rise(_path(0.0) if running else Vector2.INF)

## Se puso la luna: sale el sol, y es otro día.
func _start_day() -> void:
	_skip(NIGHT_LENGTH - clock)
	is_night = false
	_drift = Vector2.ZERO
	clock = 0.0
	day += 1
	sun.rise(_path(0.0) if running else Vector2.INF)

## Lo que va del día (o de la noche): 0 recién salido el sol (o la luna), 1 poniéndose.
func phase() -> float:
	return clampf(clock / (NIGHT_LENGTH if is_night else DAY_LENGTH), 0.0, 1.0)

## Dónde va el sol (o la luna) a la hora u del día (o de la noche): sube desde el horizonte
## (hasta RISE), cruza alto y desde DUSK baja hasta el horizonte.
func _path(u: float) -> Vector2:
	var y := lerpf(horizon_y + 40.0, sun.rest_pos.y, clampf(u / RISE, 0.0, 1.0))
	return Vector2(lerpf(PATH_X.x, PATH_X.y, u), lerpf(y, horizon_y + 40.0, _low(u)))

## Qué tanto bajó hacia el horizonte a la hora u: 0 hasta DUSK, 1 poniéndose.
func _low(u: float) -> float:
	return clampf((u - DUSK) / (1.0 - DUSK), 0.0, 1.0)

## La hora avanza: el que está afuera sigue su camino (corrido a donde lo soltaste, hasta que
## empieza a bajar) y al final se pone solo.
func _advance(dt: float) -> void:
	clock += dt
	var body: Celestial = moon if is_night else sun
	if not body.is_up or body.dragging:
		return
	var u := clock / (NIGHT_LENGTH if is_night else DAY_LENGTH)
	if u >= 1.0:
		body.sink()
	else:
		body.follow(_path(u) + _drift * (1.0 - _low(u)), dt)

## Lo soltaste sin ponerlo: la hora pasa a ser la que le toca a esa altura (de mañana, más
## abajo es más temprano; de tarde, más tarde; arriba del todo, lo más alto del día), y se
## queda donde lo soltaste: de ahí sigue su camino.
func _on_released(body: Celestial) -> void:
	var length := NIGHT_LENGTH if is_night else DAY_LENGTH
	var h := body.height_t()
	var u := clock / length
	if u < 0.5:
		u = RISE * (1.0 - h) if h > 0.01 else maxf(u, RISE)
	else:
		u = DUSK + (1.0 - DUSK) * h if h > 0.01 else minf(u, DUSK)
	_skip(u * length - clock)
	clock = u * length
	var low := _low(u)
	_drift = (body.position - _path(u)) / (1.0 - low) if low < 0.99 else Vector2.ZERO

## Adelantaste la hora secs segundos (mientras se juega; al cargar la partida, no).
func _skip(secs: float) -> void:
	if running and secs > 0.0:
		_skipped += secs / FULL_DAY

## Puede haber un eclipse ahora: de día, con el sol alto y a la vista.
func can_eclipse() -> bool:
	return _eclipse_t < 0.0 and not is_night and sun.visible and sun.is_up and not sun.creepy and storm < 0.1 \
			and phase() >= ECLIPSE_HOURS.x and phase() <= ECLIPSE_HOURS.y and sun.height_t() < 0.3

## La luna empieza a tapar el sol (un evento al azar, ver Calamities). Si bajás el sol, se termina.
func start_eclipse() -> void:
	_eclipse_t = 0.0

## Está pasando un eclipse.
func eclipsing() -> bool:
	return _eclipse_t >= 0.0

## Qué tan corrido está el disco del centro del sol, en radios: de 2.2 (de un lado) a 0 y a -2.2.
static func eclipse_offset(t: float) -> float:
	if t < ECLIPSE_CROSS:
		return 2.2 * (1.0 - t / ECLIPSE_CROSS)
	return -2.2 * maxf(0.0, t - ECLIPSE_CROSS - ECLIPSE_HOLD) / ECLIPSE_CROSS

func _update_eclipse(dt: float) -> void:
	eclipse = 0.0
	if _eclipse_t < 0.0:
		return
	_eclipse_t += dt
	if _eclipse_t >= ECLIPSE_CROSS * 2.0 + ECLIPSE_HOLD or is_night or not sun.visible:
		_eclipse_t = -1.0
		return
	eclipse = (1.0 - smoothstep(0.0, 1.1, absf(eclipse_offset(_eclipse_t)))) * (1.0 - smoothstep(0.35, 0.8, sun.height_t()))

## Un rayo ilumina el cielo y la isla (también de noche). amount: 0..1.
func flash(amount: float) -> void:
	_flash = maxf(_flash, amount)

func _process(dt: float) -> void:
	passed = _skipped + (dt / FULL_DAY if running else 0.0)
	_skipped = 0.0
	if running:
		_advance(dt)
	_flash = move_toward(_flash, 0.0, FLASH_FADE * dt)
	_update_eclipse(dt)
	# Si el sol no está en el cielo, es de noche
	night = sun.height_t() if sun.visible else 1.0

	var active := moon.creepy and moon.visible
	if active != blood_moon:
		blood_moon = active
		blood_moon_changed.emit(active)
	_blood = move_toward(_blood, 1.0 if active else 0.0, BLOOD_FADE * dt)
	_level = move_toward(_level, moon.feed_t(), LEVEL_FADE * dt)

	var storm_sky := C_STORM_SKY.darkened(night * 0.7)
	background.color = _sky.sample(night).lerp(_blood_sky.sample(_level), _blood).lerp(C_ECLIPSE_SKY, eclipse * 0.9) \
			.lerp(storm_sky, storm * 0.8).lerp(C_FLASH_SKY, _flash * 0.65)
	var star_red := 1.0 - 0.6 * _blood
	stars.modulate = Color(1.0, star_red, star_red, maxf(smoothstep(0.65, 1.0, night), eclipse * 0.9) * (1.0 - storm))
	# Con la tormenta el sol y la luna casi no se ven, detrás de las nubes
	var behind := Color(1.0, 1.0, 1.0, 1.0 - STORM_HIDE * storm)
	sun.modulate = behind
	moon.modulate = behind
	clouds.set_light(maxf(night, eclipse * 0.85), _blood, _flash, background.color, storm)
	bank.set_light(night, _blood, _flash, background.color)
	if night_tint:
		var tint := _tint.sample(night).lerp(_blood_tint.sample(_level), _blood).lerp(C_ECLIPSE_TINT, eclipse)
		night_tint.color = tint.lerp(tint * C_STORM_TINT, storm).lerp(Color.WHITE, _flash)

## El disco negro que tapa al sol, con la corona alrededor cuando lo tapa entero.
func _paint_eclipse(ci: CanvasItem) -> void:
	if _eclipse_t < 0.0:
		return
	var off := eclipse_offset(_eclipse_t)
	var at := sun.position + Vector2(off, off * -0.25) * ECLIPSE_R
	var show := sun.modulate.a * (1.0 - smoothstep(1.5, 2.2, absf(off))) * (1.0 - smoothstep(0.35, 0.8, sun.height_t()))
	var glow := smoothstep(0.85, 1.0, eclipse)
	if glow > 0.0:
		for i in 5:
			ci.draw_circle(at, ECLIPSE_R + 4.0 + i * 7.0, Color(1.0, 0.93, 0.8, 0.13 * glow), true, -1.0, true)
		for i in 18:   # Los rayos de la corona
			var d := Vector2.from_angle(TAU * i / 18.0 + World.anim_time * 0.05)
			var reach := ECLIPSE_R + 15.0 + 13.0 * absf(sin(i * 2.4 + World.anim_time * 0.8))
			ci.draw_line(at + d * ECLIPSE_R * 0.95, at + d * reach, Color(1.0, 0.96, 0.86, 0.5 * glow), 2.5, true)
	ci.draw_circle(at, ECLIPSE_R, Color(0.03, 0.03, 0.08).lerp(background.color.darkened(0.35), 1.0 - eclipse) * Color(1, 1, 1, show), true, -1.0, true)
	if glow > 0.0:
		ci.draw_arc(at, ECLIPSE_R, 0.0, TAU, 48, Color(1.0, 0.98, 0.9, glow), 2.5, true)

## Cielo de altura: degradé del color del cielo, más oscuro arriba, a transparente abajo.
func _paint_high(ci: CanvasItem) -> void:
	var dark := smoothstep(HIGH_FROM, HIGH_FULL, lift) * HIGH_DARK
	if dark <= 0.0:
		return
	var size := ci.get_viewport_rect().size
	var top := Color(background.color.darkened(0.55), dark)
	var clear := Color(top, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
			PackedColorArray([top, top, clear, clear]))
