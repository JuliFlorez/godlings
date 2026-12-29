extends RefCounted
class_name VillagerSounds
## Los sonidos del aldeano que no están grabados (el "¡wow!" al agarrarlo sí, ver Villager.WOW):
## se sintetizan (ver Synth) la primera vez que hacen falta y quedan guardados.

static var _babbles: Array[AudioStreamWAV] = []
static var _sneeze: AudioStreamWAV
static var _groan: AudioStreamWAV
static var _bite: AudioStreamWAV
static var _cough: AudioStreamWAV
static var _burst: AudioStreamWAV
static var _punch: AudioStreamWAV
static var _claps: Array[AudioStreamWAV] = []
static var _knock: AudioStreamWAV
static var _splash: AudioStreamWAV

## Un bla-bla al azar de los que hay (son varios, así no suenan todos iguales).
static func babble() -> AudioStreamWAV:
	if _babbles.is_empty():
		for i in 6:
			_babbles.append(_make_babble())
	return _babbles.pick_random()

static func sneeze() -> AudioStreamWAV:
	if _sneeze == null:
		_sneeze = _make_sneeze()
	return _sneeze

static func groan() -> AudioStreamWAV:
	if _groan == null:
		_groan = _make_groan()
	return _groan

static func bite() -> AudioStreamWAV:
	if _bite == null:
		_bite = _make_bite()
	return _bite

static func cough() -> AudioStreamWAV:
	if _cough == null:
		_cough = _make_cough()
	return _cough

static func burst() -> AudioStreamWAV:
	if _burst == null:
		_burst = _make_burst()
	return _burst

static func punch() -> AudioStreamWAV:
	if _punch == null:
		_punch = _make_punch()
	return _punch

## Una palmada (de las que hay, al azar: así no suenan todas iguales).
static func clap() -> AudioStreamWAV:
	if _claps.is_empty():
		for i in 3:
			_claps.append(_make_clap())
	return _claps.pick_random()

## Un martillazo en la madera (ver VillagerBuild).
static func knock() -> AudioStreamWAV:
	if _knock == null:
		_knock = _make_knock()
	return _knock

## La lanza que entra al agua.
static func splash() -> AudioStreamWAV:
	if _splash == null:
		_splash = _make_splash()
	return _splash

# ---- Cómo suenan ----
## Madera contra madera: dos tonos huecos que se apagan enseguida, con un chasquido al principio.
static func _make_knock() -> AudioStreamWAV:
	var rate := 22050
	var buf := PackedFloat32Array()
	buf.resize(int(rate * 0.12))
	for i in buf.size():
		var t := float(i) / rate
		buf[i] = (sin(TAU * 420.0 * t) + 0.5 * sin(TAU * 1130.0 * t)) * exp(-t * 55.0) \
				+ randf_range(-0.6, 0.6) * exp(-t * 400.0)
	return Synth.wav(buf, rate, 0.8)

## Una piña: un golpe seco y grave, con un chasquido al principio.
static func _make_punch() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.13)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(210.0, 65.0, sqrt(k)) / rate
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.5)
		var env := minf(1.0, k * 90.0)
		buf[i] = (sin(ph) * pow(1.0 - k, 2.5) + lp * 0.8 * pow(1.0 - k, 9.0)) * env
	return Synth.wav(buf, rate, 0.9)

## "Bla-bla-bla": unas sílabas cortitas con la vocal que sube y baja de tono.
static func _make_babble() -> AudioStreamWAV:
	var rate := 22050
	var buf := PackedFloat32Array()
	var ph := 0.0
	for s in randi_range(4, 7):
		var n := int(rate * randf_range(0.05, 0.085))
		var f0 := randf_range(200.0, 300.0)
		var f1 := f0 * randf_range(0.8, 1.25)
		var bright := randf_range(0.2, 0.6)
		for i in n:
			var k := float(i) / n
			ph += TAU * lerpf(f0, f1, k) / rate
			var env := minf(1.0, k * 10.0) * minf(1.0, (1.0 - k) * 6.0)
			buf.append((sin(ph) + bright * sin(ph * 2.0) + 0.25 * sin(ph * 3.0)) * env * 0.3)
		for i in int(rate * randf_range(0.02, 0.045)):   # Pausita entre sílabas
			buf.append(0.0)
	return Synth.wav(buf, rate, 0.9)

## "Aaa... ¡chís!": una vocal que sube y un soplido de ruido.
static func _make_sneeze() -> AudioStreamWAV:
	var rate := 22050
	var vowel := int(rate * 0.24)
	var burst := int(rate * 0.2)
	var buf := PackedFloat32Array()
	buf.resize(vowel + burst)
	var ph := 0.0
	for i in vowel:
		var k := float(i) / vowel
		ph += TAU * lerpf(230.0, 360.0, k * k) / rate
		var env := minf(1.0, k * 12.0) * (0.55 + 0.45 * k)
		buf[i] = (sin(ph) + 0.5 * sin(ph * 2.0) + 0.3 * sin(ph * 3.0)) * env * 0.35
	var prev := 0.0
	var hp := 0.0
	for i in burst:
		var k := float(i) / burst
		var noise := randf_range(-1.0, 1.0)
		hp = 0.85 * (hp + noise - prev)   # Pasa-altos: la "ch" y la "s"
		prev = noise
		var env := minf(1.0, k * 40.0) * pow(1.0 - k, 2.0)
		buf[vowel + i] = (hp * 0.8 + sin(ph + TAU * 420.0 * i / rate) * 0.25 * (1.0 - k)) * env
	return Synth.wav(buf, rate, 0.9)

## "Uuurgh": una vocal grave y ronca que baja.
static func _make_groan() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * VillagerSpore.GROAN_TIME)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(125.0, 80.0, k) * (1.0 + 0.03 * sin(k * 40.0)) / rate
		var saw := 0.0
		for h in range(1, 7):
			saw += sin(ph * h) / h
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.15)   # Aire
		var growl := 0.6 + 0.4 * sin(TAU * 28.0 * i / rate)   # Ronco
		var env := minf(1.0, k * 6.0) * pow(1.0 - k, 0.8)
		buf[i] = (saw * 0.4 * growl + lp * 0.5) * env
	return Synth.wav(buf, rate, 0.8)

## Mordida: un golpe sordo y un crujido.
static func _make_bite() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var prev := 0.0
	var hp := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(160.0, 60.0, k) / rate
		var noise := randf_range(-1.0, 1.0)
		hp = 0.7 * (hp + noise - prev)   # Pasa-altos: el crujido
		prev = noise
		var crunch := hp * (0.5 + 0.5 * signf(sin(k * 90.0)))   # A golpecitos
		buf[i] = (sin(ph) * 0.9 * pow(1.0 - k, 3.0) + crunch * 0.6 * pow(1.0 - k, 1.5)) * minf(1.0, k * 60.0)
	return Synth.wav(buf, rate, 0.9)

## "¡Cof, cof!": dos soplidos roncos.
static func _make_cough() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.42)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var k := fmod(t, 0.2) / 0.2   # Cada "cof" dura 0.2 s
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.35)
		ph += TAU * 170.0 / rate
		var loud := 1.0 if t < 0.2 else (0.7 if t < 0.4 else 0.0)
		var env := minf(1.0, k * 30.0) * pow(1.0 - k, 2.5) * loud
		buf[i] = (lp * 0.9 + sin(ph) * 0.3) * env
	return Synth.wav(buf, rate, 0.9)

## El tallo que revienta: un "¡pfuum!" sordo que se va apagando.
static func _make_burst() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.9)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		lp = lerpf(lp, randf_range(-1.0, 1.0), lerpf(0.4, 0.05, k))   # Lo agudo se apaga primero
		ph += TAU * lerpf(140.0, 45.0, sqrt(k)) / rate
		var env := minf(1.0, k * 80.0) * pow(1.0 - k, 2.0)
		buf[i] = (lp * 1.6 + sin(ph) * 0.8 * pow(1.0 - k, 4.0)) * env
	return Synth.wav(buf, rate, 0.9)

## Una palmada: un chasquido de ruido, sin lo muy grave ni lo muy agudo, con un par de rebotes
## cortitos al principio (las manos no chocan de una sola vez).
static func _make_clap() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.09)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lo := 0.0
	var hi := 0.0
	var hits := [0.0, randf_range(0.006, 0.009), randf_range(0.013, 0.018)]
	for i in n:
		var s := float(i) / rate
		var noise := randf_range(-1.0, 1.0)
		hi = lerpf(hi, noise, 0.55)
		lo = lerpf(lo, hi, 0.12)
		var env := 0.0
		for h: float in hits:
			if s >= h:
				env = maxf(env, exp(-(s - h) * (90.0 if h > 0.0 else 45.0)) * (1.0 if h == 0.0 else 0.7))
		buf[i] = (hi - lo) * env * minf(1.0, s * rate / 12.0)
	return Synth.wav(buf, rate, 1.4)

## La lanza que entra al agua: un "¡chuf!" de ruido que se va apagando, con un "plop" grave que
## baja de tono.
static func _make_splash() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.35)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		lp = lerpf(lp, randf_range(-1.0, 1.0), lerpf(0.6, 0.12, k))
		ph += TAU * lerpf(420.0, 150.0, sqrt(k)) / rate
		var env := minf(1.0, k * 120.0) * pow(1.0 - k, 3.0)
		var plop := sin(ph) * 0.6 * exp(-k * 14.0)
		buf[i] = (lp * 1.2 + plop) * env
	return Synth.wav(buf, rate, 0.9)
