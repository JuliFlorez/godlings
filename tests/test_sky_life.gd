extends "res://tests/test_case.gd"
## Las luciérnagas (ver Fireflies) y la niebla del amanecer (ver Mist).

func test_fireflies_only_at_night() -> void:
	check_eq(Fireflies.glow(0.0, 0.0), 0.0, "de día no")
	check_eq(Fireflies.glow(1.0, 0.0), 1.0, "de noche sí")
	check_eq(Fireflies.glow(1.0, 1.0), 0.0, "con el diluvio no salen")

func test_mist_at_dawn() -> void:
	check_eq(Mist.amount(true, 10.0, 120.0), 0.0, "en plena noche no")
	check_eq(Mist.amount(true, 120.0, 120.0), 1.0, "al amanecer sí")
	check_eq(Mist.amount(false, 0.0, 120.0), 1.0, "recién salido el sol, sigue")
	check_eq(Mist.amount(false, 100.0, 120.0), 0.0, "de mañana ya se levantó")
