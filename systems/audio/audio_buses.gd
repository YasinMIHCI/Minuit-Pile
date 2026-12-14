class_name AudioBuses
## Les canaux de son du jeu, créés au besoin, et leurs volumes (réglés dans les options) :
## Master (tout), Music (l'orchestre), Effects (bruitages), Ambience (vent, oiseaux, foule),
## Voices (les voix des personnages).

const MUSIC: StringName = &"Music"
const EFFECTS: StringName = &"Effects"
const AMBIENCE: StringName = &"Ambience"
const VOICES: StringName = &"Voices"
const ALL: Array[StringName] = [&"Master", MUSIC, EFFECTS, AMBIENCE, VOICES]


## Crée les canaux qui manquent (reliés au canal Master).
static func ensure() -> void:
	for bus_name: StringName in ALL:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")


## Règle le volume d'un canal, de 0 (muet) à 1 (plein).
static func set_volume(bus_name: StringName, linear: float) -> void:
	ensure()
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)))
