extends "res://tests/test_case.gd"
## La ola gigante (ver Wave), la ráfaga (ver Gust), el techo que vuela (ver Hut.unroof) y la lluvia de
## comida (ver FoodRain y Fruit).

func after_each() -> void:
	Game.reset()

func test_wave_comes_and_goes() -> void:
	var w := Wave.new()
	w._front = 500.0
	w._back = 400.0
	var shore := 500.0 + Wave.FEET
	var top := w.line_at(Wave.APPROACH + Wave.CLIMB)
	check_eq(w.line_at(0.0), shore + Wave.FROM, "arranca mar adentro")
	check_eq(w.line_at(Wave.APPROACH), shore, "llega a la orilla")
	check(top < shore and top > 400.0 + Wave.FEET, "sube por la arena, sin llegar al fondo")
	check_eq(w.line_at(Wave.APPROACH + Wave.CLIMB + Wave.HOLD + Wave.RECEDE), shore + Wave.OUT, "y se los lleva mar adentro")
	check(not w.rolling() and w.recharge() == 1.0 and not w.aims, "recién hecha, quieta y lista")
	w.free()

func test_carried() -> void:
	var v := Villager.new()
	var w := Wave.new()
	check(v.can_be_swept(), "parado en la isla, se lo puede llevar")
	v.swept_away(w)
	check(v.in_water and v.carrier == w and not v.flooded, "va flotando con la ola")
	check(not v.can_be_swept(), "no lo agarra otra")
	check(not v.is_idle(), "no anda por la isla")
	v._water_physics(Villager.DROWN_DELAY + 1.0)
	check(not v.drowning, "mientras lo llevan no se ahoga")
	v.exit_water()
	check(v.in_water, "y levantado del agua no se cae solo")
	v._launch(Vector2.ZERO, false)
	check(v.carrier == null and v.falling, "si sale volando, ya no lo tiene nadie")
	v.free()
	w.free()

func test_gust_band() -> void:
	var g := {"at": Vector2(500, 400), "dir": 1.0, "t": 1.0, "seen": {}}
	check(Gust._passed(g, Vector2(600, 400)) > 0.0, "adelante, ya pasó")
	check(Gust._passed(g, Vector2(400, 400)) < 0.0, "atrás no agarra")
	check(Gust._passed(g, Vector2(600, 500)) < 0.0, "ni más arriba o más abajo de la franja")
	g.dir = -1.0
	check(Gust._passed(g, Vector2(400, 400)) > 0.0, "para la izquierda, al revés")
	Wind.gust = 1.0
	check(Wind.push(Vector2.ZERO, 0.0) > 1.0, "las palmeras se doblan")
	Wind.clear()
	check_eq(Wind.gust, 0.0, "y la partida nueva arranca sin ráfaga")

func test_unroof() -> void:
	var h := Decoration.make("hut") as Hut
	h.add_to_group("hut")
	check(h.done(), "entera")
	h.unroof(1.0)
	check(h.needs_work(), "sin techo queda en obra")
	check(h.built > 0.55, "pero con las paredes y la puerta")
	var hits := 0
	while not h.done() and hits < 500:
		h.hammer()
		hits += 1
	check(h.done(), "y se vuelve a techar")
	h.free()

func test_fruit() -> void:
	var f := Fruit.new()
	check(f.nutrition < Manna.NUTRITION and f.faith_gain < Manna.FAITH, "llena y convence menos que el pan")
	var r := FoodRain.new()
	check(r.good and r.sacrifices == 0 and not r.aims, "es un poder bueno")
	f.free()
	r.free()

func test_food_rain_needs_devotion() -> void:
	Game.reset()
	var r := FoodRain.new()
	r.unlocked = true
	Game.devotion = FoodRain.COST - 1.0
	r.set_armed(true)
	check(not r.armed, "sin devoción no llueve")
	check_eq(Game.devotion, FoodRain.COST - 1.0, "ni la gasta")
	r.free()
