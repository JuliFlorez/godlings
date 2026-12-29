extends "res://tests/test_case.gd"
## La obra de una choza (ver Hut.start_building y VillagerBuild): avanza a martillazos, los lugares
## alrededor y que nadie viva ahí hasta que está terminada.

const ISLAND: PackedVector2Array = [Vector2(-300, -300), Vector2(300, -300), Vector2(300, 300), Vector2(-300, 300)]
## Una isla que termina a la derecha de la choza
const NARROW: PackedVector2Array = [Vector2(-300, -300), Vector2(30, -300), Vector2(30, 300), Vector2(-300, 300)]

var _hut: Hut
var _v: Villager

func before_each() -> void:
	Game.reset()
	_hut = Hut.new()
	_hut.add_to_group("hut")   # (Los tests corren antes de que el árbol ande: no hay _ready)
	_v = Villager.new()
	_v.island_poly = ISLAND

func after_each() -> void:
	_hut.free()
	_v.free()

func test_starts_done() -> void:
	check(_hut.done() and not _hut.needs_work(), "la de una partida de antes ya está hecha")
	_hut.start_building()
	check(_hut.needs_work(), "la recién comprada hay que levantarla")
	check_eq(_hut.free_beds(), 0, "en obra no vive nadie")
	_hut.moving = true
	check(not _hut.needs_work(), "mientras la mueven no se construye")

func test_hammer() -> void:
	_hut.start_building()
	var hits := 0
	while not _hut.done() and hits < 1000:
		_hut.hammer()
		hits += 1
	check_eq(hits, ceili(Hut.BUILD_TIME / VillagerBuild.CYCLE), "los martillazos que lleva")
	check(not _hut.needs_work(), "terminada no hay más que hacer")

func test_spots() -> void:
	var taken := {}
	for n in Hut.SPOTS.size():
		var i := _hut.free_spot(_v)
		check(i >= 0 and not taken.has(i), "cada uno en un lugar distinto")
		taken[i] = true
		_hut.take_spot(i, _v)
	check_eq(_hut.free_spot(_v), -1, "con la obra llena no entra nadie más")
	_hut.leave_spot(_v)
	check(_hut.free_spot(_v) >= 0, "al irse deja el lugar")
	check(_hut.builders().is_empty(), "y ya no cuenta")

func test_spots_on_the_island() -> void:
	_v.island_poly = NARROW
	while _hut.free_spot(_v) >= 0:
		var i := _hut.free_spot(_v)
		check(Hut.SPOTS[i].x < 30.0, "no construyen desde el agua")
		_hut.take_spot(i, _v)
	check_eq(_hut.builders().size(), 2, "del lado de la isla entran dos")
