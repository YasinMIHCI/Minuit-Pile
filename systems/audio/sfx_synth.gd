class_name SfxSynth
## Des bruitages fabriqués par le calcul, en attendant les vrais sons (phase 7) :
## le coup de feu, le tic-tac de la montre, le souffle du retour en arrière, les cris étouffés.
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
