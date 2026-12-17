#!/bin/sh
# Fabrique les captures d'écran de la page Steam (1920 x 1080, sans interface), en jouant des
# parties scriptées dans une fenêtre sans bord de 1920 x 1080. Les images vont dans docs/steam/images/captures/.
# Lancer depuis le dossier du projet : sh tools/steam/make_screenshots.sh
# (Godot n'est pas dans le PATH : on donne son chemin ; à changer sur un autre PC.)
GD="${GODOT:-/c/Users/yasmi/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
# Godot veut un chemin Windows (C:/...) : pwd -W sous Git Bash.
OUT="$(pwd -W 2>/dev/null || pwd)/docs/steam/images/captures"
mkdir -p "$OUT"

shot() {
	# $1 : nom du fichier ; $2 : commandes de la console avant la capture.
	"$GD" --path . -- --debug-run="window 1920 1080; quality 2; $2; hud off; sleep 1.5; capture $OUT/$1.png; quit" > /dev/null 2>&1
	echo "capture : $1"
}

shot 01_allee "time 18:20; sleep 4; tp cour.allee; look 180 4; sleep 3"
shot 02_hall "time 20:30; sleep 4; tp hall.entree; look 0 2; sleep 3"
shot 03_salon "time 21:00; sleep 4; tp salon.piano; look 200 -10; sleep 3"
shot 04_bal "time 23:10; sleep 4; tp salle_de_bal.estrade; look 90 -5; sleep 3"
shot 05_salle_a_manger "time 20:30; sleep 4; tp salle_a_manger.desserte; look 90 -5; sleep 3"
shot 06_bibliotheque "time 22:00; sleep 4; tp bibliotheque.table; look 0 -5; sleep 3"
shot 07_fumoir "time 22:30; sleep 4; tp fumoir.billard; look 0 -5; sleep 3"
shot 08_jardin "time 18:45; sleep 4; tp jardin.kiosque; look 180 4; sleep 3"
