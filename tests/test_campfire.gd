extends "res://tests/test_case.gd"
## La fogata (ver Campfire y VillagerCamp): a qué hora se juntan, los lugares de la ronda y los peces.

## Una isla grande alrededor del 0, y otra que termina justo a la derecha de la fogata.
const ISLAND: PackedVector2Array = [Vector2(-300, -300), Vector2(300, -300), Vector2(300, 300), Vector2(-300, 300)]
const NARROW: PackedVector2Array = [Vector2(-300, -300), Vector2(5, -300), Vector2(5, 300), Vector2(-300, 300)]

## Lo que la fogata mira del cielo (ver Sky).
class FakeSky extends Node:
	var night := 1.0
	var is_night := true
	var blood_moon := false
	var clock := 0.0
	var at := 0.0

	func phase() -> float:
		return at

var _fire: Campfire
var _v: Villager

func test_footprint() -> void:
	var base := _fire.door()
	check_eq(_fire.footprint_point(base), base, "el medio")
	var edge := base.x + Campfire.HALF.x * Decoration.CAMPFIRE_SCALE
	check(absf(_fire.footprint_point(base + Vector2(500, 0)).x - edge) < 0.01, "hasta las piedras")

func before_each() -> void:
	Game.reset()
	_fire = Campfire.new()
	_fire.add_to_group("campfire")   # (Los tests corren antes de que el árbol ande: no hay _ready)
	_v = Villager.new()
	_v.island_poly = ISLAND

func after_each() -> void:
	_fire.free()
	_v.free()

func test_evening() -> void:
	var sky := FakeSky.new()
	check(Campfire.evening(sky), "recién salida la luna, se juntan")
	sky.clock = Campfire.EVENING + 1.0
	check(not Campfire.evening(sky), "más tarde se van a dormir")
	sky.clock = 0.0
	sky.blood_moon = true
	check(not Campfire.evening(sky), "con la Luna de Sangre, no")
	sky.blood_moon = false
	sky.is_night = false
	sky.night = 0.7
	sky.at = 0.95
	check(Campfire.evening(sky), "al atardecer, cuando ya oscureció")
	sky.at = 0.02
	check(not Campfire.evening(sky), "al amanecer no, aunque esté oscuro")
	sky.at = 0.5
	sky.night = 0.0
	check(not Campfire.evening(sky), "de día no")
	sky.free()
	check(not Campfire.evening(null), "sin cielo, no")

func test_make() -> void:
	var d := Decoration.make("campfire")
	check(d is Campfire and d.kind == "campfire", "make da una Campfire")
	d.free()

func test_seats() -> void:
	var taken := {}
	for n in Campfire.SEATS.size():
		var i := _fire.free_seat(_v)
		check(i >= 0 and not taken.has(i), "cada uno en un lugar distinto")
		taken[i] = true
		_fire.take_seat(i, _v)
	check_eq(_fire.free_seat(_v), -1, "llena no entra nadie más")
	_fire.leave_seat(_v)
	check(_fire.free_seat(_v) >= 0, "al irse deja el lugar")

func test_seats_on_the_island() -> void:
	_v.island_poly = NARROW
	var n := 0
	while _fire.free_seat(_v) >= 0:
		var i := _fire.free_seat(_v)
		check(Campfire.SEATS[i].x < 5.0, "no se sientan en el agua")
		_fire.take_seat(i, _v)
		n += 1
	check(n > 0, "pero del lado de la isla sí")

func test_fish() -> void:
	check_eq(_fire.free_sticks(), Campfire.STICKS, "sin peces entran todos")
	for i in Campfire.STICKS + 2:
		_fire.hang_fish()
	check_eq(_fire.roasts().size(), Campfire.STICKS, "no entran más que los palitos")
	check_eq(_fire.free_sticks(), 0, "y no hace falta pescar más")
	var r := _fire.roasts()[0]
	check(not r.available(), "crudo no se come")
	r.cook(Campfire.Roast.COOK_TIME * 2.0)
	check(r.available(), "cocinado sí")
	_v.hunger = 80.0
	r.finish_eating(_v)
	check_eq(_v.hunger, 80.0 - Campfire.Roast.NUTRITION, "saca el hambre")
	check_eq(_fire.free_sticks(), 1, "y deja lugar para otro")
