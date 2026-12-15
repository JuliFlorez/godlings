extends "res://tests/test_case.gd"
## Tumbas y duelo (ver Grave y VillagerGrief): dónde queda la tumba, las visitas y el guardado.

const ISLAND := [Vector2(-200, -60), Vector2(200, -60), Vector2(200, 60), Vector2(-200, 60)]

func test_spot_where_the_body_was() -> void:
	var poly := PackedVector2Array(ISLAND)
	var taken: Array[Vector2] = []
	check_eq(Grave.spot(poly, Vector2(30, 10), taken), Vector2(30, 10), "en la isla, donde quedó el cuerpo")

func test_spot_on_the_shore() -> void:
	var poly := PackedVector2Array(ISLAND)
	var taken: Array[Vector2] = []
	var p := Grave.spot(poly, Vector2(260, 0), taken)
	check(Geometry2D.is_point_in_polygon(p, poly), "si se murió en el agua, en la isla")
	check(p.x > 150.0, "en la orilla más cerca")

func test_spot_away_from_other_graves() -> void:
	var poly := PackedVector2Array(ISLAND)
	var taken: Array[Vector2] = [Vector2(0, 0)]
	var p := Grave.spot(poly, Vector2(5, 0), taken)
	check(p.distance_to(Vector2.ZERO) >= Grave.GAP, "no queda encima de otra tumba")
	check(Geometry2D.is_point_in_polygon(p, poly), "y sigue en la isla")

func test_visits_leave_flowers() -> void:
	var v := Villager.new()
	v.id_number = 7
	var g := Grave.new()
	g.mourners = {7: 2}
	check(g.mourned_by(v), "le falta llorarlo")
	g.visited(v)
	check_eq(g.mourners.get(7, 0), 1, "una vez menos")
	check_eq(g.flowers.size(), 1, "le dejó una flor")
	g.visited(v)
	check(not g.mourned_by(v), "ya no le falta")
	g.free()
	v.free()

func test_sinking_forgets_mourners() -> void:
	var v := Villager.new()
	v.id_number = 3
	var g := Grave.new()
	g.mourners = {3: 1}
	g.sink()
	check(not g.mourned_by(v), "la que se hunde ya no la van a llorar")
	g.free()
	v.free()

func test_free_sides() -> void:
	var a := Villager.new()
	var b := Villager.new()
	var g := Grave.new()
	tree.root.add_child(g)   # (Usa dónde está)
	check_eq(g.free_side(Vector2(-50, 0)), -1.0, "del lado que viene")
	g.visitors[a] = -1.0
	check_eq(g.free_side(Vector2(-50, 0)), 1.0, "si está ocupado, del otro")
	g.visitors[b] = 1.0
	check_eq(g.free_side(Vector2(-50, 0)), 0.0, "con los dos ocupados, no hay lugar")
	g.free()
	a.free()
	b.free()

func test_save_round_trip() -> void:
	var g := Grave.new()
	g.dead_id = 4
	g.full_name = "Gorio Zeñano"
	g.mourners = {2: 3, 5: 1}
	g.age = 42.0
	g.flowers.append(0.5)
	g.variant = 0.25
	var back := Grave.from_dict(g.to_dict())
	check_eq(back.dead_id, 4, "el carnet")
	check_eq(back.full_name, "Gorio Zeñano", "el nombre")
	check_eq(back.mourners, {2: 3, 5: 1}, "los que lo van a llorar")
	check_eq(back.age, 42.0, "lo vieja que es")
	check_eq(back.flowers.size(), 1, "las flores")
	check_eq(back.variant, 0.25, "cómo quedó la piedra")
	g.free()
	back.free()
