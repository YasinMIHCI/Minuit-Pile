#!/bin/sh
# L'image de la fiche « Ma mission » du carnet : la façade à la tombée de la nuit, prise dans le jeu.
# Usage (à la racine du projet) : GODOT=<Godot_..._console.exe> sh tools/ui/mission_picture.sh
# Il faut ffmpeg.
set -e
TMP="${TMPDIR:-/tmp}/minuit_mission.png"
"$GODOT" --path . -- --debug-run="hud off; quality 3; time 19:30; sleep 1; tp 0 -0.6 30; look 0 8; sleep 1; capture $TMP; quit"
ffmpeg -loglevel error -y -i "$TMP" -vf "crop=ih*1.555:ih,crop=iw*0.8:ih*0.8:iw*0.1:ih*0.12,scale=448:288:flags=lanczos,eq=brightness=0.05:contrast=1.1" -frames:v 1 assets/ui/notebook/mission.png
rm -f "$TMP"
