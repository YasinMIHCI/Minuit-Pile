class_name SfxSynth
## Des bruitages fabriqués par le calcul : le coup de feu, le tic-tac de la montre, le souffle du
## retour en arrière, les cris étouffés, le feu, l'eau, et ceux de l'interface (étape 8.7 bis).
## Les sons sont gardés en mémoire après le premier calcul.

const MIX_RATE: int = 22050

static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Un coup de feu : un claquement de bruit blanc et un coup sourd, avec un peu d'écho.
static func gunshot() -> AudioStreamWAV:
	return _cached("gunshot", func() -> PackedFloat32Array:
		var count := int(1.6 * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1937
		var smooth := 0.0
		for i: int in count:
			var t := float(i) / MIX_RATE
			var noise := rng.randf_range(-1.0, 1.0)
			smooth = lerpf(smooth, noise, 0.35)
			var crack := noise * exp(-t * 38.0)
			var body := smooth * exp(-t * 7.0) * 0.8
			var thump := sin(TAU * 62.0 * t) * exp(-t * 14.0) * 0.9
			var echo := 0.0
			if t > 0.18:
				echo = smooth * exp(-(t - 0.18) * 5.0) * 0.25
			samples[i] = crack + body + thump + echo
		return samples)


## Un tic de montre, très court.
static func tick() -> AudioStreamWAV:
	return _cached("tick", func() -> PackedFloat32Array:
		var count := int(0.05 * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		for i: int in count:
			var t := float(i) / MIX_RATE
			samples[i] = (sin(TAU * 3200.0 * t) * 0.6 + sin(TAU * 5100.0 * t) * 0.4) * exp(-t * 160.0)
		return samples)


## Le souffle du temps qui repart en arrière : un bruit qui monte puis s'éteint.
static func rewind_whoosh() -> AudioStreamWAV:
	return _cached("rewind", func() -> PackedFloat32Array:
		var duration := 2.4
		var count := int(duration * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 900
		var low := 0.0
		for i: int in count:
			var t := float(i) / MIX_RATE
			var envelope := sin(PI * t / duration)
			# Filtre de plus en plus fermé : le son « s'enfonce ».
			var cutoff := lerpf(0.5, 0.04, t / duration)
			low = lerpf(low, rng.randf_range(-1.0, 1.0), cutoff)
			var tone := sin(TAU * lerpf(660.0, 110.0, t / duration) * t) * 0.25
			samples[i] = (low * 1.4 + tone) * envelope
		return samples)


## Une foule qui crie, de loin (bruit filtré qui ondule).
static func crowd_scream() -> AudioStreamWAV:
	return _cached("crowd", func() -> PackedFloat32Array:
		var duration := 3.0
		var count := int(duration * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		var band := 0.0
		var previous := 0.0
		for i: int in count:
			var t := float(i) / MIX_RATE
			var noise := rng.randf_range(-1.0, 1.0)
			# Passe-bande grossier : on garde les voix (quelques centaines de Hz).
			band = lerpf(band, noise, 0.25)
			var voice := band - previous
			previous = lerpf(previous, band, 0.02)
			var wobble := 0.6 + 0.4 * sin(TAU * 5.5 * t) * sin(TAU * 1.3 * t)
			var envelope := minf(t / 0.15, 1.0) * exp(-t * 0.9)
			samples[i] = voice * wobble * envelope * 3.0
		return samples)


## Le moteur d'une voiture au ralenti (son en boucle).
static func engine_idle() -> AudioStreamWAV:
	if _cache.has("engine"):
		return _cache["engine"]
	var count := MIX_RATE  # une seconde, qui boucle
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	var low := 0.0
	for i: int in count:
		var t := float(i) / MIX_RATE
		# 30 explosions par seconde (un 4 cylindres au ralenti), un peu de bruit grave.
		var phase := fmod(t * 30.0, 1.0)
		var pulse := exp(-phase * 7.0) * 0.8
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.05)
		samples[i] = pulse * sin(TAU * 60.0 * t) + low * 0.5
	var stream := to_stream(samples)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	_cache["engine"] = stream
	return stream


## Survol d'un bouton : une touche de feutre, à peine un souffle.
static func ui_hover() -> AudioStreamWAV:
	return _cached("ui_hover", func() -> PackedFloat32Array:
		return _tone(0.05, [Vector2(620.0, 1.0), Vector2(1240.0, 0.25)], 95.0))


## Un bouton pressé : le déclic d'un interrupteur de laiton.
static func ui_click() -> AudioStreamWAV:
	return _cached("ui_click", func() -> PackedFloat32Array:
		var samples := _tone(0.12, [Vector2(330.0, 1.0), Vector2(660.0, 0.5), Vector2(2100.0, 0.35)], 48.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i: int in int(0.004 * MIX_RATE):
			samples[i] += rng.randf_range(-0.8, 0.8)
		return samples)


## Une plume qui gratte le papier (trois traits rapides) : on note quelque chose dans le carnet.
static func pen_scratch() -> AudioStreamWAV:
	return _cached("pen", func() -> PackedFloat32Array:
		var duration := 0.75
		var count := int(duration * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 44
		var low := 0.0
		for i: int in count:
			var t := float(i) / MIX_RATE
			var noise := rng.randf_range(-1.0, 1.0)
			low = lerpf(low, noise, 0.55)
			var strokes := pow(absf(sin(PI * t * 5.3)), 3.0) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
			samples[i] = (noise - low) * strokes * minf(t / 0.03, 1.0) * minf((duration - t) / 0.1, 1.0)
		return samples)


## Deux notes de célesta : un nouveau souvenir.
static func memory_chime() -> AudioStreamWAV:
	return _cached("memory", func() -> PackedFloat32Array:
		return _melody([Vector2(0.0, 659.3), Vector2(0.13, 987.8)], 1.3))


## Quatre notes qui montent : un mystère s'éclaircit.
static func solve_chime() -> AudioStreamWAV:
	return _cached("solve", func() -> PackedFloat32Array:
		return _melody([Vector2(0.0, 523.3), Vector2(0.12, 659.3), Vector2(0.24, 784.0), Vector2(0.4, 1046.5), Vector2(0.4, 1318.5)], 2.0))


## Un battement de cœur (deux coups sourds).
static func heartbeat() -> AudioStreamWAV:
	return _cached("heart", func() -> PackedFloat32Array:
		var count := int(0.6 * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		for i: int in count:
			var t := float(i) / MIX_RATE
			var value := sin(TAU * 52.0 * t) * exp(-t * 17.0)
			if t > 0.2:
				value += sin(TAU * 46.0 * (t - 0.2)) * exp(-(t - 0.2) * 19.0) * 0.7
			samples[i] = value * minf(t / 0.006, 1.0)
		return samples)


## Le feu dans l'âtre : un souffle grave et des craquements (son en boucle).
static func fire_crackle() -> AudioStreamWAV:
	return looped("fire", 4.0, func(rng: RandomNumberGenerator, samples: PackedFloat32Array) -> void:
		var low := 0.0
		var pop := 0.0
		for i: int in samples.size():
			var noise := rng.randf_range(-1.0, 1.0)
			low = lerpf(low, noise, 0.03)
			if rng.randf() < 0.0005:
				pop = rng.randf_range(0.35, 1.0)
			pop *= 0.985
			samples[i] = low * 0.9 + noise * pop * pop * 0.8)


## L'eau qui retombe dans le bassin : un filet doux et des gouttes (son en boucle).
static func water_fall() -> AudioStreamWAV:
	return looped("water", 6.0, func(rng: RandomNumberGenerator, samples: PackedFloat32Array) -> void:
		var low := 0.0
		var lower := 0.0
		var drop := 0.0
		var drop_pitch := 800.0
		for i: int in samples.size():
			var t := float(i) / MIX_RATE
			var noise := rng.randf_range(-1.0, 1.0)
			low = lerpf(low, noise, 0.25)
			lower = lerpf(lower, low, 0.06)
			# Des gouttes au hasard, pas un rythme : un souffle qui pulse s'entend comme un frottement.
			if rng.randf() < 0.004:
				drop = rng.randf_range(0.3, 1.0)
				drop_pitch = rng.randf_range(500.0, 1300.0)
			drop *= 0.994
			samples[i] = (low - lower) * 0.35 + sin(TAU * drop_pitch * t) * drop * 0.22)


## Un tiroir : le bois glisse un court instant, puis cogne doucement contre sa butée.
static func drawer(opening: bool) -> AudioStreamWAV:
	return _cached("drawer_%s" % opening, func() -> PackedFloat32Array:
		var slide := 0.26 if opening else 0.2
		var count := int((slide + 0.22) * MIX_RATE)
		var samples := PackedFloat32Array()
		samples.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 52 if opening else 53
		var low := 0.0
		var pitch := 150.0 if opening else 118.0
		for i: int in count:
			var t := float(i) / MIX_RATE
			low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.09)
			var value := low * sin(PI * minf(t / slide, 1.0)) * 0.5
			if t > slide:
				var after := t - slide
				value += (sin(TAU * pitch * after) * 0.5 + low * 1.4) * exp(-after * 42.0)
			samples[i] = value
		return samples)


## Calcule d'avance les sons qui serviront en pleine partie (pendant le chargement).
static func warm_up() -> void:
	for build: Callable in [tick, ui_hover, ui_click, pen_scratch, memory_chime, solve_chime, heartbeat, gunshot, crowd_scream, drawer.bind(true), drawer.bind(false)]:
		build.call()


## Une note brève : des harmoniques (fréquence, poids) qui s'éteignent.
static func _tone(duration: float, partials: Array[Vector2], decay: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t := float(i) / MIX_RATE
		var value := 0.0
		for partial: Vector2 in partials:
			value += sin(TAU * partial.x * t) * partial.y
		samples[i] = value * exp(-t * decay) * minf(t / 0.002, 1.0)
	return samples


## Un petit air de célesta : chaque note est (début en secondes, fréquence).
static func _melody(notes: Array[Vector2], duration: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for note: Vector2 in notes:
		var start := int(note.x * MIX_RATE)
		for i: int in range(start, count):
			var t := float(i - start) / MIX_RATE
			var ring := sin(TAU * note.y * t) * exp(-t * 4.2) + sin(TAU * note.y * 3.0 * t) * 0.18 * exp(-t * 9.0) + sin(TAU * note.y * 6.2 * t) * 0.08 * exp(-t * 22.0)
			samples[i] += ring * minf(t / 0.003, 1.0)
	return samples


## Un son qui tourne en boucle : la fin est fondue dans le début, on n'entend pas le raccord.
static func looped(key: String, duration: float, fill: Callable) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var count := int(duration * MIX_RATE)
	var overlap := int(0.25 * MIX_RATE)
	# Un tableau passé à une fonction est partagé : fill le remplit sur place.
	var raw := PackedFloat32Array()
	raw.resize(count + overlap)
	fill.call(rng, raw)
	for i: int in overlap:
		var part := float(i) / overlap
		raw[i] = raw[i] * sqrt(part) + raw[count + i] * sqrt(1.0 - part)
	raw.resize(count)
	var stream := to_stream(raw)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	_cache[key] = stream
	return stream


static func _cached(key: String, build: Callable) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var samples: PackedFloat32Array = build.call()
	var stream := to_stream(samples)
	_cache[key] = stream
	return stream


## Transforme des échantillons (de -1 à 1) en son 16 bits, normalisé.
static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for value: float in samples:
		peak = maxf(peak, absf(value))
	var gain := 0.9 / peak if peak > 0.0 else 0.0
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
