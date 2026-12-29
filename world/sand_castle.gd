extends Node2D
class_name SandCastle
## El castillo de arena que hacen los chicos en la orilla (ver VillagerPlay): empieza siendo un
## montoncito, le crecen la torre del medio y las de los costados y al final le ponen las almenas,
## la puerta y una banderita. Queda un rato y se desarma solo; si lo alcanza el diluvio, enseguida.
## No se guarda.

const LIFE := 45.0                # Lo que queda terminado (o a medio hacer) sin nadie
const EMPTY_LIFE := 6.0           # Si casi ni lo empezaron
const CRUMBLE := 3.0              # Lo que tarda en desarmarse

const C_SAND := Color(0.87, 0.68, 0.4)
const C_SHADE := Color(0.74, 0.55, 0.3)
const C_LINE := Color(0.45, 0.31, 0.17)
const C_FLAG := Color(0.9, 0.27, 0.22)

var progress := 0.0               # 0 nada .. 1 terminado
var builders := {}                # Lado (-1 izquierda, 1 derecha) -> el chico que lo está haciendo
var _alone := 0.0                 # Hace cuánto que no lo hace nadie
var _crumble := -1.0              # Desarmándose hace tanto (-1: entero)

func _ready() -> void:
	add_to_group("sandcastle")

func build(amount: float) -> void:
	progress = minf(1.0, progress + amount)
	queue_redraw()

func done() -> bool:
	return progress >= 1.0

## Se lo lleva una ola.
func wash() -> void:
	if not crumbling():
		_crumble = 0.0

func crumbling() -> bool:
	return _crumble >= 0.0

## El lado que queda libre para ayudar (0 si no hay, o si ya no se puede).
func free_side() -> float:
	if done() or crumbling() or builders.is_empty():
		return 0.0
	for side: float in [-1.0, 1.0]:
		if not builders.has(side):
			return side
	return 0.0

func leave(v: Villager) -> void:
	var side: Variant = builders.find_key(v)
	if side != null:
		builders.erase(side)

func _process(dt: float) -> void:
	for side: float in builders.keys():
		if not is_instance_valid(builders[side]):
			builders.erase(side)
	if _crumble < 0.0:
		_alone = _alone + dt if builders.is_empty() else 0.0
		if Storm.flooded_at(global_position) or _alone > (LIFE if progress > 0.25 else EMPTY_LIFE):
			_crumble = 0.0
	else:
		_crumble += dt
		var k := _crumble / CRUMBLE
		scale = Vector2(1.0 + 0.2 * k, maxf(0.25, 1.0 - 0.75 * k))
		modulate.a = 1.0 - smoothstep(0.4, 1.0, k)
		if k >= 1.0:
			queue_free()
	if progress > 0.85:
		queue_redraw()   # La banderita flamea

func _draw() -> void:
	if progress <= 0.0:
		return
	# El montón de abajo
	var wide := 17.0 * smoothstep(0.0, 0.25, progress)
	var mound := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		mound.append(Vector2(cos(a) * wide, sin(a) * 6.0 * smoothstep(0.0, 0.25, progress) + 2.0))
	if wide > 1.0:
		_shape(mound, C_SHADE)
	# Las torres de los costados (detrás de la del medio)
	var sides := smoothstep(0.55, 0.8, progress)
	for x: float in [-10.0, 10.0]:
		_tower(x, 8.0, 11.0 * sides)
	_tower(0.0, 11.0, 19.0 * smoothstep(0.25, 0.55, progress))
	if progress > 0.85:
		var door := PackedVector2Array([Vector2(-2.5, 0), Vector2(-2.5, -5), Vector2(0, -7), Vector2(2.5, -5), Vector2(2.5, 0)])
		draw_colored_polygon(door, C_LINE)
		var top := Vector2(0, -22.0)
		var up := 9.0 * smoothstep(0.85, 1.0, progress)
		draw_line(top, top + Vector2(0, -up), C_LINE, 1.2)
		var wave := sin(World.anim_time * 6.0) * 1.2
		draw_colored_polygon(PackedVector2Array([top + Vector2(0, -up), top + Vector2(8, -up + 2.5 + wave),
				top + Vector2(0, -up + 5.0)]), C_FLAG)

## Una torre de w de ancho y h de alto, apoyada en el montón; alta, con almenas.
func _tower(x: float, w: float, h: float) -> void:
	if h < 1.0:
		return
	var half := w * 0.5
	_shape(PackedVector2Array([Vector2(x - half, 0), Vector2(x - half + 0.8, -h), Vector2(x + half - 0.8, -h),
			Vector2(x + half, 0)]), C_SAND)
	draw_line(Vector2(x + half * 0.45, -1.0), Vector2(x + half * 0.4, -h + 1.0), C_SHADE, w * 0.18)
	if progress > 0.8:
		for dx: float in [-half + 1.6, 0.0, half - 1.6]:
			draw_rect(Rect2(x + dx - 1.1, -h - 2.5, 2.2, 2.6), C_SAND)
			draw_rect(Rect2(x + dx - 1.1, -h - 2.5, 2.2, 2.6), C_LINE, false, 0.7)

func _shape(pts: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(pts, color)
	var line := pts.duplicate()
	line.append(pts[0])
	draw_polyline(line, C_LINE, 1.0, true)
