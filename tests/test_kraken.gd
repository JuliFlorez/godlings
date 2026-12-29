extends "res://tests/test_case.gd"
## El kraken (ver Kraken): la compra, lo que se guarda, a quién puede agarrar y cómo lo suelta.

func before_each() -> void:
	Game.reset()

func after_each() -> void:
	Game.reset()

func test_buy_and_save() -> void:
	check(not Game.buy_kraken(), "sin plata, no")
	Game.offerings = Kraken.PRICE
	Game.sacrifices = Kraken.SACRIFICES
	check(Game.buy_kraken() and Game.kraken_owned and Game.kraken_on, "comprado y suelto")
	check(not Game.buy_kraken(), "hay uno solo")
	Game.set_kraken_on(false)
	var saved := Game.save_state()
	Game.reset()
	check(not Game.kraken_owned, "una partida nueva no lo tiene")
	Game.load_state(saved)
	check(Game.kraken_owned and not Game.kraken_on, "vuelve como se guardó")
	saved.erase("kraken_owned")
	saved.erase("kraken_on")
	Game.load_state(saved)
	check(not Game.kraken_owned and not Game.kraken_on, "las partidas de antes no lo tienen")

func test_prey() -> void:
	var k := Kraken.new()
	var v := Villager.new()
	check(k._can_grab(v), "parado")
	v.dragging = true
	check(not k._can_grab(v), "el que tenés agarrado no")
	v.dragging = false
	v.inside = true
	check(not k._can_grab(v), "ni el que está en su choza")
	v.inside = false
	v.swept_away(k)
	check(not k._can_grab(v), "ni el que ya se llevan")
	k.prey = v
	k._let_go()
	check(v.falling and v.carrier == null and k.prey == null, "lo suelta y cae")
	check(not k.is_hit(k.spot, 50.0), "escondido no se lo puede lastimar")
	v.free()
	k.free()
