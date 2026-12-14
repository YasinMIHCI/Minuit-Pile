class_name AmbienceSynth
## Les sons d'ambiance et la musique de remplacement, fabriqués par le calcul (étapes 7.14, 7.15) :
## le vent, les oiseaux du jour, les grillons de la nuit, le murmure des invités, et une boucle
## de swing pour l'orchestre. Ce sont des boucles. Les vrais enregistrements les remplaceront :
## voir Ambience.load_or_synth (un fichier du même nom dans assets/audio/ passe avant).

const MIX_RATE: int = 22050


## Le vent : un bruit très filtré, qui monte et descend lentement.
static func wind() -> AudioStreamWAV:
	return _loop("wind", 8.0, func(t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var smooth: float = state.get("s", 0.0)
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.02)
		state["s"] = smooth
		return smooth * (0.6 + 0.4 * sin(TAU * t / 8.0)))


## Des oiseaux : de petits sifflements qui glissent, de temps en temps.
static func birds() -> AudioStreamWAV:
	return _loop("birds", 6.0, func(t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var value := 0.0
		for chirp: Array in [[0.4, 2400.0, 0.12], [0.62, 2900.0, 0.08], [1.9, 3300.0, 0.1], [2.05, 3100.0, 0.1], [3.7, 2200.0, 0.18], [4.9, 3600.0, 0.06], [5.05, 3500.0, 0.06]]:
			var start := float(chirp[0])
			var length := float(chirp[2])
			if t >= start and t < start + length:
				var local := (t - start) / length
				var frequency := float(chirp[1]) * (1.0 + 0.25 * local)
				value += sin(TAU * frequency * (t - start)) * sin(PI * local) * 0.5
		return value)


## Les grillons : un trille aigu, par bouffées.
static func crickets() -> AudioStreamWAV:
	return _loop("crickets", 4.0, func(t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var pulse := 1.0 if fmod(t * 18.0, 1.0) < 0.45 else 0.0
		var burst := 1.0 if fmod(t, 1.0) < 0.55 else 0.0
		return sin(TAU * 4300.0 * t) * pulse * burst * 0.35)


## Le murmure d'une foule : du bruit filtré dans les fréquences de la voix, qui ondule.
static func murmur() -> AudioStreamWAV:
	return _loop("murmur", 6.0, func(t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var low: float = state.get("l", 0.0)
		var band: float = state.get("b", 0.0)
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.18)
		band = lerpf(band, low, 0.4)
		state["l"] = low
		state["b"] = band
		var syllables := 0.55 + 0.45 * sin(TAU * 3.1 * t) * sin(TAU * 0.7 * t + 1.0)
		return (low - band) * syllables * 2.0)


## Une boucle de swing (4 mesures à 132 à la noire) : contrebasse qui marche, accords de piano
## sur les temps faibles, charleston. Remplace l'orchestre en attendant de vrais enregistrements.
static func swing() -> AudioStreamWAV:
	const BPM: float = 132.0
	var beat := 60.0 / BPM
	var bass_notes: Array[float] = [98.0, 123.5, 146.8, 164.8, 130.8, 164.8, 196.0, 220.0, 110.0, 138.6, 164.8, 185.0, 146.8, 130.8, 123.5, 110.0]
	var chords: Array = [[196.0, 246.9, 293.7], [261.6, 329.6, 392.0], [220.0, 277.2, 329.6], [293.7, 370.0, 440.0]]
	return _loop("swing", beat * 16.0, func(t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var beat_index := int(t / beat)
		var in_beat := fmod(t, beat) / beat
		var bass_frequency: float = bass_notes[beat_index % bass_notes.size()]
		var bass := (sin(TAU * bass_frequency * t) + 0.3 * sin(TAU * bass_frequency * 2.0 * t)) * exp(-in_beat * 3.0) * 0.5
		var chord: Array = chords[(beat_index / 4) % chords.size()]
		var piano := 0.0
		if beat_index % 2 == 1:
			for frequency: float in chord:
				piano += sin(TAU * frequency * t) * exp(-in_beat * 5.0) * 0.18
		var swing_eighth := fmod(t, beat) > beat * 0.66
		var hat := rng.randf_range(-1.0, 1.0) * exp(-fmod(t, beat * (0.34 if swing_eighth else 0.66)) * 60.0) * 0.12
		return bass + piano + hat)


static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Une boucle calculée échantillon par échantillon. generator(t, rng, état) -> valeur.
static func _loop(key: String, seconds: float, generator: Callable) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var count := int(seconds * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var state := {}
	for i: int in count:
		samples[i] = float(generator.call(float(i) / MIX_RATE, rng, state))
	# Fondu aux deux bouts pour que la boucle ne claque pas.
	var fade := mini(int(0.05 * MIX_RATE), count / 4)
	for i: int in fade:
		var gain := float(i) / fade
		samples[i] *= gain
		samples[count - 1 - i] *= gain
	var stream := SfxSynth.to_stream(samples)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	_cache[key] = stream
	return stream
