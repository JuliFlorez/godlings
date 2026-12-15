extends "res://tests/test_case.gd"
## Pescar (ver VillagerFish y Fish): dónde se para a pescar y lo que deja el pez.

## Una isla alargada, con los costados derechos (ahí el agua queda al costado) y el resto inclinado.
const ISLAND := [Vector2(-200, -20), Vector2(-150, -60), Vector2(150, -60), Vector2(200, -20), Vector2(200, 20),
		Vector2(150, 60), Vector2(-150, 60), Vector2(-200, 20)]

func test_spot_at_the_tips() -> void:
	var poly := PackedVector2Array(ISLAND)
	var spot := VillagerFish.find_spot(poly, Vector2(150, 10))
	check(not spot.is_empty(), "encuentra dónde pescar")
	var p: Vector2 = spot[0]
	check(Geometry2D.is_point_in_polygon(p, poly), "adentro de la isla")
	check(p.x > 0.0, "en la punta que le queda más cerca")
	check(not spot[1], "con el agua a la derecha")
	spot = VillagerFish.find_spot(poly, Vector2(-150, 0))
	check((spot[0] as Vector2).x < 0.0 and spot[1], "y del otro lado, con el agua a la izquierda")

func test_spot_either_winding() -> void:
	var poly := PackedVector2Array(ISLAND)
	poly.reverse()
	var spot := VillagerFish.find_spot(poly, Vector2(150, 10))
	check(not spot.is_empty() and Geometry2D.is_point_in_polygon(spot[0], poly), "el polígono al revés también")

func test_no_island() -> void:
	check(VillagerFish.find_spot(PackedVector2Array(), Vector2.ZERO).is_empty(), "sin isla, no pesca")

func test_fish_leaves_bones() -> void:
	var v := Villager.new()
	var fish := Fish.new()
	fish._ready()
	v.hunger = 60.0
	check(fish.available(), "el pez tirado se lo puede comer cualquiera")
	fish.finish_eating(v)
	check_eq(v.hunger, 60.0 - Fish.NUTRITION, "le saca el hambre")
	check(not fish.available(), "quedan las espinas: ya no se come")
	check(not fish.is_in_group("food"), "ni lo busca nadie")
	fish.free()
	v.free()

func test_children_dont_fish() -> void:
	var v := Villager.new()
	v._age.age = 0.0
	v._fish._cool = 0.0
	check(not v._fish.can_fish(), "los chicos no pescan")
	v.free()
