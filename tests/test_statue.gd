extends "res://tests/test_case.gd"
## La estatua del dios (ver Statue y VillagerStatue): hasta dónde llega, las escupidas y los lugares.

const ISLAND: PackedVector2Array = [Vector2(-300, -300), Vector2(300, -300), Vector2(300, 300), Vector2(-300, 300)]

var _s: Statue
var _v: Villager

func before_each() -> void:
	Game.reset()
	_s = Statue.new()
	_s.add_to_group("statue")   # (Los tests corren antes de que el árbol ande: no hay _ready)
	_v = Villager.new()
	_v.island_poly = ISLAND

func after_each() -> void:
	_s.free()
	_v.free()

func test_make() -> void:
	var d := Decoration.make("statue")
	check(d is Statue and d.kind == "statue", "make da una Statue")
	d.free()

func test_reach() -> void:
	check(_s.reaches(Vector2(Statue.AURA_RADIUS - 5.0, Decoration.LIFT)), "cerca hace efecto")
	check(not _s.reaches(Vector2(Statue.AURA_RADIUS + 5.0, Decoration.LIFT)), "lejos no")

func test_spit() -> void:
	check_eq(_s.power(), 1.0, "limpia convence del todo")
	_s.spit(Vector2(-40, 0))
	check_eq(_s.stains, 0, "la escupida va volando")
	_s._update_spits(Statue.SPIT_TIME)
	check_eq(_s.stains, 1, "y llega")
	check(_s.power() < 1.0, "sucia convence menos")
	for i in 5:
		_s.spit(Vector2(-40, 0))
	_s._update_spits(Statue.SPIT_TIME)
	check_eq(_s.stains, Statue.DIRT_MAX, "hasta un tope")
	check(_s.power() > 0.0, "y siempre algo convence")
	for i in 5:
		_s.clean()
	check_eq(_s.stains, 0, "se limpia")

func test_spots() -> void:
	for n in Statue.SPOTS.size():
		var i := _s.free_spot(_v)
		check(i >= 0, "hay lugar")
		_s.take_spot(i, _v)
	check_eq(_s.free_spot(_v), -1, "llena no entra nadie más")
	_s.leave_spot(_v)
	check(_s.free_spot(_v) >= 0, "al irse deja el lugar")
