class_name Wind
## El viento de la isla, para lo que se mece con él (las palmeras y los arbustos, ver Decoration):
## una brisa que va y viene en rachas que cruzan la isla de izquierda a derecha (como las nubes),
## mucho más fuerte con el diluvio, y cerca del tornado todo se va hacia él.
## Una ráfaga del jugador (ver Gust) empuja todo para su lado un momento.
## El empuje es un número con signo: positivo hacia la derecha; la brisa anda por BREEZE.

const BREEZE := 0.25         # Lo que sopla siempre...
const GUST := 0.55           # ...lo que suman las rachas...
const STORM := 0.95          # ...y lo que suma el diluvio en lo más fuerte
const TORNADO := 1.7         # Cuánto tira el tornado, al lado suyo...
const TORNADO_R := 300.0     # ...y hasta dónde llega (px)
const GUST_PUSH := 1.6       # La ráfaga de viento, en lo más fuerte
const MAX_PUSH := 1.8

static var _tornado_at := Vector2.ZERO
static var gust := 0.0                   # -1..1: la ráfaga de ahora y para dónde (ver Gust)
static var _tornado_k := 0.0             # 0..1: cuánto bajó el embudo (0: no hay tornado)

## Lo de la partida que guarda en estáticos (ver Game.reset).
static func clear() -> void:
	_tornado_at = Vector2.ZERO
	_tornado_k = 0.0
	gust = 0.0

## El tornado avisa dónde toca el piso y cuánto bajó (ver Tornado).
static func set_tornado(at: Vector2, k: float) -> void:
	_tornado_at = at
	_tornado_k = k

## La brisa y el diluvio en la columna x, en el momento t: las rachas viajan hacia la derecha.
static func breeze(x: float, t: float) -> float:
	var wave := sin(t * 0.9 - x * 0.007) * 0.65 + sin(t * 0.37 - x * 0.003 + 2.0) * 0.45
	return BREEZE + GUST * maxf(0.0, wave) + STORM * Storm.rain

## El empuje sobre algo parado en p (punto del piso), en el momento t.
static func push(p: Vector2, t: float) -> float:
	var total := breeze(p.x, t) + gust * GUST_PUSH
	if _tornado_k > 0.0:
		# La distancia en el piso, que se ve aplastado (como la mira del tornado)
		var to := (_tornado_at - p) * Vector2(1.0, 1.0 / Tornado.AIM_SQUASH)
		var near := clampf(1.0 - to.length() / TORNADO_R, 0.0, 1.0)
		# Justo encima no hay costado hacia donde tirar: pasa de un lado al otro de a poco
		total = lerpf(total, clampf(to.x / 40.0, -1.0, 1.0) * TORNADO, near * _tornado_k)
	return clampf(total, -MAX_PUSH, MAX_PUSH)
