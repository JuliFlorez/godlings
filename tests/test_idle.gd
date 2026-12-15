extends "res://tests/test_case.gd"
## Los ratos libres (ver VillagerIdle): qué le dan ganas de hacer según cómo anda, y las pistas de
## claves con que RigIdle arma cada pose.

var _v: Villager

func before_each() -> void:
	_v = Villager.new()

func after_each() -> void:
	_v.free()

func test_track() -> void:
	var keys := [Vector2(1.0, 10.0), Vector2(2.0, 20.0), Vector2(3.0, 0.0)]
	check_eq(RigIdle._k(0.0, keys), 10.0, "antes de la primera clave, lo de la primera")
	check_eq(RigIdle._k(1.5, keys), 15.0, "a mitad de camino, la mitad")
	check_eq(RigIdle._k(2.0, keys), 20.0, "justo en una clave, lo de la clave")
	check(RigIdle._k(1.1, keys) < 11.0, "arranca despacio")
	check_eq(RigIdle._k(9.0, keys), 0.0, "después de la última, lo de la última")

func test_sad_sulks() -> void:
	_v._mood.mood = 10.0
	var w := _v.activity._weights()
	check(w.get(VillagerIdle.Act.SULK, 0.0) > 0.0, "deprimido se sienta bajoneado")
	check(not w.has(VillagerIdle.Act.DANCE), "y no baila")
	check(not w.has(VillagerIdle.Act.SIT), "ni se sienta tranquilo")

func test_happy_dances() -> void:
	_v._mood.mood = 90.0
	check(_v.activity._weights()[VillagerIdle.Act.DANCE] > 0.0, "feliz baila")
	_v._mood.mood = 50.0
	check_eq(_v.activity._weights()[VillagerIdle.Act.DANCE], 0.0, "tranquilo, no")

func test_tired_yawns() -> void:
	check(not _v.activity._weights().has(VillagerIdle.Act.YAWN), "descansado no bosteza")
	_v.tiredness = 80.0
	check(_v.activity._weights().get(VillagerIdle.Act.YAWN, 0.0) > 0.0, "con sueño, bosteza")
	_v._age.age = 0.0
	check(not _v.activity._weights().has(VillagerIdle.Act.YAWN), "los chicos no")

func test_starving_only_sulks() -> void:
	_v._mood.mood = 90.0
	_v._hunger.hunger = 100.0
	check_eq(_v.activity._weights().keys(), [VillagerIdle.Act.SULK], "muerto de hambre, sentado sin ganas")

func test_needs_a_body() -> void:
	_v.activity.start()   # (Sin esqueleto: un aldeano suelto, fuera del juego)
	check(not _v.activity.busy(), "sin esqueleto no hace nada")
	check(not _v.activity.yawn(), "ni bosteza")
