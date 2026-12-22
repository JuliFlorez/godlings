extends "res://tests/test_case.gd"
## Juntar formas en un solo dibujo (ver Batch).

func test_batch_joins_shapes() -> void:
	var b := Batch.new()
	b.line(Vector2.ZERO, Vector2(10, 0), Color.WHITE, 2.0)
	b.ellipse(Vector2.ZERO, 3.0, 3.0, Color.WHITE, 8)
	check_eq(b.triangles(), 2 + 6, "dos de la línea y seis del círculo")
