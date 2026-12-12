extends GutTest
## Un personnage avec un vrai modèle 3D (étape 4.2) : la capsule disparaît
## et le modèle joue l'animation qui va avec ce que fait le personnage.

const NPC_SCENE: String = "res://npc/npc.tscn"
const BUTLER: String = "res://characters/test_butler/test_butler.tres"

var _guard := GlobalStateGuard.new()
var _world: Node3D


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	if _world != null and is_instance_valid(_world):
		remove_child(_world)
		_world.free()
	_world = null
	_guard.restore()


func test_animation_names_are_found_whatever_the_model() -> void:
	var player := _make_animation_player(["CharacterArmature|Idle", "CharacterArmature|Run", "CharacterArmature|Walk", "CharacterArmature|Idle_Neutral"])
	assert_eq(CharacterAnimator.find_animation(player, ["walk", "run"]), &"CharacterArmature|Walk")
	assert_eq(CharacterAnimator.find_animation(player, ["idle"]), &"CharacterArmature|Idle", "le nom exact passe avant Idle_Neutral")
	assert_eq(CharacterAnimator.find_animation(player, ["polish"]), &"", "pas d'animation pour cette activité")
	player.free()


func test_animator_follows_the_state() -> void:
	var model := Node3D.new()
	var player := _make_animation_player(["Walk", "Idle", "Polish"])
	model.add_child(player)
	var animator := CharacterAnimator.new()
	add_child_autofree(model)
	add_child_autofree(animator)
	assert_true(animator.setup(model))
	animator.play_for(Npc.State.WALK, &"")
	assert_eq(animator.get_current(), &"Walk")
	animator.play_for(Npc.State.ACTIVITY, &"polish")
	assert_eq(animator.get_current(), &"Polish", "l'activité a son animation")
	animator.play_for(Npc.State.ACTIVITY, &"read")
	assert_eq(animator.get_current(), &"Idle", "sinon il attend")
	animator.play_for(Npc.State.TALK, &"")
	assert_eq(animator.get_current(), &"Idle")
	assert_eq(player.get_animation(&"Walk").loop_mode, Animation.LOOP_LINEAR, "les animations tournent en boucle")


func test_npc_shows_its_model_instead_of_the_capsule() -> void:
	var character := (load(BUTLER) as CharacterDef).duplicate() as CharacterDef
	character.model = _make_model_scene()
	_world = Node3D.new()
	add_child(_world)
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	npc.character = character
	_world.add_child(npc)
	await wait_physics_frames(2)
	assert_true(npc.has_model())
	assert_false(npc.has_node(^"Visual/Body"), "la capsule est retirée")
	assert_not_null(npc.animator)
	assert_ne(npc.animator.get_current(), &"", "une animation joue")


func test_npc_without_model_stays_a_capsule() -> void:
	_world = Node3D.new()
	add_child(_world)
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	npc.character = (load(BUTLER) as CharacterDef).duplicate() as CharacterDef
	npc.character.model = null
	_world.add_child(npc)
	await wait_physics_frames(1)
	assert_false(npc.has_model())
	assert_true((npc.get_node(^"Visual/Body") as Node3D).visible)
	assert_null(npc.animator)


func test_the_butler_model_can_walk_and_wait() -> void:
	var character := load(BUTLER) as CharacterDef
	assert_not_null(character.model, "le majordome a un vrai modèle")
	var model := character.model.instantiate()
	var animator := CharacterAnimator.new()
	add_child_autofree(model)
	add_child_autofree(animator)
	assert_true(animator.setup(model), "le modèle a des animations")
	animator.play_for(Npc.State.WALK, &"")
	assert_string_contains(String(animator.get_current()).to_lower(), "walk")
	animator.play_for(Npc.State.IDLE, &"")
	assert_string_contains(String(animator.get_current()).to_lower(), "idle")


# --- Outils du test -------------------------------------------------------------

func _make_animation_player(names: PackedStringArray) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	for animation_name: String in names:
		var animation := Animation.new()
		animation.length = 1.0
		library.add_animation(StringName(animation_name), animation)
	player.add_animation_library(&"", library)
	return player


## Un faux modèle : un maillage et un AnimationPlayer avec deux animations.
func _make_model_scene() -> PackedScene:
	var root := Node3D.new()
	root.name = &"Mannequin"
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	root.add_child(mesh)
	mesh.owner = root
	var player := _make_animation_player(["Idle", "Walk"])
	root.add_child(player)
	player.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene
