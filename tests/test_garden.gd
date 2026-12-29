extends "res://tests/test_case.gd"
## La huerta (ver Garden): cómo crece, qué hay que hacer, el canasto y el guardado.

const ISLAND: PackedVector2Array = [Vector2(-300, -300), Vector2(300, -300), Vector2(300, 300), Vector2(-300, 300)]
## Una isla que empieza justo en la huerta: atrás no hay lugar
const FRONT_ONLY: PackedVector2Array = [Vector2(-300, -8), Vector2(300, -8), Vector2(300, 300), Vector2(-300, 300)]

var _g: Garden
var _v: Villager

func before_each() -> void:
	Game.reset()
	_g = Garden.new()
	_g.add_to_group("garden")   # (Los tests corren antes de que el árbol ande: no hay _ready)
	_v = Villager.new()
	_v.island_poly = ISLAND

func after_each() -> void:
	Storm.clear()
	_g.free()
	_v.free()

func _sow_all() -> void:
	for i in _g.grow.size():
		_g.sow(i)

func test_footprint() -> void:
	var base := _g.global_position + Vector2(0, Decoration.LIFT)
	check_eq(_g.footprint_point(base + Vector2(20, -8)), base + Vector2(20, -8), "adentro del cantero, el mismo punto")
	check(_g.footprint_point(base + Vector2(500, 0)).x >= base.x + Garden.BASKET.x, "llega hasta el canasto")

func test_make() -> void:
	var d := Decoration.make("garden")
	check(d is Garden and d.kind == "garden", "make da una Garden")
	d.free()

func test_jobs() -> void:
	check_eq(_g.next_job(), Garden.Job.SOW, "vacía, hay que sembrarla")
	_sow_all()
	check_eq(_g.next_job(), Garden.Job.WATER, "sembrada y seca, regarla")
	_g.take_job(Garden.Job.WATER, _v)
	check_eq(_g.next_job(), Garden.Job.NONE, "ya la está regando uno")
	_g.leave_job(_v)
	_g.pour(1.0)
	check_eq(_g.next_job(), Garden.Job.NONE, "regada, a esperar")
	_g.grow[2] = 1.0
	check_eq(_g.next_job(), Garden.Job.HARVEST, "madura, cosecharla")

func test_growth() -> void:
	_sow_all()
	_g.advance(10.0)
	var dry := _g.grow[0]
	check(dry > 0.0, "seca crece, pero poco")
	_g.grow[0] = 0.0
	_g.pour(1.0)
	_g.advance(10.0)
	var wet := _g.grow[0]
	check(wet > dry * 3.0, "regada crece mucho más")
	_g.grow[0] = 0.0
	Storm.rain = 1.0
	_g.advance(10.0)
	check(_g.grow[0] > wet * 1.5, "con el diluvio, más todavía")
	check_eq(_g.water, 1.0, "y queda regada")

func test_harvest() -> void:
	_g.grow[0] = 0.5
	_g.harvest(0)
	check_eq(_g.stock, 0, "verde no se cosecha")
	_g.grow[0] = 1.0
	_g.harvest(0)
	check_eq(_g.stock, 1, "maduro va al canasto")
	check_eq(_g.grow[0], Garden.BARE, "y deja el lugar para sembrar")
	_g.stock = Garden.BASKET_MAX
	_g.grow[0] = 1.0
	check(_g.todo(Garden.Job.HARVEST).is_empty(), "con el canasto lleno no se cosecha más")

func test_basket() -> void:
	check(_g.pick_berry() == null, "vacío no hay nada")
	_g.stock = 1
	var c := _g.pick_berry()
	c.claim(_v)
	check(_g.pick_berry() == null, "el último ya es de otro")
	c.release_eater()
	check(_g.free_berry() >= 0 and _g.stock == 1, "si no viene, queda para otro")
	c = _g.pick_berry()
	c.claim(_v)
	_v.hunger = 80.0
	c.nibble(0.5)
	c.finish_eating(_v)
	check_eq(_g.stock, 0, "se lo comió")
	check_eq(_v.hunger, 80.0 - Garden.COB_FOOD, "y saca el hambre")

func test_work_spot() -> void:
	check(_g.work_spot(0, -1.0, _v).y < 0.0, "trabaja desde atrás")
	_v.island_poly = FRONT_ONLY
	check(_g.work_spot(0, -1.0, _v).y > 0.0, "si atrás no hay isla, desde adelante")
	_v.island_poly = PackedVector2Array([Vector2(900, 900), Vector2(950, 900), Vector2(950, 950)])
	check_eq(_g.work_spot(0, -1.0, _v), Vector2.INF, "y si no hay lugar, no va")

func test_save() -> void:
	_g.grow.assign([0.3, 1.0, -1.0, 0.0, 0.7])
	_g.water = 0.4
	_g.stock = 3
	var o := Garden.new()
	o.from_dict(_g.to_dict())
	check_eq(o.grow, _g.grow, "lo plantado")
	check_eq(o.water, 0.4, "el agua")
	check_eq(o.stock, 3, "el canasto")
	o.from_dict({})
	o.free()
