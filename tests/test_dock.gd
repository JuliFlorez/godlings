extends "res://tests/test_case.gd"
## El muelle (ver Dock) y la canoa (ver Canoe): dónde se acomoda, los golpes y quién se la lleva.

const ISLAND: PackedVector2Array = [Vector2(-300, 0), Vector2(0, -60), Vector2(300, 0), Vector2(150, 50), Vector2(-150, 50)]

func test_make() -> void:
	var d := Decoration.make("dock")
	check(d is Dock and d.kind == "dock", "make da un Dock")
	d.free()

func test_snap() -> void:
	for p: Vector2 in [Vector2(20, -40), Vector2(-900, 0), Vector2(900, 500)]:
		var at := Dock.snap_to(p, ISLAND)
		check(Geometry2D.is_point_in_polygon(at, ISLAND), "queda adentro de la isla (%s)" % p)
		check_eq(at.y, Dock.front_y(ISLAND, at.x) - Dock.INSET, "en la orilla de adelante")
		check_eq(Dock.snap_to(at, ISLAND), at, "y si ya está ahí, no se mueve")
	check_eq(Dock.front_y(ISLAND, 0.0), 50.0, "el borde de adelante, no el de atrás")

func test_gap() -> void:
	var d := Dock.new()
	var other := Dock.new()
	var rock := Decoration.make("rock")
	check(d.gap_to(other) > d.gap_to(rock), "dos muelles van más separados")
	for x: Node in [d, other, rock]:
		x.free()

func test_aboard() -> void:
	Game.reset()
	var v := Villager.new()
	var c := Canoe.new()
	check(v.is_idle(), "en la isla")
	c.board(v)
	v.boat = c
	check_eq(v.body(), Villager.Body.ABOARD, "arriba de la canoa")
	check(not v.is_idle(), "no anda por la isla")
	check(c.at_sea(), "la ve el tiburón")
	v._canoe.lose_boat(false)
	check(v.boat == null and v.is_idle(), "la dejó")
	check_eq(c.state, Canoe.State.ADRIFT, "y queda a la deriva")
	v.boat = c
	c.board(v)
	v._canoe.lose_boat(true)
	check_eq(c.state, Canoe.State.SUNK, "o se da vuelta")
	c.free()
	v.free()
