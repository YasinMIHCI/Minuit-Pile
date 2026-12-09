class_name BellSynth
## Fabrique par le calcul le son d'un coup de cloche (pas besoin de fichier audio).
## Un son de cloche est une somme de sinusoïdes (les « partiels ») qui s'éteignent
## chacune à sa vitesse. Les sons sont gardés en mémoire après le premier calcul.

const MIX_RATE: int = 22050
const ATTACK_TIME: float = 0.004

## Partiels d'une cloche : x = rapport de fréquence, y = volume, z = amortissement par seconde.
const PARTIALS: Array[Vector3] = [
	Vector3(0.5, 0.55, 0.9),  # bourdon
	Vector3(1.0, 1.0, 1.4),  # fondamentale
	Vector3(1.19, 0.6, 1.9),  # tierce mineure
	Vector3(1.5, 0.35, 2.3),  # quinte
	Vector3(2.0, 0.5, 2.6),  # nominale
	Vector3(2.51, 0.25, 3.4),
	Vector3(3.01, 0.15, 4.2),
]

static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Un coup de cloche de fréquence frequency (en Hz) qui dure duration secondes.
static func create_strike(frequency: float = 220.0, duration: float = 3.0) -> AudioStreamWAV:
	var cache_key := "%s_%s" % [frequency, duration]
	if _cache.has(cache_key):
		return _cache[cache_key]

	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var peak := 0.0
	for i: int in count:
		var t := float(i) / MIX_RATE
		var value := 0.0
		for partial: Vector3 in PARTIALS:
			value += partial.y * exp(-partial.z * t) * sin(TAU * frequency * partial.x * t)
		# Attaque très courte pour éviter un « clic » au début du son.
		value *= minf(t / ATTACK_TIME, 1.0)
		samples[i] = value
		peak = maxf(peak, absf(value))

	var gain := 0.8 / peak if peak > 0.0 else 0.0
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	_cache[cache_key] = stream
	return stream
