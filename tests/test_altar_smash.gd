extends "res://tests/test_case.gd"
## El altar se rompe con los poderes (ver Altar.smash): hasta dónde llega lo que ocupa en el piso.

func test_footprint() -> void:
	var d := Decoration.make("altar")
	var half := Decoration.ALTAR_HALF_W * Decoration.ALTAR_SCALE
	check_eq(d.footprint_point(Vector2(500, Decoration.LIFT)), Vector2(half, Decoration.LIFT), "llega hasta el brasero")
	check_eq(d.footprint_point(Vector2(10, Decoration.LIFT)), Vector2(10, Decoration.LIFT), "adentro, el mismo punto")
	var top := Vector2(0, Decoration.LIFT + Decoration.ALTAR_TOP * Decoration.ALTAR_SCALE)
	check_eq(d.footprint_point(top), top, "apuntarle a la piedra de arriba también vale")
	d.free()
	var t := Decoration.make("torch")
	check_eq(t.footprint_point(Vector2(500, 0)), Vector2(0, Decoration.LIFT), "la antorcha es un punto")
	t.free()
