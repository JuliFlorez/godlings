extends "res://tests/test_case.gd"
## Los juegos de los chicos (ver VillagerPlay): quién juega y dónde hacen el castillo.

## Una isla cuadrada de 400 px.
const ISLAND: PackedVector2Array = [Vector2(0, 0), Vector2(400, 0), Vector2(400, 400), Vector2(0, 400)]

var _v: Villager

func before_each() -> void:
	Game.reset()
	_v = Villager.new()

func after_each() -> void:
	_v.free()

func test_adults_dont_play() -> void:
	_v._age.age = VillagerAge.ADULT_AGE
	_v._play._cool = 0.0
	check(not _v._play.try_start(), "un grande no juega")

func test_needs_a_body() -> void:
	_v._age.age = 0.5
	_v._play._cool = 0.0
	check(not _v._play.try_start(), "sin esqueleto no juega")
	check(not _v._play.busy(), "ni queda jugando")

func test_beach_is_on_the_island() -> void:
	var offset := Vector2(22, 24)
	var taken: Array[Vector2] = []
	var spot := VillagerPlay.find_beach(ISLAND, Vector2(200, 390), offset, taken)
	check(spot != Vector2.INF, "encuentra un lugar")
	check(Geometry2D.is_point_in_polygon(spot, ISLAND), "el chico, sobre la isla")
	check(Geometry2D.is_point_in_polygon(spot + offset + Vector2(0, 8), ISLAND), "y el castillo, con arena alrededor")
	check(Geometry2D.get_closest_point_to_segment(spot, ISLAND[2], ISLAND[3]).distance_to(spot) < 80.0,
			"cerca de la orilla más cercana")

func test_beach_skips_taken() -> void:
	var offset := Vector2(22, 24)
	var taken: Array[Vector2] = []
	var first := VillagerPlay.find_beach(ISLAND, Vector2(200, 390), offset, taken)
	taken.append(first + offset)
	for i in 20:
		var spot := VillagerPlay.find_beach(ISLAND, Vector2(200, 390), offset, taken)
		check((spot + offset).distance_to(first + offset) >= 40.0, "no hace un castillo encima de otro")

func test_no_island_no_beach() -> void:
	var taken: Array[Vector2] = []
	check_eq(VillagerPlay.find_beach(PackedVector2Array(), Vector2.ZERO, Vector2.ZERO, taken), Vector2.INF, "sin isla, nada")

func test_castle_sides() -> void:
	var c := SandCastle.new()
	check_eq(c.free_side(), 0.0, "sin nadie haciéndolo no se suma nadie")
	c.builders[-1.0] = _v
	check_eq(c.free_side(), 1.0, "queda el otro lado")
	c.build(2.0)
	check(c.done(), "terminado")
	check_eq(c.free_side(), 0.0, "terminado ya no hay lugar")
	c.leave(_v)
	check(c.builders.is_empty(), "se fue")
	c.free()
