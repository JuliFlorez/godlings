extends "res://tests/test_case.gd"
## Lo que anda por el mar (ver SeaLife).

func test_fish_jump_outside_the_island() -> void:
	var radii := PackedFloat32Array()
	radii.resize(Sea.BINS)
	radii.fill(300.0)
	var center := Vector2(500, 500)
	for i in 40:
		var angle := -PI + TAU * i / 40.0
		var p := SeaLife.around(center, radii, angle, 1.2)
		var ground := (p - center) * Vector2(1.0, 1.0 / Sea.SQUASH)
		check(is_equal_approx(ground.length(), 360.0), "en el agua, pasando la orilla")

func test_whale_shows_beside_the_island() -> void:
	for i in 21:
		var x := SeaLife.beside_island(1200.0, 300.0, 900.0, i / 20.0)
		check(x + SeaLife.WHALE_HALF <= 300.0 or x - SeaLife.WHALE_HALF >= 900.0, "no la tapa la isla")
		check(x >= 0.0 and x <= 1200.0, "en pantalla")
	var x := SeaLife.beside_island(1200.0, 20.0, 1180.0, 0.7)
	check(x >= 0.0 and x <= 1200.0, "con la isla enorme igual queda en pantalla")
