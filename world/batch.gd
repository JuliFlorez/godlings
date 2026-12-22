class_name Batch
extends RefCounted
## Junta muchas formas chiquitas de colores en un solo dibujo: en esta máquina cada círculo o
## polígono suelto cuesta una llamada de dibujo aparte, y muchos juntos bajan los FPS. Se arman
## con ellipse / line / fan y se dibujan todas de una con draw (respeta el draw_set_transform que
## haya puesto en el lienzo).

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()

## Un polígono convexo (o cualquiera que se pueda abrir en abanico desde el primer punto).
func fan(pts: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	for p in pts:
		_points.append(p)
		_colors.append(color)
	for i in range(1, pts.size() - 1):
		_indices.append_array([first, first + i, first + i + 1])

func ellipse(c: Vector2, rx: float, ry: float, color: Color, n := 10) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	fan(pts, color)

func line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	fan(PackedVector2Array([a + side, b + side, b - side, a - side]), color)

## Cuántos triángulos lleva.
func triangles() -> int:
	return _indices.size() / 3

func draw(ci: CanvasItem) -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _indices, _points, _colors)
