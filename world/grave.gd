extends Node2D
class_name Grave
## La tumba de un aldeano que se murió: una piedra parada, con la hoja de tres puntas que llevan
## pintada en la frente tallada, y adelante un montículo de arena. Queda donde quedó el cuerpo (o,
## si se lo llevó el mar, el tiburón o la Luna, en la orilla más cerca) y la deja el aldeano al
## desaparecer (ver leave y Villager._exit_tree). Su pareja, su familia y sus amigos vienen cada
## tanto a llorarlo y le dejan una flor (ver VillagerMourn): mourners dice quiénes y cuántas veces
## les falta venir. Cuando ya nadie viene a llorarlo (o es muy vieja, o hay demasiadas) se hunde de
## a poco en la arena. Con el mouse encima, o con alguien llorando ahí, muestra el nombre.
## El origen queda LIFT px arriba de la base, igual que el de las decoraciones y el de los
## aldeanos (así el orden por Y es parejo). Se guarda con la partida (ver to_dict / from_dict).

const LIFT := Decoration.LIFT
const MAX := 12                  # Las que puede haber: con una más, la más vieja se hunde
const LINGER := 360.0            # Cuando ya nadie viene a llorarlo, dura esto...
const LIFE_MAX := 1500.0         # ...(y aunque vengan, no más que esto)...
const SINK_TIME := 3.0           # ...y después se hunde en la arena
const SINK_DEPTH := 22.0
const GAP := 26.0                # Distancia mínima entre tumbas
const INSET := 14.0              # Si quedó fuera de la isla, así de adentro del borde
const STAND := 23.0              # Los que lo lloran se arrodillan así de al costado
const CHECK := 5.0               # Cada cuánto se fija si los que lo lloraban siguen vivos
const MAX_FLOWERS := 5
const HOVER := Rect2(-13.0, 4.0, 26.0, 30.0)   # Donde la agarra el mouse (relativo al origen)
const STONE_H := 22.0            # Lo alto de la piedra
const NAME_GAP := 7.0            # El nombre, así de abajo del montículo (como si estuviera escrito en la arena)

const C_STONE := Color(0.6, 0.6, 0.64)
const C_STONE_LIT := Color(0.72, 0.72, 0.76)
const C_LINE := Color(0.3, 0.3, 0.34)
const C_CARVE := Color(0.38, 0.38, 0.43)
const C_MOUND := Color(0.84, 0.68, 0.4)
const C_MOUND_DARK := Color(0.7, 0.53, 0.29)
const C_STEM := Color(0.2, 0.55, 0.22)

var dead_id := 0
var full_name := ""
var mourners := {}               # Número de carnet -> veces que le falta venir a llorarlo
var age := 0.0                   # Segundos desde que está
var flowers: Array[float] = []   # Las flores que le dejaron: dónde, a lo ancho del montículo (-1..1)
var variant := 0.5               # Lo inclinada que quedó la piedra
var visitors := {}               # Villager -> lado donde se arrodilla (-1 o 1)
var _sink := 0.0                 # 0 parada .. 1 ya hundida
var _sinking := false
var _check := 0.0
var _tag: Label

func _ready() -> void:
	add_to_group("grave")
	_check = randf() * CHECK
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud:
		_tag = UiStyle.label(full_name, 12, UiStyle.C_MUTED)
		_tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # Es un nombre: no se traduce
		UiStyle.outline(_tag, 4)
		_tag.visible = false
		hud.add_tag(_tag)
	# Si ya hay demasiadas, la más vieja se va
	var all := get_tree().get_nodes_in_group("grave").filter(func(g: Grave) -> bool: return not g._sinking)
	if all.size() > MAX:
		var oldest: Grave = all[0]
		for g: Grave in all:
			if g.age > oldest.age:
				oldest = g
		oldest.sink()

func _exit_tree() -> void:
	if is_instance_valid(_tag):
		_tag.queue_free()

func _process(dt: float) -> void:
	age += dt
	_check -= dt
	if _check <= 0.0:
		_check = CHECK
		_forget_gone()
	if not _sinking and ((mourners.is_empty() and age >= LINGER) or age >= LIFE_MAX):
		sink()
	if _sinking:
		_sink = minf(1.0, _sink + dt / SINK_TIME)
		modulate.a = 1.0 - smoothstep(0.5, 1.0, _sink)
		queue_redraw()
		if _sink >= 1.0:
			queue_free()
			return
	for o: Villager in visitors.keys():
		if not is_instance_valid(o):
			visitors.erase(o)
	_show_name()

## Se hunde en la arena y desaparece. Los que venían a llorarlo ya no vienen.
func sink() -> void:
	_sinking = true
	mourners.clear()

func sinking() -> bool:
	return _sinking

## Le falta venir a llorarlo a o.
func mourned_by(o: Villager) -> bool:
	return not _sinking and mourners.get(o.id_number, 0) > 0

## Dónde se arrodilla el que lo llora, del lado side (coords globales).
func stand_at(side: float) -> Vector2:
	return global_position + Vector2(STAND * side, 1.0)

## El lado libre más cerca de from (si no hay ninguno, 0).
func free_side(from: Vector2) -> float:
	var taken: Array = visitors.values()
	var first := -1.0 if from.x < global_position.x else 1.0
	for side: float in [first, -first]:
		if side not in taken:
			return side
	return 0.0

## o vino a llorarlo: le dejó una flor y le queda una vez menos.
func visited(o: Villager) -> void:
	var left: int = mourners.get(o.id_number, 0) - 1
	if left > 0:
		mourners[o.id_number] = left
	else:
		mourners.erase(o.id_number)
	var side: float = visitors.get(o, 0.0)
	if flowers.size() >= MAX_FLOWERS:
		flowers.remove_at(0)
	flowers.append(clampf(side * 0.6 + randf_range(-0.35, 0.35), -1.0, 1.0))
	queue_redraw()

## Los que se murieron (o ya no están en la isla) no van a venir a llorarlo.
func _forget_gone() -> void:
	if mourners.is_empty():
		return
	var alive := {}
	for node in get_tree().get_nodes_in_group("villager"):
		var o := node as Villager
		if o and o.is_alive():
			alive[o.id_number] = true
	for id: int in mourners.keys():
		if not alive.has(id):
			mourners.erase(id)

## El nombre, con el mouse encima o con alguien llorándolo.
func _show_name() -> void:
	if _tag == null:
		return
	var hovered := HOVER.has_point(get_global_mouse_position() - global_position)
	_tag.visible = (hovered or not visitors.is_empty()) and not _sinking and is_visible_in_tree()
	if not _tag.visible:
		return
	if _tag.text != full_name:
		_tag.text = full_name
		_tag.reset_size()
	var under := get_global_transform_with_canvas() * Vector2(0.0, LIFT + NAME_GAP)
	_tag.position = (under - Vector2(_tag.size.x * 0.5, 0.0)).round()

func _draw() -> void:
	var base := Vector2(0.0, LIFT + _sink * SINK_DEPTH)
	paint(self, base, variant, flowers)

## La tumba con la base en base: la piedra (inclinada según variant), el montículo y las flores.
static func paint(ci: CanvasItem, base: Vector2, v: float, on_top: Array[float]) -> void:
	var tilt := (v - 0.5) * 0.16
	# La piedra: un canto parado con la punta redonda
	var hw := 8.0
	var h := STONE_H
	var stone := PackedVector2Array()
	stone.append(Vector2(-hw, -1.0))
	for i in 11:
		var a := PI + PI * i / 10.0
		stone.append(Vector2(cos(a) * hw, -h + hw + sin(a) * hw))
	stone.append(Vector2(hw, -1.0))
	var tr := Transform2D(tilt, base + Vector2(0.0, -3.0))
	stone = tr * stone
	ci.draw_colored_polygon(stone, C_STONE)
	var lit := PackedVector2Array([tr * Vector2(-hw + 2.0, -3.0), tr * Vector2(-hw + 2.0, -h + hw), tr * Vector2(-2.0, -h + 2.5),
			tr * Vector2(-3.5, -3.0)])
	ci.draw_colored_polygon(lit, C_STONE_LIT)
	var closed := stone.duplicate()
	closed.append(stone[0])
	ci.draw_polyline(closed, C_LINE, 1.4, true)
	# La hoja de tres puntas tallada (la que llevan pintada en la frente)
	var c := tr * Vector2(0.0, -h + 9.5)
	var up := tr.basis_xform(Vector2.UP)
	for k: float in [-1.0, 0.0, 1.0]:
		var d := up.rotated(k * 0.75)
		var tip := c + d * (5.0 if k == 0.0 else 4.0)
		ci.draw_line(c + d * 0.8, tip, C_CARVE, 1.8, true)
	ci.draw_line(c, c - up * 3.5, C_CARVE, 1.4, true)
	# El montículo de arena, adelante
	var mound := Decoration._ellipse(base + Vector2(0.0, 0.5), 15.0, 4.5, 20)
	ci.draw_colored_polygon(mound, C_MOUND)
	ci.draw_colored_polygon(Decoration._ellipse(base + Vector2(0.0, 2.0), 13.0, 2.5, 16), C_MOUND_DARK)
	ci.draw_colored_polygon(Decoration._ellipse(base + Vector2(-3.0, -1.0), 8.0, 2.0, 14), C_MOUND.lightened(0.15))
	# Las flores que le dejaron
	for x: float in on_top:
		var col := Decoration.FLOWER_COLORS[int(absf(x) * 977.0) % Decoration.FLOWER_COLORS.size()]
		var at := base + Vector2(x * 11.0, -0.5)
		ci.draw_line(at + Vector2(-2.5, 1.0), at, C_STEM, 1.2, true)
		for p in 5:
			ci.draw_circle(at + Vector2.from_angle(TAU * p / 5.0) * 1.7, 1.5, col, true, -1.0, true)
		ci.draw_circle(at, 1.0, Color(1.0, 0.85, 0.2), true, -1.0, true)

## v se fue para siempre (ver Villager._exit_tree): deja su tumba en base (su lugar en el piso,
## coords globales), o en la orilla más cerca si quedó fuera de la isla, con los que lo van a venir
## a llorar (ver Villager._mourn).
static func leave(v: Villager, base: Vector2) -> void:
	var parent := v.get_parent()
	if parent == null or v.island_poly.size() < 3:
		return
	var taken: Array[Vector2] = []
	for g: Grave in v.get_tree().get_nodes_in_group("grave"):
		taken.append(g.global_position + Vector2(0.0, LIFT))
	var g := Grave.new()
	g.dead_id = v.id_number
	g.full_name = v.full_name()
	g.mourners = v.mourners.duplicate()
	g.variant = randf()
	g.position = spot(v.island_poly, base, taken) - Vector2(0.0, LIFT)
	# Después: ahora el aldeano está saliendo del árbol y su padre está ocupado
	(func() -> void:
		if is_instance_valid(parent) and parent.is_inside_tree():
			parent.add_child(g)
		else:
			g.free()).call_deferred()

## Dónde va la tumba (la base, coords globales): en base si está en la isla y, si no, en el borde
## más cerca, un poco para adentro; y si hay otra tumba encima, corrida para un costado.
static func spot(poly: PackedVector2Array, base: Vector2, taken: Array[Vector2]) -> Vector2:
	var p := base
	if not Geometry2D.is_point_in_polygon(p, poly):
		p = _inside(poly, p)
	if _clear(p, taken):
		return p
	for i in 10:
		var shift := Vector2(GAP * (i / 2 + 1) * (1.0 if i % 2 == 0 else -1.0), 0.0)
		var q := p + shift
		if Geometry2D.is_point_in_polygon(q, poly) and _clear(q, taken):
			return q
	return p

## El punto del borde más cerca de p, INSET para adentro.
static func _inside(poly: PackedVector2Array, p: Vector2) -> Vector2:
	var best := poly[0]
	var best_d := INF
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		var d := q.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = q
	var center := Vector2.ZERO
	for q in poly:
		center += q
	center /= poly.size()
	return best + (center - best).normalized() * INSET

static func _clear(p: Vector2, taken: Array[Vector2]) -> bool:
	for q in taken:
		if q.distance_to(p) < GAP:
			return false
	return true

## Para guardarla con la partida (ver World.save_game).
func to_dict() -> Dictionary:
	return {"id": dead_id, "name": full_name, "pos": global_position, "mourners": mourners, "age": age,
			"flowers": flowers, "variant": variant}

## La que estaba guardada (ver World._load_game).
static func from_dict(d: Dictionary) -> Grave:
	var g := Grave.new()
	g.dead_id = d.get("id", 0)
	g.full_name = d.get("name", "")
	g.position = d.get("pos", Vector2.ZERO)
	g.mourners = d.get("mourners", {})
	g.age = d.get("age", 0.0)
	g.variant = d.get("variant", 0.5)
	for x in d.get("flowers", []):
		g.flowers.append(float(x))
	return g
