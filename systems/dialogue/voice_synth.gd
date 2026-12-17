class_name VoiceSynth
## Fabrique par le calcul un « murmure » de voix (pas de voix enregistrées pour l'instant) :
## une suite de syllabes courtes, chacune faite de quelques harmoniques avec une enveloppe
## douce. La hauteur dépend du personnage. Le son boucle tant que la réplique dure.
## Les sons sont gardés en mémoire après le premier calcul. Le calcul prend une dizaine de
## millisecondes : chaque personnage prépare le sien en arrivant dans le manoir (pendant l'écran
## de chargement), sinon le jeu marquerait un petit arrêt quand il prend la parole.

## 11025 Hz suffit : la voix ne monte pas au-dessus de 1 500 Hz (et le calcul va deux fois plus vite).
const MIX_RATE: int = 11025
## Durée de la boucle, en secondes.
const LOOP_SECONDS: float = 3.2
## Hauteur de base d'une voix moyenne, en Hz.
const BASE_FREQUENCY: float = 150.0
## Poids des harmoniques : une voix grave et feutrée, comme à travers une pièce.
const HARMONICS: Array[float] = [1.0, 0.55, 0.32, 0.18, 0.1]

static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Le murmure d'une voix de hauteur pitch (1 = moyenne). Toujours le même pour une même hauteur.
static func create_babble(pitch: float = 1.0) -> AudioStreamWAV:
	var cache_key := "%.2f" % pitch
	if _cache.has(cache_key):
		return _cache[cache_key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cache_key)
	var count := int(LOOP_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var index := 0
	while index < count:
		# Une syllabe, puis un petit silence.
		var syllable := rng.randf_range(0.08, 0.17)
		var silence := rng.randf_range(0.02, 0.09)
		if rng.randf() < 0.15:
			silence += rng.randf_range(0.12, 0.25)  # une pause entre deux mots
		var start_frequency := BASE_FREQUENCY * pitch * rng.randf_range(0.85, 1.2)
		var end_frequency := start_frequency * rng.randf_range(0.9, 1.08)
		var syllable_samples := int(syllable * MIX_RATE)
		for i: int in syllable_samples:
			if index >= count:
				break
			var progress := float(i) / syllable_samples
			var frequency := lerpf(start_frequency, end_frequency, progress)
			phase += TAU * frequency / MIX_RATE
			# Les harmoniques sin(k × phase) par récurrence (sin((k+1)x) = 2cos(x)sin(kx) - sin((k-1)x)) :
			# deux appels à sin/cos au lieu de cinq, le calcul de toutes les voix va deux fois plus vite.
			var two_cos := 2.0 * cos(phase)
			var previous := 0.0
			var current := sin(phase)
			var value := 0.0
			for weight: float in HARMONICS:
				value += weight * current
				var next := two_cos * current - previous
				previous = current
				current = next
			# Enveloppe en cloche : pas de « clic » au début ni à la fin.
			samples[index] = value * sin(PI * progress)
			index += 1
		index += int(silence * MIX_RATE)
	var peak := 0.0
	for value: float in samples:
		peak = maxf(peak, absf(value))
	var gain := 0.5 / peak if peak > 0.0 else 0.0
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	_cache[cache_key] = stream
	return stream
