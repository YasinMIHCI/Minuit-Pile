"""Fabrique les personnages du manoir (étape 7.11), dans Blender, en ligne de commande.

Point de départ : les corps de base et les coiffures « Universal Base Characters » de Quaternius
(CC0) et ses deux « Universal Animation Library » (CC0), rangés dans sources/models/quaternius/.

Ce que fait le script :
- la bibliothèque d'animations partagée : assets/models/characters/shared/character_animations.glb
  (le squelette seul et ses animations, renommées simplement : idle, walk, sit, dance…) ;
- un modèle par personnage : assets/models/characters/<id>/<id>.glb. Tous ont le même squelette
  (les os sont alignés exactement sur ceux des animations), ce qui permet de partager les animations.
  La tenue est fabriquée ici : le corps est découpé en zones (veste, chemise, pantalon, chaussures,
  gants…) qui prennent chacune leur couleur et un peu d'épaisseur ; on ajoute des pièces (jupe,
  basques d'habit, tablier, chapeau, lunettes, moustache, appareil photo…), la coiffure teintée,
  la taille et la carrure.

Commande (depuis le dossier du projet) :
  blender -b --factory-startup --python tools/blender/make_characters.py -- [--only master,wife] [--no-anims] [--preview dossier]

--preview enregistre une image de face et de profil de chaque personnage (pour vérifier à l'œil).
"""

import bmesh
import bpy
import math
import os
import sys

import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "sources", "models", "quaternius")
OUT = os.path.join(ROOT, "assets", "models", "characters")
ANIMATIONS_OUT = os.path.join(OUT, "shared", "character_animations.glb")

BASES = {
	"male": ("Superhero_Male_FullBody.gltf", "T_Superhero_Male_Ligh.png", "T_Hair_1_BaseColor.png"),
	"female": ("Superhero_Female_FullBody.gltf", "T_Superhero_Female_Light_BaseColor.png", "T_Hair_2_BaseColor.png"),
}

# Les animations gardées : nouveau nom -> nom dans la bibliothèque de Quaternius.
ANIMATIONS = {
	"idle": "Idle_Loop",
	"talk": "Idle_Talking_Loop",
	"walk": "Walk_Loop",
	"walk_formal": "Walk_Formal_Loop",
	"jog": "Jog_Fwd_Loop",
	"sprint": "Sprint_Loop",
	"sit_down": "Sitting_Enter",
	"sit": "Sitting_Idle_Loop",
	"sit_talk": "Sitting_Talking_Loop",
	"stand_up": "Sitting_Exit",
	"dance": "Dance_Loop",
	"death": "Death01",
	"interact": "Interact",
	"pickup": "PickUp_Table",
	"aim": "Pistol_Aim_Neutral",
	"shoot": "Pistol_Shoot",
	"crouch": "Crouch_Idle_Loop",
	"crouch_walk": "Crouch_Fwd_Loop",
	"kneel_work": "Fixing_Kneeling",
	"drive": "Driving_Loop",
	"hit": "Hit_Chest",
	"push": "Push_Loop",
	"drink": "Consume",
	"fold_arms": "Idle_FoldArms_Loop",
	"no": "Idle_No_Loop",
	"phone": "Idle_TalkingPhone_Loop",
	"carry_walk": "Walk_Carry_Loop",
	"yes": "Yes",
	"lie_up": "LayToIdle",
	"lean": "Idle_Rail_Loop",
	"water": "Farm_Watering",
	"search": "Chest_Open",
	"knockback": "Hit_Knockback",
}


# --- Couleurs -----------------------------------------------------------------------------------

def raw(hex_color):
	"""Une couleur « #rrggbb » telle quelle (pour peindre dans une texture, qui est en sRGB)."""
	hex_color = hex_color.lstrip("#")
	return tuple(int(hex_color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)) + (1.0,)


def srgb(hex_color):
	"""Une couleur « #rrggbb » (sRGB) en couleur linéaire de Blender."""
	hex_color = hex_color.lstrip("#")
	values = [int(hex_color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
	return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values) + (1.0,)


SKIN_TONES = {
	"pale": "#efcdb4",
	"light": "#e6b999",
	"ruddy": "#e3a88e",
	"olive": "#cc9e78",
	"weathered": "#c08d66",
}

# Minceur des membres (les corps de base sont des super-héros) : bras, avant-bras, cuisses, mollets.
LIMB_SLIMMING = {
	"male": {"upperarm_": 0.7, "lowerarm_": 0.8, "thigh_": 0.9, "calf_": 0.93},
	"female": {"upperarm_": 0.9, "lowerarm_": 0.94, "thigh_": 0.97, "calf_": 0.97},
}
LIMB_CHILD = {"upperarm_": "lowerarm_", "lowerarm_": "hand_", "thigh_": "calf_", "calf_": "foot_"}

BLACK = "#16161a"
WHITE = "#ecebe4"
IVORY = "#e6dcc4"

# --- Les personnages ----------------------------------------------------------------------------
# outfit : « suit » (veste, chemise, pantalon), « dress » (robe), « skirt_suit » (tailleur jupe),
#          « uniform » (veste fermée jusqu'au col, sans chemise visible).
# Champs utiles : base, height (m), build (carrure : largeur, profondeur), belly (ventre, m),
# skin, hair (coiffure Quaternius ou None), hair_color, brows (couleur des sourcils), mustache,
# beard, glasses (« round », « monocle », « goggles »), hat (« beret », « cap », « chauffeur »,
# « kepi », « toque », « maid »), colors (veste, chemise, gilet, pantalon, chaussures, gants, robe…),
# tie (« bow », « long », None), tails (habit à queue-de-pie), apron, gloves (« short », « long »),
# sleeves (« long », « short », « none »), neckline (« high », « low », « bare »), hem (hauteur de
# l'ourlet, en fraction : 0 = cheville, 1 = taille), pearls, camera, keys, lips, rosette, medals.

CHARACTERS = {
	# La famille
	"master": dict(base="male", height=1.88, build=(0.95, 0.95), skin="pale", hair="Hair_Buzzed", hair_color="#e8e6e0", brows="#d8d6d0", mustache="#e8e6e0",
		outfit="suit", tails=True, tie="bow", colors=dict(jacket=BLACK, shirt=WHITE, vest=WHITE, trousers=BLACK, shoes=BLACK, tie=WHITE), ring=True),
	"wife": dict(base="female", height=1.76, build=(0.88, 0.9), skin="pale", hair="Hair_Long", hair_color="#efe3b8", brows="#9a8a6a", lips="#5a1424",
		outfit="dress", neckline="bare", sleeves="none", hem=0.0, colors=dict(dress="#1f7a4e", shoes="#1f7a4e"), pearls=True),
	"heir": dict(base="male", height=1.80, build=(0.9, 0.92), skin="light", hair="Hair_SimpleParted", hair_color="#3a2a1c", brows="#3a2a1c", mustache="#3a2a1c", mustache_style="thin",
		outfit="suit", tie="bow", colors=dict(jacket=BLACK, shirt=WHITE, vest=BLACK, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	# Les invités
	"deputy": dict(base="male", height=1.78, build=(1.12, 1.15), belly=0.09, skin="ruddy", hair=None, brows="#6a5a4a", glasses="monocle",
		outfit="suit", tie="bow", colors=dict(jacket="#20202a", shirt=WHITE, vest="#20202a", trousers="#20202a", shoes=BLACK, tie=BLACK), rosette=True),
	"banker": dict(base="male", height=1.74, build=(0.85, 0.85), skin="pale", hair="Hair_SimpleParted", hair_color="#8a8a86", brows="#7a7a76", glasses="round",
		outfit="suit", tie="long", colors=dict(jacket="#6c6c66", shirt=WHITE, vest="#6c6c66", trousers="#6c6c66", shoes=BLACK, tie="#3a2f2a")),
	"diplomat": dict(base="male", height=1.82, build=(0.94, 0.94), skin="olive", hair="Hair_SimpleParted", hair_color="#2a2622", brows="#3a3632", temples="#b8b6b0", mustache="#2a2622", mustache_style="thin",
		outfit="suit", tie="long", gloves="short", colors=dict(jacket="#1b2340", shirt=WHITE, vest="#1b2340", trousers="#1b2340", shoes=BLACK, tie="#7a1c2a", gloves="#a9a9a6")),
	"journalist": dict(base="female", height=1.62, build=(0.86, 0.9), skin="light", hair="Hair_BuzzedFemale", hair_color="#141214", brows="#141214", hat="beret", hat_color="#1a1a1f",
		outfit="skirt_suit", neckline="high", sleeves="long", hem=0.45, colors=dict(jacket="#5d5a52", shirt=IVORY, dress="#5d5a52", shoes="#2a2420")),
	"singer": dict(base="female", height=1.70, build=(0.88, 0.9), skin="light", hair="Hair_Long", hair_color="#8a3a1e", brows="#6a2a16", lips="#b0162a",
		outfit="dress", neckline="bare", sleeves="none", gloves="long", hem=0.0, colors=dict(dress="#b9bcc4", shoes="#b9bcc4", gloves=BLACK), gloss=dict(dress=0.5)),
	"photographer": dict(base="male", height=1.76, build=(0.95, 0.95), skin="light", hair="Hair_SimpleParted", hair_color="#5a3a22", brows="#4a2e1a", hat="cap", hat_color="#7a6a4e",
		outfit="suit", tie="long", colors=dict(jacket="#7a6a4e", shirt=IVORY, vest="#5a4e3a", trousers="#4e4436", shoes="#3a2a1c", tie="#5a2a1a"), camera=True),
	"doctor": dict(base="male", height=1.76, build=(1.0, 1.02), belly=0.04, skin="light", hair="Hair_Buzzed", hair_color="#b0aca4", brows="#9a968e", beard="#b8b4ac", glasses="round",
		outfit="suit", tie="bow", colors=dict(jacket=BLACK, shirt=WHITE, vest=BLACK, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"guest_marquise": dict(base="female", height=1.60, build=(0.98, 1.0), belly=0.03, skin="pale", hair="Hair_Buns", hair_color="#dcdad6", brows="#bcbab6", lips="#8a3a4a",
		outfit="dress", neckline="high", sleeves="long", hem=0.0, colors=dict(dress="#5a2a62", shoes="#2a1a2a"), pearls=True, glasses="round"),
	"guest_aviator": dict(base="female", height=1.72, build=(0.9, 0.9), skin="light", hair="Hair_Long", hair_color="#5a3a22", brows="#4a2e1a", lips="#9a2a2a", glasses="goggles",
		outfit="suit", tie=None, colors=dict(jacket="#7a4a26", shirt=IVORY, vest="#7a4a26", trousers="#b5a582", shoes="#3a2416"), boots=True),
	"guest_general": dict(base="male", height=1.80, build=(1.02, 1.05), belly=0.05, skin="weathered", hair="Hair_Buzzed", hair_color="#c8c6c0", brows="#b0aea8", mustache="#d0cec8",
		outfit="uniform", tie=None, hat="kepi", hat_color="#9a2a2a", colors=dict(jacket="#5e5a3e", trousers="#3a3a3e", shoes=BLACK, belt="#3a2416"), medals=True),
	"guest_notary": dict(base="male", height=1.70, build=(0.96, 1.0), belly=0.05, skin="pale", hair=None, brows="#8a8a86", glasses="round",
		outfit="suit", tie="long", colors=dict(jacket="#2a2a30", shirt=WHITE, vest="#2a2a30", trousers="#3a3a40", shoes=BLACK, tie="#2a2a30")),
	# Le personnel
	"butler": dict(base="male", height=1.92, build=(0.86, 0.88), skin="pale", hair="Hair_SimpleParted", hair_color="#6a6a68", brows="#6a6a68", sideburns="#8a8a88",
		outfit="suit", tails=True, tie="bow", gloves="short", shirt_v=0.02, colors=dict(jacket=BLACK, shirt=WHITE, vest="#c9a64a", trousers=BLACK, shoes=BLACK, tie=BLACK, gloves=WHITE), vest_stripes=True, keys=True),
	"valet": dict(base="male", height=1.75, build=(0.94, 0.94), skin="light", hair="Hair_SimpleParted", hair_color="#2a2a2a", brows="#2a2a2a",
		outfit="suit", tie="bow", colors=dict(jacket=BLACK, shirt=WHITE, vest="#3a3a3a", trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"footman_1": dict(base="male", height=1.83, build=(0.98, 0.98), skin="light", hair="Hair_SimpleParted", hair_color="#6a4a2a", brows="#5a3a1e",
		outfit="uniform", tie=None, gloves="short", colors=dict(jacket="#1d2742", trousers=BLACK, shoes=BLACK, gloves=WHITE, trim="#c9a64a")),
	"footman_2": dict(base="male", height=1.80, build=(0.96, 0.98), skin="light", hair="Hair_Buzzed", hair_color="#2a2218", brows="#2a2218",
		outfit="uniform", tie=None, gloves="short", colors=dict(jacket="#1d2742", trousers=BLACK, shoes=BLACK, gloves=WHITE, trim="#c9a64a")),
	"chauffeur": dict(base="male", height=1.84, build=(1.05, 1.02), skin="weathered", hair="Hair_Buzzed", hair_color="#2a2620", brows="#2a2620", hat="chauffeur", hat_color="#1a1c20",
		outfit="uniform", tie=None, gloves="short", colors=dict(jacket="#1a1c20", trousers="#1a1c20", shoes=BLACK, gloves="#2a2018", trim="#5a5a5a"), boots=True),
	"cook": dict(base="female", height=1.64, build=(1.1, 1.12), belly=0.06, skin="ruddy", hair="Hair_Buns", hair_color="#4a3a2a", brows="#4a3a2a", hat="toque", hat_color=WHITE,
		outfit="dress", neckline="high", sleeves="short", hem=0.25, apron="long", colors=dict(dress=WHITE, shoes=BLACK, apron=WHITE)),
	"kitchen_maid": dict(base="female", height=1.58, build=(0.9, 0.92), skin="ruddy", hair="Hair_Buns", hair_color="#7a4a22", brows="#6a3a18",
		outfit="dress", neckline="high", sleeves="short", hem=0.3, apron="long", hat="maid", hat_color=WHITE, colors=dict(dress="#7c8aa0", shoes=BLACK, apron=WHITE)),
	"maid_guests": dict(base="female", height=1.66, build=(0.9, 0.92), skin="light", hair="Hair_Buns", hair_color="#3a2a1e", brows="#3a2a1e",
		outfit="dress", neckline="high", sleeves="long", hem=0.35, apron="short", hat="maid", hat_color=WHITE, colors=dict(dress=BLACK, shoes=BLACK, apron=WHITE)),
	"maid_family": dict(base="female", height=1.63, build=(0.88, 0.9), skin="pale", hair="Hair_Buns", hair_color="#c8a060", brows="#a88040",
		outfit="dress", neckline="high", sleeves="long", hem=0.35, apron="short", hat="maid", hat_color=WHITE, colors=dict(dress="#2a1e26", shoes=BLACK, apron=WHITE)),
	"gardener": dict(base="male", height=1.72, build=(1.0, 1.0), skin="weathered", hair="Hair_Buzzed", hair_color="#8a8478", brows="#7a7468", beard="#9a948a", hat="cap", hat_color="#4a4a32",
		outfit="suit", tie=None, colors=dict(jacket="#5a6a3a", shirt="#c8bea0", vest="#4a4030", trousers="#5a4a32", shoes="#3a2a1c"), boots=True),
	"technician": dict(base="male", height=1.76, build=(0.95, 0.95), skin="light", hair="Hair_SimpleParted", hair_color="#3a3028", brows="#3a3028",
		outfit="uniform", tie=None, colors=dict(jacket="#5a6272", trousers="#3a3e48", shoes=BLACK)),
	"technician_2": dict(base="male", height=1.70, build=(1.0, 1.0), skin="light", hair="Hair_Buzzed", hair_color="#a86a32", brows="#985a22", hat="cap", hat_color="#6a6450",
		outfit="uniform", tie=None, colors=dict(jacket="#8a8070", trousers="#4a463e", shoes="#3a2a1c")),
	# L'orchestre : vestes blanches de soirée
	"bandleader": dict(base="male", height=1.80, build=(0.96, 0.96), skin="light", hair="Hair_SimpleParted", hair_color="#1a1614", brows="#1a1614", mustache="#1a1614", mustache_style="thin",
		outfit="suit", tie="bow", colors=dict(jacket=IVORY, shirt=WHITE, vest=IVORY, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"pianist": dict(base="male", height=1.74, build=(0.94, 0.98), belly=0.03, skin="ruddy", hair="Hair_SimpleParted", hair_color="#6a5030", brows="#5a4020",
		outfit="suit", tie="bow", colors=dict(jacket=IVORY, shirt=WHITE, vest=IVORY, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"saxophonist": dict(base="male", height=1.78, build=(0.92, 0.94), skin="olive", hair="Hair_SimpleParted", hair_color="#141210", brows="#141210",
		outfit="suit", tie="bow", colors=dict(jacket=IVORY, shirt=WHITE, vest=IVORY, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"bassist": dict(base="male", height=1.86, build=(0.98, 0.98), skin="light", hair="Hair_Buzzed", hair_color="#2a2018", brows="#2a2018", mustache="#2a2018",
		outfit="suit", tie="bow", colors=dict(jacket=IVORY, shirt=WHITE, vest=IVORY, trousers=BLACK, shoes=BLACK, tie=BLACK)),
	"drummer": dict(base="male", height=1.72, build=(1.0, 1.0), skin="light", hair="Hair_Buzzed", hair_color="#4a3a2a", brows="#4a3a2a",
		outfit="suit", tie="bow", colors=dict(jacket=IVORY, shirt=WHITE, vest=IVORY, trousers=BLACK, shoes=BLACK, tie=BLACK)),
}

# Épaisseur ajoutée par chaque zone de vêtement (en mètres), et zones qu'on lisse (les muscles
# du corps de base ne doivent pas se voir sous les vêtements).
THICKNESS = {"jacket": 0.016, "vest": 0.011, "shirt": 0.007, "trousers": 0.010, "dress": 0.009, "shoes": 0.012, "gloves": 0.004, "trim": 0.016, "belt": 0.02, "stockings": 0.001}
SMOOTHED = {"jacket", "vest", "shirt", "trousers", "dress", "shoes", "gloves", "trim", "belt", "stockings"}


# --- Outils Blender -----------------------------------------------------------------------------

def clear_scene():
	for obj in list(bpy.data.objects):
		bpy.data.objects.remove(obj, do_unlink=True)
	for collection in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions, bpy.data.images, bpy.data.cameras, bpy.data.lights):
		for block in list(collection):
			if block.users == 0 or collection in (bpy.data.actions,):
				try:
					collection.remove(block)
				except Exception:
					pass


def import_gltf(path):
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=path)
	new = [o for o in bpy.data.objects if o not in before]
	for obj in list(new):
		if obj.name.startswith("Icosphere"):
			bpy.data.objects.remove(obj, do_unlink=True)
			new.remove(obj)
	return new


def set_active(obj):
	bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
	for other in bpy.context.view_layer.objects:
		other.select_set(False)
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)


def action_channelbags(action):
	"""Les paquets de courbes d'une action (Blender 5 : actions en calques et emplacements)."""
	for layer in action.layers:
		for strip in layer.strips:
			for bag in strip.channelbags:
				yield bag


def make_material(name, color, roughness=0.8, metallic=0.0, image=None):
	mat = bpy.data.materials.new(name)
	try:
		mat.use_nodes = True
	except Exception:
		pass
	mat.diffuse_color = color
	bsdf = mat.node_tree.nodes.get("Principled BSDF")
	bsdf.inputs["Base Color"].default_value = color
	bsdf.inputs["Roughness"].default_value = roughness
	bsdf.inputs["Metallic"].default_value = metallic
	if image is not None:
		node = mat.node_tree.nodes.new("ShaderNodeTexImage")
		node.image = image
		mat.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
	return mat


def recolored_image(name, path, tint=None, flat=None, size=1024, amount=1.0):
	"""Une copie réduite d'une texture, teintée (multipliée) ou rapprochée d'une couleur unie."""
	source = bpy.data.images.load(path, check_existing=True)
	image = source.copy()
	image.name = name
	image.scale(size, size)
	pixels = np.empty(size * size * 4, dtype=np.float32)
	image.pixels.foreach_get(pixels)
	pixels = pixels.reshape(-1, 4)
	if tint is not None:
		pixels[:, :3] = np.clip(pixels[:, :3] * np.array(tint[:3], dtype=np.float32), 0.0, 1.0)
	if flat is not None:
		# Garde les détails (la luminance relative) mais prend la couleur voulue.
		lum = pixels[:, :3].mean(axis=1, keepdims=True)
		relative = lum / max(float(lum.mean()), 1e-4)
		target = np.clip(np.array(flat[:3], dtype=np.float32) * (0.55 + 0.45 * relative), 0.0, 1.0)
		pixels[:, :3] = pixels[:, :3] * (1.0 - amount) + target * amount
	image.pixels.foreach_set(pixels.ravel())
	image.update()
	return image


# --- Le squelette des animations ----------------------------------------------------------------

def load_animation_rig():
	"""Les positions de repos des os du squelette des animations (espace de l'armature)."""
	clear_scene()
	objects = import_gltf(os.path.join(SRC, "ual", "UAL1_Standard.glb"))
	arm = [o for o in objects if o.type == "ARMATURE"][0]
	rest = {bone.name: bone.matrix_local.copy() for bone in arm.data.bones}
	clear_scene()
	return rest


def build_animation_library():
	clear_scene()
	objects = import_gltf(os.path.join(SRC, "ual", "UAL1_Standard.glb"))
	arm = [o for o in objects if o.type == "ARMATURE"][0]
	others = import_gltf(os.path.join(SRC, "ual", "UAL2_Standard.glb"))
	by_name = {a.name: a for a in bpy.data.actions}
	if arm.animation_data is None:
		arm.animation_data_create()
	for track in list(arm.animation_data.nla_tracks):
		arm.animation_data.nla_tracks.remove(track)
	arm.animation_data.action = None
	kept = 0
	for new_name, source_name in ANIMATIONS.items():
		action = by_name.get(source_name)
		if action is None:
			print("ANIMATION ABSENTE :", source_name)
			continue
		# Seuls le bassin garde sa position (il monte et descend) ; les autres os ne tournent que.
		# Ainsi les proportions de chaque personnage sont respectées.
		for bag in action_channelbags(action):
			for curve in list(bag.fcurves):
				path = curve.data_path
				bone = path.split('"')[1] if '"' in path else ""
				if path.endswith("scale") or bone == "root" or (path.endswith("location") and bone != "pelvis"):
					bag.fcurves.remove(curve)
		action.name = new_name
		track = arm.animation_data.nla_tracks.new()
		track.name = new_name
		strip = track.strips.new(new_name, int(action.frame_range[0]), action)
		if len(action.slots) > 0:
			strip.action_slot = action.slots[0]
		track.mute = True
		kept += 1
	for obj in objects + others:
		if obj != arm and obj.name in bpy.data.objects:
			bpy.data.objects.remove(obj, do_unlink=True)
	set_active(arm)
	os.makedirs(os.path.dirname(ANIMATIONS_OUT), exist_ok=True)
	bpy.ops.export_scene.gltf(filepath=ANIMATIONS_OUT, export_format="GLB", use_selection=True, export_animations=True,
		export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_skins=True, export_yup=True)
	print("ANIMATIONS : %d dans %s" % (kept, ANIMATIONS_OUT))


# --- Un personnage ------------------------------------------------------------------------------

class Body:
	"""Le corps de base importé : armature, maillage, repères (articulations)."""

	def __init__(self, base):
		gltf, skin_texture, hair_texture = BASES[base]
		self.base = base
		objects = import_gltf(os.path.join(SRC, "ubc", gltf))
		self.arm = [o for o in objects if o.type == "ARMATURE"][0]
		meshes = [o for o in objects if o.type == "MESH"]
		self.body = max(meshes, key=lambda o: len(o.data.vertices))
		# Le maillage importé est coupé le long des coutures de texture : on le recoud (sinon
		# l'épaisseur des vêtements ouvrirait des fentes), et on oublie ses normales figées.
		bm = bmesh.new()
		bm.from_mesh(self.body.data)
		bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
		bm.to_mesh(self.body.data)
		bm.free()
		set_active(self.body)
		try:
			bpy.ops.mesh.customdata_custom_splitnormals_clear()
		except Exception:
			pass
		self.body.data.shade_smooth()
		self.eyes = next((o for o in meshes if o.name.startswith("Eyes")), None)
		self.brows = next((o for o in meshes if o.name.startswith("Eyebrows")), None)
		self.skin_texture = os.path.join(SRC, "ubc", skin_texture)
		self.hair_texture = os.path.join(SRC, "ubc", hair_texture)
		self.extras = []

	def joint(self, name):
		return self.arm.data.bones[name].head_local.copy()


def align_skeleton(body, rest):
	"""Donne à chaque os l'orientation exacte de l'os des animations (en gardant sa place), et
	décale l'os racine pour que le bassin animé tombe à la hauteur du bassin de ce corps."""
	set_active(body.arm)
	bpy.ops.object.mode_set(mode="EDIT")
	bones = body.arm.data.edit_bones
	for bone in bones:
		bone.use_connect = False
	pelvis_here = bones["pelvis"].head.copy()
	pelvis_anim = rest["pelvis"].translation.copy()
	ordered = sorted(bones, key=lambda b: len(b.parent_recursive))
	for bone in ordered:
		if bone.name not in rest:
			continue
		head = bone.head.copy()
		if bone.name == "root":
			head = pelvis_here - pelvis_anim + rest["root"].translation
		matrix = rest[bone.name].to_3x3().to_4x4()
		matrix.translation = head
		bone.matrix = matrix
	bpy.ops.object.mode_set(mode="OBJECT")


def vertex_data(obj):
	mesh = obj.data
	count = len(mesh.vertices)
	co = np.empty(count * 3, dtype=np.float64)
	mesh.vertices.foreach_get("co", co)
	normals = np.empty(count * 3, dtype=np.float64)
	mesh.vertices.foreach_get("normal", normals)
	names = [g.name for g in obj.vertex_groups]
	weights = np.zeros((count, len(names)), dtype=np.float64)
	for vertex in mesh.vertices:
		for group in vertex.groups:
			weights[vertex.index, group.group] = group.weight
	return co.reshape(-1, 3), normals.reshape(-1, 3), names, weights


def group_sum(names, weights, wanted):
	columns = [i for i, n in enumerate(names) if any(n == w or n.startswith(w) for w in wanted)]
	if not columns:
		return np.zeros(weights.shape[0])
	return weights[:, columns].sum(axis=1)


def smoothstep(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


class Landmarks:
	def __init__(self, body):
		j = body.joint
		self.pelvis = j("pelvis")
		self.waist_z = j("spine_02").z
		self.belly_z = (j("spine_01").z + j("pelvis").z) * 0.5 + 0.03
		self.chest_z = j("spine_03").z + 0.05
		self.neck_z = j("neck_01").z
		self.head_z = j("Head").z
		self.hip_z = j("thigh_l").z
		self.knee_z = j("calf_l").z
		self.ankle_z = j("foot_l").z
		self.shoulder_x = abs(j("upperarm_l").x)
		self.elbow_x = abs(j("lowerarm_l").x)
		self.wrist_x = abs(j("hand_l").x)
		self.left_sign = 1.0 if j("upperarm_l").x > 0 else -1.0
		self.spine = [(j(n).z, j(n).y) for n in ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head")]
		co = np.array([v.co[:] for v in body.body.data.vertices])
		self.top_z = float(co[:, 2].max())
		head = co[co[:, 2] > self.head_z]
		self.face_front_y = float(head[:, 1].min())
		self.head_back_y = float(head[:, 1].max())
		self.head_half_width = float(np.abs(head[:, 0]).max())
		# Le bout du nez : le point le plus en avant près de l'axe, sous les yeux.
		eyes_z = self.head_z + 0.06
		if body.eyes is not None:
			eye_co = np.array([v.co[:] for v in body.eyes.data.vertices])
			eyes_z = float(eye_co[:, 2].mean())
			self.eye_y = float(eye_co[:, 1].min())
			self.eye_x = float(np.abs(eye_co[:, 0]).mean())
		else:
			self.eye_y = self.face_front_y + 0.02
			self.eye_x = 0.032
		self.eyes_z = eyes_z
		nose = co[(np.abs(co[:, 0]) < 0.02) & (co[:, 2] < eyes_z) & (co[:, 2] > eyes_z - 0.08)]
		index = int(np.argmin(nose[:, 1]))
		self.nose = Vector(nose[index])
		self.mouth = Vector((0.0, self.nose.y + 0.012, self.nose.z - 0.03))

	def spine_y(self, z):
		zs = np.array([s[0] for s in self.spine])
		ys = np.array([s[1] for s in self.spine])
		return np.interp(z, zs, ys)


def reshape_body(body, marks, recipe, co, names, weights):
	"""Carrure (largeur et profondeur du torse) et ventre."""
	build = recipe.get("build", (1.0, 1.0))
	if body.base == "male":
		# Les corps de base sont des super-héros : un torse moins large pour tout le monde.
		build = (build[0] * 0.92, build[1] * 0.95)
	torso = np.clip(group_sum(names, weights, ["pelvis", "spine_", "clavicle_"]), 0.0, 1.0)
	legs_top = np.clip(group_sum(names, weights, ["thigh_"]), 0.0, 1.0) * smoothstep(marks.knee_z, marks.hip_z, co[:, 2])
	factor = np.maximum(torso, legs_top * 0.6)
	cy = marks.spine_y(co[:, 2])
	co[:, 0] = co[:, 0] * (1.0 + (build[0] - 1.0) * factor)
	co[:, 1] = cy + (co[:, 1] - cy) * (1.0 + (build[1] - 1.0) * factor)
	# Des membres moins musclés : on rapproche chaque sommet de l'axe de son os.
	for prefix, factor in LIMB_SLIMMING[body.base].items():
		for side in ("l", "r"):
			bone = prefix + side
			if bone not in names:
				continue
			w = weights[:, names.index(bone)]
			a = np.array(body.joint(bone)[:])
			b = np.array(body.joint(LIMB_CHILD[prefix] + side)[:])
			axis = b - a
			t = np.clip(((co - a) @ axis) / float(axis @ axis), 0.0, 1.0)
			closest = a + t[:, None] * axis[None, :]
			co = closest + (co - closest) * (1.0 - (1.0 - factor) * w)[:, None]
	belly = recipe.get("belly", 0.0)
	if belly:
		front = co[:, 1] < cy
		bump = belly * np.exp(-((co[:, 2] - marks.belly_z) / 0.14) ** 2) * np.exp(-(co[:, 0] / 0.17) ** 2)
		co[front, 1] -= bump[front] * torso[front]
	return co


FEATURES = ("head", "neck", "hand", "arm", "foot", "leg")
FEATURE_GROUPS = {
	"head": ["Head"],
	"neck": ["neck_01"],
	"hand": ["hand_", "index_", "middle_", "pinky_", "ring_", "thumb_"],
	"arm": ["upperarm_", "lowerarm_"],
	"foot": ["foot_", "ball_"],
	"leg": ["thigh_", "calf_"],
}


def vertex_features(co, names, weights):
	"""Position et appartenance (tête, cou, main, bras, pied, jambe) de chaque sommet."""
	columns = [co[:, 0], co[:, 1], co[:, 2]] + [group_sum(names, weights, FEATURE_GROUPS[f]) for f in FEATURES]
	return np.stack(columns, axis=1)


def classify(marks, recipe, features, decorate=False):
	"""La zone de chaque point (sommet ou pixel de texture) : skin, jacket, shirt, vest, trousers,
	dress, shoes… Avec decorate, ajoute les détails qui ne sont que peints (revers, rayures, boutons)."""
	count = features.shape[0]
	x, y, z = features[:, 0], features[:, 1], features[:, 2]
	head, neck, hand, arm, foot, leg = (features[:, 3 + i] for i in range(len(FEATURES)))
	ax = np.abs(x)
	outfit = recipe.get("outfit", "suit")
	regions = np.array(["jacket"] * count, dtype=object)
	cy = marks.spine_y(z)
	front = y < cy - 0.01
	# Le torse et les jambes, selon la tenue.
	jacket_hem = marks.hip_z - (0.16 if recipe.get("tails") else 0.11)
	if outfit in ("dress",):
		regions[:] = "dress"
	elif outfit == "skirt_suit":
		regions[:] = "jacket"
		regions[z < marks.hip_z - 0.02] = "dress"
	else:
		regions[:] = "jacket"
		regions[(z < jacket_hem) | ((leg > 0.5) & (z < marks.hip_z - 0.02))] = "trousers"
	# Chemise et gilet dans l'ouverture de la veste (en V sur le devant).
	if outfit in ("suit",):
		v_bottom = marks.chest_z - recipe.get("shirt_v", 0.17 if recipe.get("tails") else 0.12)
		vest_half = np.clip((z - (marks.waist_z - 0.12)) * 0.32 + 0.03, 0.0, 0.11)
		shirt_half = np.clip((z - v_bottom) * 0.42, 0.0, 0.08)
		in_vest = front & (z > marks.waist_z - 0.12) & (z < marks.neck_z) & (ax < vest_half) & (arm < 0.3)
		in_shirt = front & (z > v_bottom) & (z < marks.neck_z + 0.04) & (ax < shirt_half) & (arm < 0.3)
		if decorate:
			# Les revers de la veste, le long de l'ouverture.
			regions[front & (z > marks.waist_z - 0.12) & (z < marks.neck_z) & (ax < vest_half + 0.035) & (arm < 0.3)] = "lapel"
		regions[in_vest] = "vest"
		regions[in_shirt] = "shirt"
		if decorate:
			if recipe.get("vest_stripes"):
				regions[in_vest & ~in_shirt & (np.floor(ax / 0.011) % 2 == 1)] = "stripe"
			buttons = in_vest & ~in_shirt & (ax < 0.007) & (((z - marks.waist_z) % 0.055) < 0.012)
			regions[buttons] = "button"
	if outfit in ("suit", "skirt_suit"):
		# Le col de la chemise, autour du cou.
		collar = (neck > 0.3) & (z < marks.neck_z + 0.045) & (z > marks.neck_z - 0.04) & (head < 0.5)
		regions[collar] = "shirt"
	if outfit == "skirt_suit":
		in_shirt = front & (z > marks.chest_z - 0.06) & (z < marks.neck_z + 0.04) & (ax < np.clip((z - marks.chest_z + 0.06) * 0.5, 0.0, 0.07)) & (arm < 0.3)
		regions[in_shirt] = "shirt"
	if outfit == "uniform":
		collar = (neck > 0.3) & (z < marks.neck_z + 0.05) & (head < 0.5)
		regions[collar] = "jacket"
	# Décolleté des robes.
	neckline = recipe.get("neckline", "high")
	if outfit == "dress":
		if neckline == "bare":
			bare = (z > marks.chest_z + 0.01 - np.where(front, 0.0, -0.03)) & (arm < 0.5) & (hand < 0.5)
			regions[bare | (neck > 0.2)] = "skin"
		elif neckline == "low":
			regions[(z > marks.chest_z + 0.03) & front | (neck > 0.3)] = "skin"
		else:
			regions[(neck > 0.4) & (z > marks.neck_z + 0.03)] = "skin"
	# La tête et le cou.
	regions[(head > 0.5) | ((neck + head > 0.5) & (z > marks.neck_z + 0.045))] = "skin"
	if outfit == "uniform":
		regions[(head > 0.5)] = "skin"
	# Les bras : manches longues, courtes ou bras nus ; gants.
	sleeves = recipe.get("sleeves", "long")
	in_arm = (arm + hand > 0.5) & (ax > marks.shoulder_x - 0.03)
	sleeve_end = {"long": marks.wrist_x - 0.035, "short": (marks.shoulder_x + marks.elbow_x) * 0.5, "none": marks.shoulder_x - 0.05}[sleeves]
	top_region = "dress" if outfit == "dress" else "jacket"
	regions[in_arm & (ax <= sleeve_end)] = top_region
	regions[in_arm & (ax > sleeve_end)] = "skin"
	if outfit in ("suit", "skirt_suit") and sleeves == "long":
		# Un peu de manchette blanche au poignet.
		regions[in_arm & (ax > sleeve_end) & (ax < sleeve_end + 0.025) & (hand < 0.5)] = "shirt"
	gloves = recipe.get("gloves")
	if gloves == "long":
		regions[in_arm & (ax > marks.elbow_x - 0.06)] = "gloves"
	if gloves:
		regions[hand > 0.5] = "gloves"
	elif True:
		regions[(hand > 0.5) & (ax > sleeve_end)] = "skin"
	# Les pieds (et les bottes).
	shoe_top = marks.ankle_z + (0.30 if recipe.get("boots") else 0.04)
	regions[((foot > 0.4) | (z < marks.ankle_z + 0.02)) | ((leg > 0.5) & (z < shoe_top))] = "shoes"
	# Sous la jupe, les jambes prennent la couleur de la robe (si elles la traversent en marchant,
	# ça ne se voit pas) ; sous l'ourlet, ce sont des bas.
	if outfit in ("dress", "skirt_suit"):
		hem_z = marks.ankle_z + recipe.get("hem", 0.0) * (marks.waist_z - marks.ankle_z)
		legs = (leg > 0.3) & (z < marks.hip_z) & (regions != "shoes")
		regions[legs & (z >= hem_z + 0.06)] = "dress"
		regions[legs & (z < hem_z + 0.06)] = "stockings"
	if recipe.get("belt") or "belt" in recipe.get("colors", {}):
		regions[(np.abs(z - (marks.waist_z - 0.06)) < 0.025) & (arm < 0.3) & (hand < 0.3) & (regions == "jacket")] = "belt"
	if outfit == "uniform" and "trim" in recipe.get("colors", {}):
		regions[in_arm & (np.abs(ax - (sleeve_end - 0.04)) < 0.02) & (regions == "jacket")] = "trim"
		regions[front & (ax < 0.012) & (z > jacket_hem) & (z < marks.neck_z) & (arm < 0.3)] = "trim"
	if decorate and outfit == "uniform":
		# Une rangée de boutons sur le devant.
		buttons = front & (ax < 0.008) & (z > jacket_hem + 0.02) & (z < marks.neck_z - 0.02) & (((z - jacket_hem) % 0.07) < 0.014) & (arm < 0.3)
		regions[buttons] = "button"
	if decorate and outfit in ("suit", "skirt_suit", "uniform"):
		# Les poches de la veste (deux traits sous la taille).
		pocket = front & (np.abs(z - (marks.waist_z - 0.06)) < 0.006) & (ax > 0.06) & (ax < 0.13) & (regions == "jacket")
		regions[pocket] = "seam"
	return regions


def loosen_clothes(body, marks, recipe, co, regions, features):
	"""Des vêtements d'époque, pas des combinaisons : pantalons droits (les jambes du pantalon ne
	descendent pas sous un rayon minimum) et vestes d'homme qui ne marquent pas la taille."""
	co = co.copy()
	arm, head, neck, leg = features[:, 6], features[:, 3], features[:, 4], features[:, 8]
	trousers = np.isin(regions, ["trousers", "shoes"]) & (leg > 0.3) & (co[:, 2] > marks.ankle_z + 0.03)
	if body.base == "female":
		radii = (0.056, 0.062, 0.082)
	else:
		radii = (0.062, 0.068, 0.088)
	for sign in (1.0, -1.0):
		side = "l" if sign == marks.left_sign else "r"
		hip = np.array(body.joint("thigh_" + side)[:])
		knee = np.array(body.joint("calf_" + side)[:])
		ankle = np.array(body.joint("foot_" + side)[:])
		selected = trousers & (np.sign(co[:, 0]) == sign)
		points = co[selected]
		best = None
		for a, b in ((hip, knee), (knee, ankle)):
			axis = b - a
			t = np.clip(((points - a) @ axis) / float(axis @ axis), 0.0, 1.0)
			closest = a + t[:, None] * axis[None, :]
			distance = np.linalg.norm(points - closest, axis=1)
			if best is None:
				best = (closest, distance)
			else:
				better = distance < best[1]
				best = (np.where(better[:, None], closest, best[0]), np.where(better, distance, best[1]))
		closest, distance = best
		r_min = np.interp(points[:, 2], [marks.ankle_z, marks.knee_z, marks.hip_z], radii)
		# Les bas des jambes s'élargissent ; le haut de la cuisse reste près du corps (entrejambe).
		r_min *= np.clip((marks.hip_z - points[:, 2]) / 0.12, 0.0, 1.0) * 0.25 + 0.75
		grow = np.maximum(r_min / np.maximum(distance, 1e-4), 1.0)
		blend = np.clip(leg[selected], 0.0, 1.0)
		factor = 1.0 + (grow - 1.0) * blend
		co[selected] = closest + (points - closest) * factor[:, None]
	if body.base == "male" and recipe.get("outfit") in ("suit", "uniform"):
		torso = (arm < 0.3) & (head + neck < 0.3)
		chest = co[torso & (np.abs(co[:, 2] - marks.chest_z) < 0.02)]
		if len(chest):
			half_width = float(np.abs(chest[:, 0]).max()) * 0.9
			front, back = float(chest[:, 1].min()), float(chest[:, 1].max())
			center = (front + back) * 0.5
			half_depth = (back - front) * 0.5 * 0.95
			jacket = torso & np.isin(regions, ["jacket", "vest", "shirt"]) & (co[:, 2] < marks.chest_z) & (co[:, 2] > marks.hip_z - 0.12)
			points = co[jacket]
			rho = np.sqrt((points[:, 0] / half_width) ** 2 + ((points[:, 1] - center) / half_depth) ** 2)
			blend = smoothstep(marks.hip_z - 0.12, marks.waist_z - 0.04, points[:, 2]) * (1.0 - smoothstep(marks.chest_z - 0.08, marks.chest_z, points[:, 2]))
			# Seuls les points de la surface du torse sont poussés (pas ceux du bas du bassin, près
			# de l'axe), et jamais de plus d'un quart.
			target = np.where(rho > 0.55, np.minimum(1.0 / np.maximum(rho, 1e-3), 1.25), 1.0)
			grow = 1.0 + (np.maximum(target, 1.0) - 1.0) * blend
			points[:, 0] *= grow
			points[:, 1] = center + (points[:, 1] - center) * grow
			co[jacket] = points
	return co


def adjacency(mesh):
	count = len(mesh.vertices)
	edges = np.empty(len(mesh.edges) * 2, dtype=np.int64)
	mesh.edges.foreach_get("vertices", edges)
	edges = edges.reshape(-1, 2)
	return count, edges


def taubin(co, edges, mask, iterations=10, lam=0.5, mu=-0.53):
	"""Lisse les sommets choisis sans faire fondre le volume (lissage de Taubin)."""
	count = co.shape[0]
	degree = np.bincount(edges.ravel(), minlength=count).astype(np.float64)
	degree[degree == 0] = 1.0
	for _ in range(iterations):
		for factor in (lam, mu):
			sums = np.zeros_like(co)
			np.add.at(sums, edges[:, 0], co[edges[:, 1]])
			np.add.at(sums, edges[:, 1], co[edges[:, 0]])
			delta = sums / degree[:, None] - co
			co[mask] += factor * delta[mask]
	return co


def recompute_normals(obj):
	obj.data.update()
	count = len(obj.data.vertices)
	normals = np.empty(count * 3, dtype=np.float64)
	obj.data.vertices.foreach_get("normal", normals)
	return normals.reshape(-1, 3)


# --- Pièces ajoutées ----------------------------------------------------------------------------

def new_mesh_object(name, verts, faces, body):
	mesh = bpy.data.meshes.new(name)
	mesh.from_pydata([tuple(v) for v in verts], [], faces)
	mesh.update()
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	obj.parent = body.arm
	return obj


def weight_rigid(obj, body, bone):
	group = obj.vertex_groups.new(name=bone)
	group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")


def weight_skirt(obj, body, marks, leg_share=0.55):
	"""Une jupe suit le bassin en haut et, de plus en plus, les cuisses vers le bas."""
	groups = {name: obj.vertex_groups.new(name=name) for name in ("pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r")}
	for v in obj.data.vertices:
		depth = float(np.clip((marks.hip_z - v.co.z) / max(marks.hip_z - marks.ankle_z, 0.1), 0.0, 1.0))
		share = leg_share * depth
		side = float(np.clip(0.5 + v.co.x * marks.left_sign / 0.16, 0.0, 1.0))
		calf = share * float(np.clip((marks.knee_z - v.co.z) / 0.3, 0.0, 0.5))
		thigh = share - calf
		groups["pelvis"].add([v.index], 1.0 - share, "REPLACE")
		for suffix, part in (("l", side), ("r", 1.0 - side)):
			if part * thigh > 0.001:
				groups["thigh_" + suffix].add([v.index], part * thigh, "REPLACE")
			if part * calf > 0.001:
				groups["calf_" + suffix].add([v.index], part * calf, "REPLACE")


def body_sections(co, marks, z_levels, inside):
	"""Pour chaque hauteur : le demi-largeur et la demi-profondeur du corps (sans les bras)."""
	result = []
	for z in z_levels:
		sl = co[(np.abs(co[:, 2] - z) < 0.025) & inside]
		if len(sl) == 0:
			result.append((0.1, 0.08, marks.spine_y(z)))
			continue
		cy = float(marks.spine_y(z))
		result.append((float(np.abs(sl[:, 0]).max()), float(np.abs(sl[:, 1] - cy).max()), cy))
	return result


def radial_profile(co, z, cy, mask, segments=48, band=0.03):
	"""Le rayon du corps autour de l'axe (0, cy), à la hauteur z, dans chaque direction (48 secteurs ;
	le secteur 0 est le devant, puis on tourne vers +x)."""
	sl = co[(np.abs(co[:, 2] - z) < band) & mask]
	radii = np.zeros(segments)
	if len(sl):
		dx, dy = sl[:, 0], sl[:, 1] - cy
		angles = np.arctan2(dx, -dy) % (2.0 * math.pi)
		bins = (angles / (2.0 * math.pi) * segments).astype(int) % segments
		np.maximum.at(radii, bins, np.hypot(dx, dy))
	if radii.max() <= 0.0:
		radii[:] = 0.12
	index = np.arange(segments)
	filled = radii > 0.0
	radii = np.interp(index, index[filled], radii[filled], period=segments)
	return np.maximum(radii, np.maximum(np.roll(radii, 1), np.roll(radii, -1)) * 0.97)


def sample_profile(radii, angle):
	segments = len(radii)
	return float(np.interp((angle % (2.0 * math.pi)) / (2.0 * math.pi) * segments, np.arange(segments), radii, period=segments))


def hanging_profiles(co, marks, top, bottom, rings, margin, flare=0.012):
	"""Les profils d'un vêtement qui pend (jupe, tablier, basques) : il suit le corps jusqu'aux
	hanches, puis ne se resserre plus et s'évase un peu."""
	mask = np.ones(len(co), dtype=bool)
	result = []
	previous = None
	for z in np.linspace(top, bottom, rings):
		cy = float(marks.spine_y(z))
		radii = radial_profile(co, z, cy, mask) + margin
		if previous is not None and z < marks.hip_z:
			radii = np.maximum(radii, previous) * (1.0 + flare)
		previous = radii
		result.append((float(z), cy, radii))
	return result


def lathe(name, body, profiles, angles, closed):
	"""Une surface autour du corps : un anneau par profil, un sommet par angle."""
	verts, faces = [], []
	count = len(angles)
	for z, cy, radii in profiles:
		for t in angles:
			r = sample_profile(radii, t)
			verts.append((math.sin(t) * r, cy - math.cos(t) * r, z))
	steps = count if closed else count - 1
	for ring in range(len(profiles) - 1):
		for i in range(steps):
			a = ring * count + i
			b = ring * count + (i + 1) % count
			faces.append((a, a + count, b + count, b))
	obj = new_mesh_object(name, verts, faces, body)
	obj.data.shade_smooth()
	return obj


def solidify(obj, thickness):
	modifier = obj.modifiers.new("Solidify", "SOLIDIFY")
	modifier.thickness = thickness
	modifier.offset = 1.0
	set_active(obj)
	bpy.ops.object.modifier_apply(modifier="Solidify")


def add_skirt(body, marks, co, recipe, kind="skirt"):
	hem = recipe.get("hem", 0.0)
	top = marks.waist_z - 0.03
	bottom = marks.ankle_z + hem * (marks.waist_z - marks.ankle_z) + 0.02
	margin = 0.024
	if kind == "apron_long":
		bottom += 0.06
		margin = 0.036
	elif kind == "apron_short":
		bottom = (marks.knee_z + marks.hip_z) * 0.5 - 0.05
		margin = 0.036
	profiles = hanging_profiles(co, marks, top, bottom, 22, margin)
	if kind == "skirt":
		angles = [2.0 * math.pi * i / 32 for i in range(32)]
		obj = lathe("Skirt", body, profiles, angles, True)
		solidify(obj, 0.004)
	else:
		# Un tablier : seulement le devant.
		angles = list(np.linspace(-1.1, 1.1, 11))
		obj = lathe("Apron", body, profiles, angles, False)
		solidify(obj, 0.005)
	weight_skirt(obj, body, marks)
	return obj


def add_tails(body, marks, co):
	"""Les basques d'un habit : deux pans dans le dos, de la taille aux genoux, qui s'affinent."""
	top, bottom = marks.waist_z - 0.05, marks.knee_z + 0.02
	profiles = hanging_profiles(co, marks, top, bottom, 8, 0.03, flare=0.0)
	verts, faces = [], []
	columns = 5
	for side in (-1.0, 1.0):
		base = len(verts)
		for ring, (z, cy, radii) in enumerate(profiles):
			depth = ring / (len(profiles) - 1)
			width = 0.85 - 0.45 * depth
			for i in range(columns):
				t = math.pi + side * (0.05 + width * i / (columns - 1))
				r = sample_profile(radii, t)
				verts.append((math.sin(t) * r, cy - math.cos(t) * r, z))
		for ring in range(len(profiles) - 1):
			for i in range(columns - 1):
				a = base + ring * columns + i
				quad = (a, a + 1, a + columns + 1, a + columns)
				faces.append(quad if side > 0 else tuple(reversed(quad)))
	obj = new_mesh_object("Tails", verts, faces, body)
	obj.data.shade_smooth()
	solidify(obj, 0.008)
	weight_skirt(obj, body, marks, leg_share=0.35)
	return obj


def add_box(name, body, size, center, bone, rotation=(0, 0, 0)):
	bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0))
	obj = bpy.context.object
	obj.name = name
	obj.scale = size
	obj.rotation_euler = rotation
	obj.location = center
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	obj.parent = body.arm
	weight_rigid(obj, body, bone)
	return obj


def add_cylinder(name, body, radius, depth, center, bone, rotation=(0, 0, 0), vertices=16, radius2=None, scale=(1, 1, 1)):
	if radius2 is None:
		bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=(0, 0, 0))
	else:
		bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius2, depth=depth, location=(0, 0, 0))
	obj = bpy.context.object
	obj.name = name
	obj.scale = scale
	obj.rotation_euler = rotation
	obj.location = center
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	obj.parent = body.arm
	weight_rigid(obj, body, bone)
	return obj


def add_sphere(name, body, radius, center, bone, scale=(1, 1, 1), segments=16, rings=10, rotation=(0, 0, 0)):
	bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=(0, 0, 0))
	obj = bpy.context.object
	obj.name = name
	obj.scale = scale
	obj.rotation_euler = rotation
	obj.location = center
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	obj.parent = body.arm
	weight_rigid(obj, body, bone)
	return obj


def add_torus(name, body, major, minor, center, bone, rotation=(0, 0, 0), scale=(1, 1, 1)):
	bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=20, minor_segments=6, location=(0, 0, 0))
	obj = bpy.context.object
	obj.name = name
	obj.scale = scale
	obj.rotation_euler = rotation
	obj.location = center
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	obj.parent = body.arm
	weight_rigid(obj, body, bone)
	return obj


def assign_material(obj, material):
	obj.data.materials.clear()
	obj.data.materials.append(material)
	# Lisse, sauf les arêtes vives (bord d'une visière, fond d'un chapeau).
	if obj.type == "MESH" and obj.name.split(".")[0] not in ("Body",):
		obj.data.shade_smooth()
		obj.data.set_sharp_from_angle(angle=math.radians(50))


def add_head_pieces(body, marks, recipe, materials):
	pieces = []
	front = marks.face_front_y
	top = marks.top_z
	half = marks.head_half_width
	mid_y = (marks.face_front_y + marks.head_back_y) * 0.5
	if recipe.get("mustache"):
		thin = recipe.get("mustache_style") == "thin"
		m = add_sphere("Mustache", body, 0.028, (0.0, marks.nose.y + 0.016, marks.nose.z - 0.02), "Head",
			scale=(1.2 if not thin else 1.05, 0.3, 0.2 if not thin else 0.1))
		assign_material(m, materials["mustache"])
		pieces.append(m)
	if recipe.get("glasses") == "round":
		for side in (-1.0, 1.0):
			g = add_torus("Glasses", body, 0.018, 0.0022, (side * marks.eye_x, marks.eye_y - 0.012, marks.eyes_z), "Head", rotation=(math.pi / 2, 0, 0))
			assign_material(g, materials["metal"])
			pieces.append(g)
		bridge = add_box("GlassesBridge", body, (0.03, 0.003, 0.003), (0.0, marks.eye_y - 0.012, marks.eyes_z + 0.004), "Head")
		assign_material(bridge, materials["metal"])
		pieces.append(bridge)
		for side in (-1.0, 1.0):
			arm = add_box("GlassesArm", body, (0.003, 0.09, 0.003), (side * (marks.eye_x + 0.02), marks.eye_y + 0.035, marks.eyes_z + 0.004), "Head")
			assign_material(arm, materials["metal"])
			pieces.append(arm)
	elif recipe.get("glasses") == "monocle":
		side = -marks.left_sign
		g = add_torus("Monocle", body, 0.02, 0.0028, (side * marks.eye_x, marks.eye_y - 0.01, marks.eyes_z), "Head", rotation=(math.pi / 2, 0, 0))
		assign_material(g, materials["gold"])
		pieces.append(g)
	elif recipe.get("glasses") == "goggles":
		for side in (-1.0, 1.0):
			g = add_torus("Goggles", body, 0.022, 0.007, (side * marks.eye_x, front + 0.03, top - 0.045), "Head", rotation=(math.pi / 2 - 0.5, 0, 0))
			assign_material(g, materials["leather"])
			pieces.append(g)
		strap = add_torus("GogglesStrap", body, half + 0.006, 0.006, (0.0, mid_y, top - 0.05), "Head", scale=(1.0, 1.2, 1.0))
		assign_material(strap, materials["leather"])
		pieces.append(strap)
	hat = recipe.get("hat")
	hat_mat = materials.get("hat")
	if hat == "beret":
		h = add_sphere("Beret", body, half + 0.025, (-marks.left_sign * 0.015, mid_y + 0.005, top - 0.025), "Head", scale=(1.0, 1.05, 0.32), rotation=(0.0, 0.2 * marks.left_sign, 0.0))
		pieces.append(h)
	elif hat == "cap":
		h = add_sphere("Cap", body, half + 0.018, (0.0, mid_y + 0.008, top - 0.03), "Head", scale=(1.0, 1.08, 0.48))
		visor = add_cylinder("CapVisor", body, 0.075, 0.008, (0.0, front + 0.01, top - 0.055), "Head", scale=(1.0, 0.75, 1.0), rotation=(-0.12, 0, 0))
		pieces += [h, visor]
	elif hat in ("chauffeur", "kepi"):
		# Posée au niveau du front (là où la tête est la plus large), pas sur le sommet du crâne.
		radius = half + 0.012
		base = top - 0.075
		height = 0.075 if hat == "chauffeur" else 0.11
		h = add_cylinder("CapBand", body, radius, height, (0.0, mid_y + 0.008, base + height * 0.5), "Head",
			radius2=radius * (1.04 if hat == "chauffeur" else 0.9), scale=(1.0, 1.1, 1.0), vertices=20)
		crown_radius = radius + (0.03 if hat == "chauffeur" else -0.008)
		crown = add_cylinder("CapCrown", body, crown_radius, 0.022, (0.0, mid_y + 0.008, base + height), "Head", scale=(1.0, 1.12, 1.0), vertices=20)
		visor = add_cylinder("CapVisor", body, 0.075, 0.008, (0.0, front + 0.012, base + 0.004), "Head", scale=(1.0, 0.65, 1.0), rotation=(-0.2, 0, 0))
		assign_material(visor, materials["visor"])
		pieces += [h, crown, visor]
		band = add_cylinder("CapBand2", body, radius + 0.002, 0.028, (0.0, mid_y + 0.008, base + 0.014), "Head", scale=(1.0, 1.1, 1.0), vertices=20)
		assign_material(band, materials["visor"])
		pieces.append(band)
	elif hat == "toque":
		h = add_cylinder("Toque", body, half + 0.018, 0.17, (0.0, mid_y + 0.005, top - 0.06 + 0.085), "Head", radius2=half + 0.05, scale=(1.0, 1.1, 1.0), vertices=20)
		pieces.append(h)
	elif hat == "maid":
		h = add_box("MaidCap", body, (half * 1.8, 0.05, 0.035), (0.0, mid_y - 0.025, top - 0.02), "Head", rotation=(-0.6, 0, 0))
		pieces.append(h)
	for piece in pieces:
		if not piece.data.materials and hat_mat is not None:
			assign_material(piece, hat_mat)
	return pieces


def add_necklace(body, marks, co):
	"""Un rang de perles : une courbe qui fait le tour du cou, posée sur la peau, plus basse devant."""
	mask = np.abs(co[:, 0]) < marks.shoulder_x - 0.05
	points = []
	for i in range(32):
		t = 2.0 * math.pi * i / 32
		z = marks.neck_z + 0.015 - 0.055 * (1.0 + math.cos(t)) * 0.5
		cy = float(marks.spine_y(z))
		r = sample_profile(radial_profile(co, z, cy, mask, band=0.012), t) + 0.006
		points.append((math.sin(t) * r, cy - math.cos(t) * r, z))
	curve = bpy.data.curves.new("Pearls", "CURVE")
	curve.dimensions = "3D"
	curve.bevel_depth = 0.0065
	curve.bevel_resolution = 1
	spline = curve.splines.new("POLY")
	spline.points.add(len(points) - 1)
	for point, co_point in zip(spline.points, points):
		point.co = (co_point[0], co_point[1], co_point[2], 1.0)
	spline.use_cyclic_u = True
	obj = bpy.data.objects.new("Pearls", curve)
	bpy.context.scene.collection.objects.link(obj)
	set_active(obj)
	bpy.ops.object.convert(target="MESH")
	obj = bpy.context.object
	obj.parent = body.arm
	weight_rigid(obj, body, "spine_03")
	return obj


def front_y_at(co, x, z, half_width=0.015, band=0.02):
	"""Le devant du corps à la position (x, z)."""
	sl = co[(np.abs(co[:, 2] - z) < band) & (np.abs(co[:, 0] - x) < half_width)]
	return float(sl[:, 1].min()) if len(sl) else 0.0


def add_strap(body, points, material, bone):
	"""Une sangle (tube fin) qui passe par les points donnés."""
	curve = bpy.data.curves.new("Strap", "CURVE")
	curve.dimensions = "3D"
	curve.bevel_depth = 0.006
	curve.bevel_resolution = 0
	spline = curve.splines.new("POLY")
	spline.points.add(len(points) - 1)
	for point, p in zip(spline.points, points):
		point.co = (p[0], p[1], p[2], 1.0)
	obj = bpy.data.objects.new("Strap", curve)
	bpy.context.scene.collection.objects.link(obj)
	set_active(obj)
	bpy.ops.object.convert(target="MESH")
	obj = bpy.context.object
	obj.parent = body.arm
	weight_rigid(obj, body, bone)
	assign_material(obj, material)
	return obj


def front_y(co, z, half_width, band=0.02):
	"""Le devant du corps (le y le plus petit) à la hauteur z, près de l'axe."""
	sl = co[(np.abs(co[:, 2] - z) < band) & (np.abs(co[:, 0]) < half_width)]
	return float(sl[:, 1].min()) if len(sl) else 0.0


def add_body_pieces(body, marks, recipe, materials, co):
	pieces = []
	colors = recipe.get("colors", {})
	cy_neck = float(marks.spine_y(marks.neck_z))
	front_neck = marks.neck_front_y
	tie = recipe.get("tie")
	if tie == "bow":
		for side in (-1.0, 1.0):
			b = add_sphere("BowTie", body, 0.022, (side * 0.02, front_neck - 0.01, marks.neck_z + 0.01), "neck_01", scale=(1.0, 0.45, 0.6), segments=8, rings=6)
			assign_material(b, materials["tie"])
			pieces.append(b)
		knot = add_sphere("BowKnot", body, 0.01, (0.0, front_neck - 0.012, marks.neck_z + 0.01), "neck_01", segments=8, rings=6)
		assign_material(knot, materials["tie"])
		pieces.append(knot)
	elif tie == "long":
		# Une bande qui suit le devant de la chemise, du col à la taille, et finit en pointe.
		verts, faces = [], []
		levels = list(np.linspace(marks.neck_z + 0.01, marks.waist_z - 0.03, 8))
		for k, z in enumerate(levels):
			y = front_y(co, z, 0.03) - 0.008
			half = 0.016 + 0.012 * k / (len(levels) - 1)
			verts += [(-half, y, z), (half, y, z)]
		verts.append((0.0, verts[-1][1], levels[-1] - 0.035))
		for k in range(len(levels) - 1):
			a = 2 * k
			faces.append((a, a + 2, a + 3, a + 1))
		last = 2 * (len(levels) - 1)
		faces.append((last, len(verts) - 1, last + 1))
		t = new_mesh_object("Tie", verts, faces, body)
		solidify(t, 0.005)
		upper = t.vertex_groups.new(name="spine_03")
		lower = t.vertex_groups.new(name="spine_02")
		for v in t.data.vertices:
			share = float(np.clip((marks.chest_z - v.co.z) / max(marks.chest_z - marks.waist_z, 0.1), 0.0, 1.0))
			upper.add([v.index], 1.0 - share, "REPLACE")
			if share > 0.001:
				lower.add([v.index], share, "REPLACE")
		assign_material(t, materials["tie"])
		pieces.append(t)
	if recipe.get("pearls"):
		p = add_necklace(body, marks, co)
		assign_material(p, materials["pearl"])
		pieces.append(p)
	if recipe.get("camera"):
		# Un appareil à soufflet porté en bandoulière, sur le ventre.
		x = 0.05 * marks.left_sign
		z = marks.waist_z + 0.02
		y = front_y_at(co, x, z) - 0.05
		cam = add_box("Camera", body, (0.12, 0.09, 0.1), (x, y, z), "spine_02")
		bellows = add_box("CameraBellows", body, (0.08, 0.06, 0.07), (x, y - 0.07, z), "spine_02")
		lens = add_cylinder("CameraLens", body, 0.025, 0.03, (x, y - 0.115, z), "spine_02", rotation=(math.pi / 2, 0, 0))
		assign_material(cam, materials["camera"])
		assign_material(bellows, materials["leather"])
		assign_material(lens, materials["metal"])
		pieces += [cam, bellows, lens]
		# La courroie : de l'épaule opposée à l'appareil, devant et derrière.
		points = []
		for k in range(13):
			s = k / 12.0
			zz = marks.neck_z - 0.01 + (z - marks.neck_z + 0.01) * s
			xx = -marks.left_sign * 0.1 * (1.0 - s) + x * s
			points.append((xx, front_y_at(co, xx, zz) - 0.008, zz))
		pieces.append(add_strap(body, points, materials["leather"], "spine_03"))
	if recipe.get("keys"):
		side = -marks.left_sign
		x = side * 0.15
		z = marks.waist_z - 0.1
		k = add_torus("Keys", body, 0.025, 0.004, (x, front_y_at(co, x, z, 0.03) + 0.02, z), "pelvis", rotation=(0, math.pi / 2, 0))
		assign_material(k, materials["metal"])
		pieces.append(k)
	if recipe.get("rosette") or recipe.get("medals"):
		count = 3 if recipe.get("medals") else 1
		for i in range(count):
			x = marks.left_sign * (0.08 + i * 0.03)
			z = marks.chest_z - 0.01
			r = add_cylinder("Medal", body, 0.012, 0.006, (x, front_y_at(co, x, z) - 0.004, z), "spine_03", rotation=(math.pi / 2, 0, 0), vertices=10)
			assign_material(r, materials["red"] if i == 0 else materials["gold"])
			pieces.append(r)
	if recipe.get("ring"):
		pass  # Trop petite pour être vue de loin : la chevalière reste un objet de l'histoire.
	if recipe.get("vest_stripes"):
		pass  # Le gilet rayé se lit déjà par sa couleur jaune.
	return pieces


def add_hair(body, recipe, materials):
	name = recipe.get("hair")
	if not name:
		return []
	objects = import_gltf(os.path.join(SRC, "hair", name + ".gltf"))
	meshes = [o for o in objects if o.type == "MESH"]
	for obj in objects:
		if obj.type != "MESH":
			bpy.data.objects.remove(obj, do_unlink=True)
	result = []
	for mesh in meshes:
		world = mesh.matrix_world.copy()
		mesh.parent = body.arm
		mesh.matrix_world = world
		set_active(mesh)
		bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
		for modifier in list(mesh.modifiers):
			mesh.modifiers.remove(modifier)
		if "Head" not in mesh.vertex_groups:
			weight_rigid(mesh, body, "Head")
		assign_material(mesh, materials["hair"])
		result.append(mesh)
	return result


def rasterize_features(obj, features, size):
	"""Pour chaque pixel de la texture couvert par le maillage : les caractéristiques (position,
	appartenance aux os) interpolées depuis les sommets du triangle qui le couvre."""
	mesh = obj.data
	uv_layer = mesh.uv_layers.active
	loops = len(mesh.loops)
	uvs = np.empty(loops * 2, dtype=np.float64)
	uv_layer.data.foreach_get("uv", uvs)
	uvs = uvs.reshape(-1, 2) * size
	mesh.calc_loop_triangles()
	count = len(mesh.loop_triangles)
	tri_loops = np.empty(count * 3, dtype=np.int64)
	mesh.loop_triangles.foreach_get("loops", tri_loops)
	tri_verts = np.empty(count * 3, dtype=np.int64)
	mesh.loop_triangles.foreach_get("vertices", tri_verts)
	tri_loops = tri_loops.reshape(-1, 3)
	tri_verts = tri_verts.reshape(-1, 3)
	out = np.zeros((size, size, features.shape[1]), dtype=np.float32)
	covered = np.zeros((size, size), dtype=bool)
	for k in range(count):
		a, b, c = uvs[tri_loops[k]]
		lo_x = max(int(math.floor(min(a[0], b[0], c[0]))), 0)
		lo_y = max(int(math.floor(min(a[1], b[1], c[1]))), 0)
		hi_x = min(int(math.ceil(max(a[0], b[0], c[0]))), size - 1)
		hi_y = min(int(math.ceil(max(a[1], b[1], c[1]))), size - 1)
		if hi_x < lo_x or hi_y < lo_y:
			continue
		denominator = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
		if abs(denominator) < 1e-12:
			continue
		ys, xs = np.mgrid[lo_y:hi_y + 1, lo_x:hi_x + 1]
		px = xs + 0.5
		py = ys + 0.5
		l1 = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (py - c[1])) / denominator
		l2 = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (py - c[1])) / denominator
		l3 = 1.0 - l1 - l2
		inside = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
		if not inside.any():
			continue
		fa, fb, fc = features[tri_verts[k]]
		values = l1[..., None] * fa + l2[..., None] * fb + l3[..., None] * fc
		block = out[lo_y:hi_y + 1, lo_x:hi_x + 1]
		block[inside] = values[inside]
		covered[lo_y:hi_y + 1, lo_x:hi_x + 1] |= inside
	return out, covered


def paint_outfit(obj, features, marks, recipe, image, region_colors):
	"""Peint la tenue dans la texture de peau : chaque pixel prend la couleur de sa zone, calculée
	à sa position exacte (les bords sont nets, sans les marches des triangles)."""
	size = image.size[0]
	pixel_features, covered = rasterize_features(obj, features, size)
	flat = pixel_features[covered]
	regions = classify(marks, recipe, flat.astype(np.float64), decorate=True)
	pixels = np.empty(size * size * 4, dtype=np.float32)
	image.pixels.foreach_get(pixels)
	pixels = pixels.reshape(size, size, 4)
	colors = pixels[covered]
	for region, color in region_colors.items():
		selected = regions == region
		if selected.any():
			colors[selected, :3] = color[:3]
	pixels[covered] = colors
	# On déborde de quelques pixels autour de chaque morceau (sinon la peau du fond de la
	# texture se verrait en filets le long des coutures).
	painted = covered.copy()
	for _ in range(4):
		grown = pixels.copy()
		total = np.zeros((size, size, 3), dtype=np.float32)
		hits = np.zeros((size, size), dtype=np.float32)
		for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			shifted_mask = np.roll(np.roll(painted, dy, axis=0), dx, axis=1)
			shifted = np.roll(np.roll(pixels[:, :, :3], dy, axis=0), dx, axis=1)
			total += shifted * shifted_mask[:, :, None]
			hits += shifted_mask
		new = (~painted) & (hits > 0)
		grown[new, :3] = total[new] / hits[new][:, None]
		pixels = grown
		painted |= new
	image.pixels.foreach_set(pixels.ravel())
	image.update()


def paint_lips(obj, co, marks, image, color):
	"""Peint les lèvres dans la texture de peau : chaque triangle près de la bouche est dessiné
	dans l'espace des UV avec un poids qui décroît en ellipse autour de la bouche."""
	mesh = obj.data
	uv_layer = mesh.uv_layers.active
	if uv_layer is None:
		return
	d = co - np.array(marks.mouth[:])
	weight = np.clip(1.0 - ((d[:, 0] / 0.025) ** 2 + (d[:, 2] / 0.011) ** 2), 0.0, 1.0)
	weight[d[:, 1] > 0.015] = 0.0
	size = image.size[0]
	mask = np.zeros((size, size), dtype=np.float32)
	mesh.calc_loop_triangles()
	for tri in mesh.loop_triangles:
		w = weight[list(tri.vertices)]
		if w.max() <= 0.0:
			continue
		uv = np.array([uv_layer.data[i].uv[:] for i in tri.loops]) * size
		lo = np.maximum(np.floor(uv.min(axis=0)).astype(int), 0)
		hi = np.minimum(np.ceil(uv.max(axis=0)).astype(int), size - 1)
		if (hi < lo).any():
			continue
		ys, xs = np.mgrid[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
		p = np.stack([xs + 0.5, ys + 0.5], axis=-1)
		a, b, c = uv
		denominator = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
		if abs(denominator) < 1e-9:
			continue
		l1 = ((b[1] - c[1]) * (p[..., 0] - c[0]) + (c[0] - b[0]) * (p[..., 1] - c[1])) / denominator
		l2 = ((c[1] - a[1]) * (p[..., 0] - c[0]) + (a[0] - c[0]) * (p[..., 1] - c[1])) / denominator
		l3 = 1.0 - l1 - l2
		inside = (l1 >= -0.01) & (l2 >= -0.01) & (l3 >= -0.01)
		value = np.clip(l1 * w[0] + l2 * w[1] + l3 * w[2], 0.0, 1.0)
		region = mask[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
		np.maximum(region, np.where(inside, value, 0.0), out=region)
	strength = np.clip(mask * 2.5, 0.0, 1.0)[:, :, None] * 0.9
	pixels = np.empty(size * size * 4, dtype=np.float32)
	image.pixels.foreach_get(pixels)
	pixels = pixels.reshape(size, size, 4)
	lum = pixels[:, :, :3].mean(axis=2, keepdims=True)
	tinted = np.clip(np.array(color[:3], dtype=np.float32) * (0.75 + 0.5 * lum), 0.0, 1.0)
	pixels[:, :, :3] = pixels[:, :, :3] * (1.0 - strength) + tinted * strength
	image.pixels.foreach_set(pixels.ravel())
	image.update()


def shade(color, amount, target=(0.5, 0.5, 0.5)):
	"""Rapproche une couleur d'une autre (gris moyen par défaut)."""
	return tuple(c * (1.0 - amount) + t * amount for c, t in zip(color[:3], target)) + (1.0,)


def outfit_colors(recipe):
	"""La couleur (sRGB) de chaque zone peinte de la tenue."""
	colors = recipe.get("colors", {})
	jacket = raw(colors.get("jacket", BLACK))
	vest = raw(colors.get("vest", colors.get("jacket", BLACK)))
	result = {
		"jacket": jacket,
		"lapel": shade(jacket, 0.12),
		"seam": shade(jacket, 0.35, (0.0, 0.0, 0.0)),
		"shirt": raw(colors.get("shirt", WHITE)),
		"vest": vest,
		"stripe": raw("#2a2418"),
		"button": raw("#c9a64a") if ("trim" in colors or recipe.get("vest_stripes")) else shade(vest, 0.45, (0.1, 0.1, 0.1)),
		"trousers": raw(colors.get("trousers", BLACK)),
		"shoes": raw(colors.get("shoes", BLACK)),
		"gloves": raw(colors.get("gloves", WHITE)),
		"dress": raw(colors.get("dress", "#555555")),
		"trim": raw(colors.get("trim", "#c9a64a")),
		"belt": raw(colors.get("belt", "#3a2416")),
		"stockings": raw(recipe.get("stockings", "#c9a088")),
	}
	return result


def build_character(character_id, recipe, rest, preview_dir=None):
	clear_scene()
	body = Body(recipe["base"])
	align_skeleton(body, rest)
	marks = Landmarks(body)
	colors = recipe.get("colors", {})
	gloss = recipe.get("gloss", {})
	tone = SKIN_TONES[recipe.get("skin", "light")]
	skin_image = recolored_image("Skin_" + character_id, body.skin_texture, flat=raw(tone), amount=0.85, size=1024)
	hair_image = recolored_image("Hair_" + character_id, body.hair_texture, flat=raw(recipe.get("hair_color", "#3a2a1c")), amount=0.9, size=512)
	brow_image = recolored_image("Brows_" + character_id, body.hair_texture, flat=raw(recipe.get("brows", recipe.get("hair_color", "#3a2a1c"))), amount=0.9, size=256)
	materials = {
		"skin": make_material("Skin", srgb(tone), 0.7, image=skin_image),
		"stockings": make_material("Stockings", srgb(recipe.get("stockings", "#c9a088")), 0.6),
		"hair": make_material("Hair", srgb(recipe.get("hair_color", "#3a2a1c")), 0.6, image=hair_image),
		"brows": make_material("Brows", srgb(recipe.get("brows", recipe.get("hair_color", "#3a2a1c"))), 0.8, image=brow_image),
		"mustache": make_material("Mustache", srgb(recipe.get("mustache", recipe.get("beard", "#3a2a1c"))), 0.8),
		"jacket": make_material("Jacket", srgb(colors.get("jacket", BLACK)), 0.75),
		"shirt": make_material("Shirt", srgb(colors.get("shirt", WHITE)), 0.8),
		"vest": make_material("Vest", srgb(colors.get("vest", colors.get("jacket", BLACK))), 0.7),
		"trousers": make_material("Trousers", srgb(colors.get("trousers", BLACK)), 0.8),
		"shoes": make_material("Shoes", srgb(colors.get("shoes", BLACK)), 0.25),
		"gloves": make_material("Gloves", srgb(colors.get("gloves", WHITE)), 0.7),
		"dress": make_material("Dress", srgb(colors.get("dress", "#555555")), 0.8 - gloss.get("dress", 0.0)),
		"apron": make_material("Apron", srgb(colors.get("apron", WHITE)), 0.8),
		"tie": make_material("Tie", srgb(colors.get("tie", BLACK)), 0.6),
		"trim": make_material("Trim", srgb(colors.get("trim", "#c9a64a")), 0.35, 0.6),
		"belt": make_material("Belt", srgb(colors.get("belt", "#3a2416")), 0.4),
		"hat": make_material("Hat", srgb(recipe.get("hat_color", BLACK)), 0.75),
		"visor": make_material("Visor", srgb("#141416"), 0.3),
		"metal": make_material("Metal", srgb("#8a8a8a"), 0.25, 0.8),
		"gold": make_material("Gold", srgb("#c9a64a"), 0.25, 0.9),
		"pearl": make_material("Pearl", srgb("#f2efe6"), 0.2),
		"leather": make_material("Leather", srgb("#4a3020"), 0.45),
		"camera": make_material("CameraBody", srgb("#1c1c1e"), 0.35),
		"red": make_material("Rosette", srgb("#b01a22"), 0.5),
		"lips": make_material("Lips", srgb(recipe.get("lips", "#9a4a4a")), 0.4),
	}
	# --- Le corps : carrure, zones de vêtements, lissage, épaisseur.
	obj = body.body
	co, normals, names, weights = vertex_data(obj)
	co = reshape_body(body, marks, recipe, co, names, weights)
	obj.data.vertices.foreach_set("co", co.ravel())
	normals = recompute_normals(obj)
	features = vertex_features(co, names, weights)
	regions = classify(marks, recipe, features)
	co = loosen_clothes(body, marks, recipe, co, regions, features)
	_, edges = adjacency(obj.data)
	clothed = np.isin(regions, list(SMOOTHED))
	# Les sommets au bord de la peau ne bougent pas (les coutures restent en place).
	border = np.zeros(len(regions), dtype=bool)
	skin_vertices = ~clothed
	border[edges[skin_vertices[edges[:, 0]], 1]] = True
	border[edges[skin_vertices[edges[:, 1]], 0]] = True
	co = taubin(co, edges, clothed & ~border, iterations=12)
	# Les chaussures : les orteils fondus en un bout arrondi (un lissage qui rétrécit).
	ball_y = body.joint("ball_l").y
	toes = (regions == "shoes") & (co[:, 1] < ball_y + 0.02) & ~border
	co = taubin(co, edges, toes, iterations=30, lam=0.5, mu=-0.2)
	co = taubin(co, edges, (regions == "shoes") & ~border, iterations=10)
	obj.data.vertices.foreach_set("co", co.ravel())
	normals = recompute_normals(obj)
	thickness = np.array([THICKNESS.get(r, 0.0) for r in regions])
	co = co + normals * thickness[:, None]
	obj.data.vertices.foreach_set("co", co.ravel())
	obj.data.update()
	# Le cou (pour le nœud papillon, le col, les perles).
	neck = (group_sum(names, weights, ["neck_01"]) > 0.5) & (co[:, 2] > marks.neck_z - 0.01) & (co[:, 2] < marks.neck_z + 0.05)
	neck_co = co[neck]
	cy_neck = float(marks.spine_y(marks.neck_z))
	marks.neck_front_y = float(neck_co[:, 1].min()) if len(neck_co) else cy_neck - 0.06
	marks.neck_radius = float(np.hypot(neck_co[:, 0], neck_co[:, 1] - cy_neck).max()) if len(neck_co) else 0.06
	# La tenue est peinte dans la texture du corps (une seule matière pour tout le corps).
	paint_outfit(obj, features, marks, recipe, skin_image, outfit_colors(recipe))
	if recipe.get("lips"):
		paint_lips(obj, co, marks, skin_image, raw(recipe["lips"]))
	obj.data.materials.clear()
	obj.data.materials.append(materials["skin"])
	if body.eyes is not None:
		eye_mat = make_material("Eyes", (1, 1, 1, 1), 0.3, image=bpy.data.images.load(os.path.join(SRC, "ubc", "T_Eye_Brown.png"), check_existing=True))
		assign_material(body.eyes, eye_mat)
	if body.brows is not None:
		assign_material(body.brows, materials["brows"])
	# --- Pièces ajoutées.
	pieces = []
	outfit = recipe.get("outfit")
	if outfit in ("dress", "skirt_suit"):
		skirt = add_skirt(body, marks, co, recipe)
		assign_material(skirt, materials["dress"])
		pieces.append(skirt)
	if recipe.get("apron"):
		apron = add_skirt(body, marks, co, recipe, kind="apron_" + recipe["apron"])
		assign_material(apron, materials["apron"])
		pieces.append(apron)
	if recipe.get("tails"):
		tails = add_tails(body, marks, co)
		assign_material(tails, materials["jacket"])
		pieces.append(tails)
	if recipe.get("beard"):
		beard = import_gltf(os.path.join(SRC, "hair", "Hair_Beard.gltf"))
		for b in beard:
			if b.type == "MESH":
				world = b.matrix_world.copy()
				b.parent = body.arm
				b.matrix_world = world
				set_active(b)
				bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
				for modifier in list(b.modifiers):
					b.modifiers.remove(modifier)
				if "Head" not in b.vertex_groups:
					weight_rigid(b, body, "Head")
				assign_material(b, materials["mustache"])
				pieces.append(b)
			else:
				bpy.data.objects.remove(b, do_unlink=True)
	pieces += add_hair(body, recipe, materials)
	pieces += add_head_pieces(body, marks, recipe, materials)
	pieces += add_body_pieces(body, marks, recipe, materials, co)
	# --- Tout en un seul maillage, déformé par le squelette.
	meshes = [obj] + [m for m in (body.eyes, body.brows) if m is not None] + pieces
	for mesh in meshes:
		for modifier in list(mesh.modifiers):
			mesh.modifiers.remove(modifier)
	set_active(obj)
	for mesh in meshes:
		mesh.select_set(True)
	bpy.ops.object.join()
	obj.name = "Body"
	obj.data.name = "Body"
	modifier = obj.modifiers.new("Armature", "ARMATURE")
	modifier.object = body.arm
	obj.parent = body.arm
	# Moins de triangles si besoin (budget : 20 000).
	triangles = sum(len(p.vertices) - 2 for p in obj.data.polygons)
	if triangles > 19000:
		decimate = obj.modifiers.new("Decimate", "DECIMATE")
		decimate.ratio = 18500.0 / triangles
		bpy.ops.object.modifier_move_to_index(modifier="Decimate", index=0)
		bpy.ops.object.modifier_apply(modifier="Decimate")
		triangles = sum(len(p.vertices) - 2 for p in obj.data.polygons)
	# Taille : l'échelle de l'armature (les animations restent justes).
	scale = recipe.get("height", 1.8) / max(marks.top_z, 0.5)
	body.arm.scale = (scale, scale, scale)
	# Dans Godot, le devant d'un personnage regarde -Z : on le retourne (le modèle regarde -Y dans
	# Blender, c'est-à-dire +Z une fois exporté).
	body.arm.rotation_mode = "XYZ"
	body.arm.rotation_euler = (0.0, 0.0, math.pi)
	body.arm.name = "Armature"
	body.arm.data.name = "Armature"
	out = os.path.join(OUT, character_id, character_id + ".glb")
	os.makedirs(os.path.dirname(out), exist_ok=True)
	set_active(body.arm)
	obj.select_set(True)
	bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_animations=False, export_skins=True,
		export_yup=True, export_image_format="JPEG", export_jpeg_quality=85)
	print("PERSONNAGE %s : %d triangles, %.2f m -> %s" % (character_id, triangles, recipe.get("height", 1.8), out))
	if preview_dir:
		render_preview(character_id, body.arm, preview_dir, recipe.get("height", 1.8))


def render_preview(character_id, arm, folder, height):
	"""Une planche : face, profil, dos et gros plan du visage, côte à côte."""
	arm.rotation_euler = (0.0, 0.0, 0.0)  # Vu de face dans Blender (il regarde -Y).
	scene = bpy.context.scene
	scene.render.engine = "BLENDER_WORKBENCH"
	scene.display.shading.light = "STUDIO"
	scene.display.shading.color_type = "TEXTURE"
	scene.display.shading.show_cavity = True
	scene.render.resolution_x = 420
	scene.render.resolution_y = 700
	scene.render.film_transparent = False
	cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam"))
	scene.collection.objects.link(cam)
	cam.data.type = "ORTHO"
	scene.camera = cam
	os.makedirs(folder, exist_ok=True)
	mid = height * 0.5
	head = height - 0.14
	views = (
		("front", (0, -6, mid), (math.pi / 2, 0, 0), height * 1.12),
		("side", (6, 0, mid), (math.pi / 2, 0, math.pi / 2), height * 1.12),
		("back", (0, 6, mid), (math.pi / 2, 0, math.pi), height * 1.12),
		("face", (-2.2, -4.5, head), (math.pi / 2, 0, -0.45), 0.5),
	)
	panels = []
	for label, location, rotation, scale in views:
		cam.location = location
		cam.rotation_euler = rotation
		cam.data.ortho_scale = scale
		path = os.path.join(folder, "_%s_%s.png" % (character_id, label))
		scene.render.filepath = path
		bpy.ops.render.render(write_still=True)
		image = bpy.data.images.load(path)
		pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
		image.pixels.foreach_get(pixels)
		panels.append(pixels.reshape(image.size[1], image.size[0], 4))
		bpy.data.images.remove(image)
		os.remove(path)
	sheet = np.concatenate(panels, axis=1)
	out = bpy.data.images.new("Sheet", sheet.shape[1], sheet.shape[0])
	out.pixels.foreach_set(sheet.ravel())
	out.filepath_raw = os.path.join(folder, character_id + ".png")
	out.file_format = "PNG"
	out.save()


def main():
	args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	only = None
	preview = None
	anims = True
	i = 0
	while i < len(args):
		if args[i] == "--only":
			only = args[i + 1].split(",")
			i += 1
		elif args[i] == "--preview":
			preview = args[i + 1]
			i += 1
		elif args[i] == "--no-anims":
			anims = False
		i += 1
	rest = load_animation_rig()
	if anims:
		build_animation_library()
	for character_id, recipe in CHARACTERS.items():
		if only and character_id not in only:
			continue
		build_character(character_id, recipe, rest, preview)


main()
