class_name AmbienceSynth
## Les sons d'ambiance et la musique de remplacement, fabriqués par le calcul (étapes 7.14, 7.15) :
## le vent, les oiseaux du jour, les grillons de la nuit, et une boucle de swing pour l'orchestre.
## Ce sont des boucles, longues et sans rythme régulier : un bruit filtré qui pulse (l'ancien
## « murmure des invités ») s'entendait comme un frottement répété, insupportable. Les vrais enregistrements les remplaceront :
## voir Ambience.load_or_synth (un fichier du même nom dans assets/audio/ passe avant).

const MIX_RATE: int = 22050


## Le vent dans les arbres : un souffle grave et doux, avec deux ou trois lentes rafales. La fin est
## fondue dans le début (SfxSynth.looped) : on n'entend ni raccord ni respiration régulière.
static func wind() -> AudioStreamWAV:
	return SfxSynth.looped("wind", 20.0, func(rng: RandomNumberGenerator, samples: PackedFloat32Array) -> void:
		var low := 0.0
		var lower := 0.0
		for i: int in samples.size():
			var t := float(i) / MIX_RATE
			low += (rng.randf_range(-1.0, 1.0) - low) * 0.035
			lower += (low - lower) * 0.05
			samples[i] = lower * (0.7 + 0.18 * sin(TAU * t / 20.0) + 0.12 * sin(TAU * t / 6.67 + 1.3)))


## Des oiseaux : quelques appels espacés, jamais au même rythme, sur 24 secondes.
static func birds() -> AudioStreamWAV:
	return SfxSynth.looped("birds", 24.0, func(rng: RandomNumberGenerator, samples: PackedFloat32Array) -> void:
		var start := 0.6
		while start < 23.0:
			var base := rng.randf_range(2100.0, 3400.0)
			var loudness := rng.randf_range(0.25, 0.8)
			for note: int in rng.randi_range(1, 4):
				var length := rng.randf_range(0.06, 0.16)
				var slide := rng.randf_range(-0.2, 0.3)
				_whistle(samples, start, length, base * rng.randf_range(0.92, 1.1), slide, loudness)
				start += length + rng.randf_range(0.04, 0.12)
			start += rng.randf_range(1.4, 4.2))


## Les grillons : des trilles légers, chacun à sa hauteur, séparés par des silences irréguliers.
static func crickets() -> AudioStreamWAV:
	return SfxSynth.looped("crickets", 16.0, func(rng: RandomNumberGenerator, samples: PackedFloat32Array) -> void:
		var start := 0.2
		while start < 15.0:
			var pitch := rng.randf_range(3700.0, 4300.0)
			var loudness := rng.randf_range(0.15, 0.6)
			for pulse: int in rng.randi_range(5, 14):
				_whistle(samples, start, 0.028, pitch, 0.0, loudness)
				start += 0.055
			start += rng.randf_range(0.5, 1.8))


## Ajoute un petit sifflement (début et durée en secondes, glissement en proportion de la hauteur).
static func _whistle(samples: PackedFloat32Array, start: float, length: float, frequency: float, slide: float, loudness: float) -> void:
	var first := int(start * MIX_RATE)
	var count := int(length * MIX_RATE)
	for i: int in mini(count, samples.size() - first):
		var part := float(i) / count
		var phase := TAU * frequency * (float(i) / MIX_RATE) * (1.0 + 0.5 * slide * part)
		samples[first + i] += sin(phase) * sin(PI * part) * loudness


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
