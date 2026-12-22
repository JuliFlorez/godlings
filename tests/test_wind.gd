extends "res://tests/test_case.gd"
## El viento (ver Wind) y lo que se mece con él (ver Decoration).

func before_each() -> void:
	Game.reset()

func after_each() -> void:
	Game.reset()

func test_breeze_is_gentle() -> void:
	for i in 200:
		var w := Wind.push(Vector2(i * 13.0, 500.0), i * 0.37)
		check(w >= Wind.BREEZE - 0.001, "siempre sopla algo, para la derecha")
		check(w < 1.0, "sin diluvio, suave")

func test_storm_blows_harder() -> void:
	var calm := Wind.push(Vector2(300, 500), 4.0)
	Storm.rain = 1.0
	check(Wind.push(Vector2(300, 500), 4.0) > calm + 0.5, "con el diluvio, mucho más")

func test_tornado_pulls_toward_it() -> void:
	var at := Vector2(500, 500)
	Wind.set_tornado(at, 1.0)
	check(Wind.push(at + Vector2(80, 0), 1.0) < 0.0, "a la derecha del tornado, se van para la izquierda")
	check(Wind.push(at - Vector2(80, 0), 1.0) > 1.0, "a la izquierda, con fuerza para la derecha")
	var far := at + Vector2(Wind.TORNADO_R + 50.0, 0)
	check(is_equal_approx(Wind.push(far, 1.0), Wind.breeze(far.x, 1.0)), "lejos no llega")
	Wind.set_tornado(at, 0.0)
	check(Wind.push(at + Vector2(80, 0), 1.0) > 0.0, "sin tornado, la brisa de siempre")

func test_coconuts_follow_the_palm() -> void:
	var top := Decoration.palm_top(0.5)
	check(Decoration.bent_top(0.5, 1.0).x > top.x, "doblada a la derecha")
	check(Decoration.bent_top(0.5, -1.0).x < top.x, "doblada a la izquierda")
	check(Decoration.bent_top(0.5, 0.0) == top, "sin viento, derecha como siempre")

func test_leaves_can_be_drawn_with_any_wind() -> void:
	# Una hoja que se cruza sobre sí misma no se puede dibujar: ver que ninguna lo haga
	var bad := 0
	for step in range(-18, 19):
		for i in Decoration.PALM_LEAVES.size():
			for shake: float in [-0.17, -0.1, -0.05, 0.0, 0.05, 0.1, 0.17]:
				if Geometry2D.triangulate_polygon(Decoration.palm_leaf(i, step * 0.1, shake)[0]).is_empty():
					bad += 1
	check_eq(bad, 0, "hojas que no se pueden dibujar")
