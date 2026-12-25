class_name DecoStyle
## Le style « années 30 » de l'interface : couleurs, polices et habillages partagés
## par la bulle de dialogue, les sous-titres, le carnet et les notes.
## Les polices viennent de assets/fonts/ (étape 4.3).

# --- Couleurs ------------------------------------------------------------------

## Encre presque noire.
const INK: Color = Color(0.09, 0.075, 0.06)
## Fond des panneaux : brun nuit, un peu transparent.
const NIGHT: Color = Color(0.075, 0.065, 0.055, 0.95)
const GOLD: Color = Color(0.85, 0.67, 0.32)
const GOLD_DARK: Color = Color(0.52, 0.39, 0.17)
## Texte clair sur fond sombre.
const CREAM: Color = Color(0.96, 0.92, 0.82)
## Papier du carnet et des notes.
const PAPER: Color = Color(0.93, 0.88, 0.75)
const PAPER_DARK: Color = Color(0.8, 0.73, 0.58)
const BURGUNDY: Color = Color(0.5, 0.12, 0.14)
## Texte secondaire (déjà choisi, indications).
const MUTED: Color = Color(0.66, 0.62, 0.54)

# --- Polices ---------------------------------------------------------------------
# Les polices du jeu sont des fichiers libres (licence OFL) rangés dans assets/fonts/.
# Si un fichier manque, on prend une police installée sur Windows, puis celle de Godot.

## Affiche Art déco, pour les grands titres (carnet, menu, chiffres de la montre).
const DISPLAY_FONT_FILE: String = "res://assets/fonts/limelight/Limelight-Regular.ttf"
## Géométrique des années 30, pour les noms et les onglets.
const TITLE_FONT_FILE: String = "res://assets/fonts/josefin_sans/JosefinSans-Variable.ttf"
## Texte courant, avec empattements, façon livre.
const BODY_FONT_FILE: String = "res://assets/fonts/eb_garamond/EBGaramond-Variable.ttf"
const BODY_ITALIC_FONT_FILE: String = "res://assets/fonts/eb_garamond/EBGaramond-Italic-Variable.ttf"
## Écriture du détective.
const HAND_FONT_FILE: String = "res://assets/fonts/caveat/Caveat-Variable.ttf"

const BODY_FONTS: PackedStringArray = ["Georgia", "Book Antiqua", "Palatino Linotype", "Times New Roman", "serif"]
const TITLE_FONTS: PackedStringArray = ["Bahnschrift", "Century Gothic", "Franklin Gothic Medium", "sans-serif"]
const DISPLAY_FONTS: PackedStringArray = ["Broadway", "Bauhaus 93", "Bahnschrift", "Century Gothic", "sans-serif"]
const HAND_FONTS: PackedStringArray = ["Segoe Script", "Lucida Handwriting", "Ink Free", "Brush Script MT", "cursive"]

static var _body_font: Font
static var _body_italic_font: Font
static var _body_bold_font: Font
static var _title_font: Font
static var _display_font: Font
static var _card_font: Font
static var _hand_font: Font
static var _theme: Theme


## Police du texte courant (avec empattements, façon livre).
static func body_font() -> Font:
	if _body_font == null:
		_body_font = _font_from(BODY_FONT_FILE, BODY_FONTS, false, 0)
	return _body_font


static func body_italic_font() -> Font:
	if _body_italic_font == null:
		_body_italic_font = _font_from(BODY_ITALIC_FONT_FILE, BODY_FONTS, true, 0)
	return _body_italic_font


## Le gras ([b]…[/b]) : il souligne les mots importants d'une réplique.
static func body_bold_font() -> Font:
	if _body_bold_font == null:
		_body_bold_font = _font_from(BODY_FONT_FILE, BODY_FONTS, false, 700)
	return _body_bold_font


## Police des titres et des noms : géométrique, écrite en capitales espacées.
static func title_font() -> Font:
	if _title_font == null:
		# Une seule FontVariation pour la graisse et l'espacement : deux emboîtées
		# perdraient la graisse de celle du dedans.
		var font := _font_from(TITLE_FONT_FILE, TITLE_FONTS, false, 600)
		var spaced := font as FontVariation
		if spaced == null:
			spaced = FontVariation.new()
			spaced.base_font = font
		spaced.spacing_glyph = 2
		_title_font = spaced
	return _title_font


## Police des fiches du carnet : la même que les titres, plus serrée et plus grasse.
static func card_font() -> Font:
	if _card_font == null:
		_card_font = _font_from(TITLE_FONT_FILE, TITLE_FONTS, false, 700)
	return _card_font


## Police d'affiche Art déco, pour les grands titres.
static func display_font() -> Font:
	if _display_font == null:
		_display_font = _font_from(DISPLAY_FONT_FILE, DISPLAY_FONTS, false, 0)
	return _display_font


## Police manuscrite des notes du détective.
static func hand_font() -> Font:
	if _hand_font == null:
		_hand_font = _font_from(HAND_FONT_FILE, HAND_FONTS, false, 500)
	return _hand_font


## Vrai si les fichiers de police du jeu sont présents (sinon on utilise celles de Windows).
static func has_font_files() -> bool:
	for path: String in [DISPLAY_FONT_FILE, TITLE_FONT_FILE, BODY_FONT_FILE, BODY_ITALIC_FONT_FILE, HAND_FONT_FILE]:
		if not ResourceLoader.exists(path):
			return false
	return true


## Oublie les polices et le thème déjà construits (après l'ajout d'un fichier de police).
static func reset() -> void:
	_body_font = null
	_body_italic_font = null
	_body_bold_font = null
	_title_font = null
	_display_font = null
	_card_font = null
	_hand_font = null
	_theme = null


## Le thème commun : boutons, textes, barres de défilement.
static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	theme.default_font = body_font()
	theme.default_font_size = 26
	theme.set_color(&"font_color", &"Label", CREAM)
	theme.set_color(&"default_color", &"RichTextLabel", CREAM)
	theme.set_font(&"italics_font", &"RichTextLabel", body_italic_font())
	theme.set_font(&"bold_font", &"RichTextLabel", body_bold_font())

	theme.set_stylebox(&"normal", &"Button", _button_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	theme.set_stylebox(&"hover", &"Button", _button_box(Color(GOLD, 0.14), GOLD_DARK))
	theme.set_stylebox(&"pressed", &"Button", _button_box(Color(GOLD, 0.24), GOLD))
	theme.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	theme.set_stylebox(&"disabled", &"Button", _button_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	theme.set_color(&"font_color", &"Button", CREAM)
	theme.set_color(&"font_hover_color", &"Button", GOLD)
	theme.set_color(&"font_pressed_color", &"Button", GOLD)
	theme.set_color(&"font_focus_color", &"Button", CREAM)
	theme.set_color(&"font_disabled_color", &"Button", MUTED)
	_theme = theme
	return theme


## Fond d'un panneau sombre bordé d'or (dialogue, sous-titres, menus).
static func night_panel(margin_h: float = 36.0, margin_v: float = 26.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = NIGHT
	box.set_border_width_all(2)
	box.border_color = GOLD
	box.set_corner_radius_all(0)
	box.content_margin_left = margin_h
	box.content_margin_right = margin_h
	box.content_margin_top = margin_v
	box.content_margin_bottom = margin_v
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 12
	return box


## Fond papier (carnet, notes manuscrites).
static func paper_panel(margin: float = 28.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.set_border_width_all(1)
	box.border_color = PAPER_DARK
	box.set_content_margin_all(margin)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 10
	box.shadow_offset = Vector2(4, 6)
	return box


## Petite plaque dorée pour un nom (« LE MAJORDOME »).
static func name_plate() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = GOLD
	box.border_color = GOLD_DARK
	box.set_border_width_all(2)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


## Un chiffre romain pour numéroter les réponses (1 → « I »).
static func roman(number: int) -> String:
	const VALUES: Array[int] = [10, 9, 5, 4, 1]
	const SYMBOLS: PackedStringArray = ["X", "IX", "V", "IV", "I"]
	var result := ""
	var rest := clampi(number, 1, 39)
	for i: int in VALUES.size():
		while rest >= VALUES[i]:
			result += SYMBOLS[i]
			rest -= VALUES[i]
	return result


static func _button_box(background: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.border_width_left = 3
	box.content_margin_left = 16.0
	box.content_margin_right = 12.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box


static func _make_font(names: PackedStringArray, italic: bool) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_italic = italic
	font.allow_system_fallback = true
	return font


## Une police : le fichier du jeu s'il existe, sinon une police du système.
## weight > 0 choisit une graisse (400 = normal, 700 = gras) sur une police variable.
static func _font_from(file_path: String, fallback_names: PackedStringArray, italic: bool, weight: int) -> Font:
	if ResourceLoader.exists(file_path):
		var file := load(file_path) as FontFile
		if file != null:
			if weight <= 0:
				return file
			var variation := FontVariation.new()
			variation.base_font = file
			variation.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): weight }
			return variation
	var system := _make_font(fallback_names, italic)
	if weight > 0:
		system.font_weight = weight
	return system
