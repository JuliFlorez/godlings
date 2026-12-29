extends "res://tests/test_case.gd"
## Los visitantes (ver VisitorBoat) y el eclipse (ver Sky.start_eclipse).

func after_each() -> void:
	Game.reset()

func _boat(n: int) -> VisitorBoat:
	var b := VisitorBoat.new()
	b.state = Canoe.State.OUT
	for i in n:
		var v := Villager.new()
		v.boat = b
		b.crew.append(v)
	b.rower = b.crew[0]
	return b

func test_visiting() -> void:
	var b := _boat(2)
	var v := b.crew[0]
	var o := b.crew[1]
	check(v.visiting() and o.visiting(), "en la canoa son visitas")
	check(b.at_sea() and b.rowing(), "vienen remando")
	check(b.seat_of(v) != b.seat_of(o), "cada uno en su lugar")
	v._canoe.lose_boat(false)
	check(not v.visiting() and b.rower == o and b.state == Canoe.State.OUT, "si te llevás al que rema, sigue el otro")
	o._canoe.lose_boat(false)
	check_eq(b.state, Canoe.State.ADRIFT, "y sin nadie queda a la deriva")
	for x: Node in [v, o, b]:
		x.free()

func test_room() -> void:
	check(VisitorBoat.room_for(3, 10, 7), "entran justo")
	check(not VisitorBoat.room_for(3, 10, 8), "no entran")

func test_eclipse_covers_the_sun() -> void:
	var sky: GDScript = load("res://sky/sky.gd")
	check(sky.eclipse_offset(0.0) > 2.0, "arranca al costado del sol")
	check_eq(sky.eclipse_offset(sky.ECLIPSE_CROSS + sky.ECLIPSE_HOLD * 0.5), 0.0, "en el medio lo tapa")
	check(sky.eclipse_offset(sky.ECLIPSE_CROSS * 2.0 + sky.ECLIPSE_HOLD) < -2.0, "y se va por el otro lado")
