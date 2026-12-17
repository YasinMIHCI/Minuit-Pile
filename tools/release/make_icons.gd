extends SceneTree
## Fabrique les images du jeu à partir des dessins SVG :
## - icon.ico (icône de MinuitPile.exe, 16 à 256 pixels) depuis icon.svg ;
## - assets/ui/splash.png (écran de démarrage) depuis assets/ui/splash.svg ;
## - steam/icon_256.png (icône pour la page Steam).
## Lancer : <console.exe> --headless --path . -s res://tools/release/make_icons.gd

const ICON_SVG: String = "res://icon.svg"
const ICON_ICO: String = "res://icon.ico"
const SPLASH_SVG: String = "res://assets/ui/splash.svg"
const SPLASH_PNG: String = "res://assets/ui/splash.png"
const STEAM_ICON: String = "res://docs/steam/images/icon_256.png"
## Tailles de l'icône Windows.
const ICO_SIZES: Array[int] = [16, 24, 32, 48, 64, 128, 256]


func _init() -> void:
	var ok := make_ico(ICON_SVG, ICON_ICO) and render_svg(SPLASH_SVG, SPLASH_PNG, 1.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STEAM_ICON.get_base_dir()))
	ok = ok and render_svg(ICON_SVG, STEAM_ICON, 1.0)
	print("Images du jeu : ", "faites" if ok else "ÉCHEC")
	quit(0 if ok else 1)


## Dessine un SVG en image (scale : multiplie la taille écrite dans le SVG).
static func load_svg(path: String, scale: float) -> Image:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Dessin introuvable : %s" % path)
		return null
	var image := Image.new()
	if image.load_svg_from_string(text, scale) != OK:
		push_error("Dessin illisible : %s" % path)
		return null
	return image


static func render_svg(svg_path: String, png_path: String, scale: float) -> bool:
	var image := load_svg(svg_path, scale)
	return image != null and image.save_png(png_path) == OK


## Un fichier .ico avec une image PNG par taille (Windows Vista et suivants le lisent).
static func make_ico(svg_path: String, ico_path: String) -> bool:
	var big := load_svg(svg_path, 1.0)
	if big == null:
		return false
	var pngs: Array[PackedByteArray] = []
	for size: int in ICO_SIZES:
		var image := load_svg(svg_path, float(size) / float(big.get_width()))
		if image == null:
			return false
		if image.get_width() != size:
			image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		pngs.append(image.save_png_to_buffer())
	var file := FileAccess.open(ico_path, FileAccess.WRITE)
	if file == null:
		return false
	# En-tête : réservé, type 1 (icône), nombre d'images.
	file.store_16(0)
	file.store_16(1)
	file.store_16(ICO_SIZES.size())
	var offset := 6 + 16 * ICO_SIZES.size()
	for i: int in ICO_SIZES.size():
		var size := ICO_SIZES[i]
		file.store_8(0 if size >= 256 else size)  # largeur (0 = 256)
		file.store_8(0 if size >= 256 else size)  # hauteur
		file.store_8(0)  # pas de palette
		file.store_8(0)
		file.store_16(1)  # plans
		file.store_16(32)  # bits par pixel
		file.store_32(pngs[i].size())
		file.store_32(offset)
		offset += pngs[i].size()
	for png: PackedByteArray in pngs:
		file.store_buffer(png)
	file.close()
	return true
