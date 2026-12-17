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


## Optimisation : un personnage qu'on ne voit pas est figé. S'il est tombé pendant ce temps,
## on le retrouve couché (on ne le voit pas tomber en entrant dans la pièce).
func test_a_character_frozen_out_of_view_does_not_replay_his_fall() -> void:
	var model := Node3D.new()
	var player := _make_animation_player(["Walk", "Idle", "Death"])
	model.add_child(player)
	var animator := CharacterAnimator.new()
	add_child_autofree(model)
	add_child_autofree(animator)
	assert_true(animator.setup(model))
	animator.play_for(Npc.State.WALK, &"")
	animator.set_enabled(false)
	assert_false(player.active, "hors de la vue : figé")
	animator.play_for(Npc.State.ACTIVITY, &"dead")
	assert_eq(animator.get_current(), &"Death", "il est mort pendant qu'on ne le voyait pas")
	animator.set_enabled(true)
	assert_true(player.active, "de nouveau dans le champ : animé")
	assert_almost_eq(player.current_animation_position, player.get_animation(&"Death").length, 0.01, "déjà couché")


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


## Étape 7.11 : les animations partagées se choisissent selon l'état, l'activité et la place
## assise (CharacterAnimator.choose_shared).
func test_shared_animations_follow_state_activity_and_seat() -> void:
	var seat := NpcSeat.new()
	assert_eq(CharacterAnimator.choose_shared(Npc.State.WALK, &"", &"butler", null, 1.2, true), &"walk", "un domestique marche")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.WALK, &"", &"master", null, 1.2, false), &"walk_formal", "un invité marche avec allure")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.WALK, &"serve", &"butler", null, 1.2, true), &"carry_walk", "il porte un plateau")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.WALK, &"panic", &"master", null, 1.2, false), &"jog", "la panique fait courir")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.ACTIVITY, &"eat", &"master", seat, 0.0, false), &"sit_talk", "à table, on parle assis")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.ACTIVITY, &"read", &"master", seat, 0.0, false), &"sit", "assis pour lire")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.TALK, &"", &"master", seat, 0.0, false), &"sit_talk", "retenu par le joueur, il reste assis")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.ACTIVITY, &"phone", &"master", null, 0.0, false), &"phone", "au téléphone, debout")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.ACTIVITY, &"dead", &"journalist", null, 0.0, false), &"death", "le corps")
	assert_eq(CharacterAnimator.choose_shared(Npc.State.IDLE, &"", &"master", null, 0.0, false), &"idle", "rien à faire")
	seat.free()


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
