# Les succès Steam de Minuit Pile

À saisir dans Steamworks : **Modifier la page Steamworks → Statistiques et succès → Succès**.
Pour chaque ligne : le **nom d'API** (exactement comme écrit, c'est lui que le jeu envoie), le nom
et la description affichés (français et anglais), et la case « Caché » quand c'est marqué oui
(le joueur ne voit le succès qu'une fois débloqué : les fins ne se divulgâchent pas).

Les icônes (64 × 64, JPG ou PNG) : une version couleur (débloqué) et une version grise (verrouillé)
par succès. Proposition : une montre à gousset dont le cadran change selon le succès ; à faire
dessiner (voir `images.md`).

Le jeu débloque ces succès tout seul (`autoload/achievements.gd`) et les garde aussi dans sa
sauvegarde : un succès gagné en jouant hors de Steam est envoyé à Steam au lancement suivant.

| Nom d'API | Caché | Nom (FR) | Description (FR) | Nom (EN) | Description (EN) |
|---|---|---|---|---|---|
| `ENDING_TAXI` | oui | Le Taxi | Rebrousser chemin avant d'arriver aux Aubiers. | The Taxi | Turn back before reaching the Aubiers. |
| `ENDING_MASSACRE` | oui | Le Massacre | Voir la fin « Le Massacre ». | The Massacre | See the ending “The Massacre”. |
| `ENDING_PACTE` | oui | Le Pacte | Voir la fin « Le Pacte ». | The Pact | See the ending “The Pact”. |
| `ENDING_FUITE` | oui | La Fuite | Voir la fin « La Fuite ». | The Escape | See the ending “The Escape”. |
| `ENDING_MINUIT_PILE` | oui | Minuit pile | Voir la fin « Minuit pile ». | Midnight Sharp | See the ending “Midnight Sharp”. |
| `ENDING_SACRIFICE` | oui | Le Sacrifice | Voir la fin « Le Sacrifice ». | The Sacrifice | See the ending “The Sacrifice”. |
| `ENDING_OEIL_POUR_OEIL` | oui | Œil pour œil | Voir la fin « Œil pour œil ». | An Eye for an Eye | See the ending “An Eye for an Eye”. |
| `ENDING_COUPABLE` | oui | Le Coupable | Voir la fin « Le Coupable ». | The Culprit | See the ending “The Culprit”. |
| `ENDING_VOIX_DE_LA_FRANCE` | oui | La Voix de la France | Voir la fin « La Voix de la France ». | The Voice of France | See the ending “The Voice of France”. |
| `FIRST_REWIND` | non | Encore une fois | Revivre la journée pour la première fois. | Once More | Relive the day for the first time. |
| `LOOP_20` | non | Habitué des Aubiers | Commencer la vingtième journée. | Regular at the Aubiers | Start the twentieth day. |
| `SECRET_PASSAGES` | non | Les murs ont des portes | Découvrir les deux passages secrets du manoir. | The Walls Have Doors | Discover both secret passages of the manor. |
| `VICTOR_REMEMBERS` | oui | Il se souvient | Comprendre que Victor, lui aussi, revit la journée. | He Remembers | Realise that Victor relives the day too. |
| `HALF_MEMORIES` | non | Carnet bien rempli | Noter la moitié de ce qu'il y a à savoir aux Aubiers. | A Well-Filled Notebook | Write down half of what there is to know at the Aubiers. |
| `ALL_ENDINGS` | non | Toutes les nuits | Voir les huit fins (sans compter le taxi). | Every Night | See all eight endings (the taxi does not count). |

Pour vérifier dans le jeu (console de debug, touche ²) : `endings` montre les fins vues ; les
succès débloqués sont dans `%APPDATA%\MinuitPile\save.json`, ligne `"achievements"`.
