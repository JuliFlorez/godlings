extends "res://tests/test_case.gd"
## Los cangrejos de la orilla (ver Crab).

## Una isla cuadrada de 400 px.
const ISLAND: PackedVector2Array = [Vector2(0, 0), Vector2(400, 0), Vector2(400, 400), Vector2(0, 400)]

func test_walks_along_the_shore() -> void:
	check(is_equal_approx(Crab.perimeter(ISLAND), 1600.0), "la vuelta entera")
	for i in 40:
		var p := Crab.shore_point(ISLAND, i / 40.0, 20.0)
		check(Geometry2D.is_point_in_polygon(p, ISLAND), "siempre sobre la isla")
		var edge := minf(minf(p.x, 400.0 - p.x), minf(p.y, 400.0 - p.y))
		check(edge <= 20.5, "cerca del borde")

func test_runs_away() -> void:
	var at := 0.125   # En el medio del lado de arriba
	var here := Crab.shore_point(ISLAND, at, 20.0)
	for threat: Vector2 in [here + Vector2(30, 0), here - Vector2(30, 0)]:
		var way := Crab.away(ISLAND, at, 20.0, threat)
		var next := Crab.shore_point(ISLAND, at + way * 0.02, 20.0)
		check(next.distance_to(threat) > here.distance_to(threat), "se aleja del que viene")

func test_digs_and_hides() -> void:
	var c := Crab.new()
	check(c.out(), "arranca a la vista")
	c.dig()
	check(not c.out(), "enterrándose ya no está a la vista")
	c.free()
