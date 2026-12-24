## Data structure for the player.
## There can only be one primary Player, and as such Player should not be multiple objects.
@abstract class_name Player extends RefCounted

## Object for autosave registration.
static var autoSave : saveObj = saveObj.new("PlayerData");
## TODO Make this do something to save the PlayerData.
class saveObj extends SaveHandler.AutosaveObject:
	func setData(_v : Variant) -> void:
		return;
	func getData() -> Variant:
		return 0;

static var root : Node;
static var character3D : Character3D;
static var inventory_int : PackedInt32Array;
static var pauseMenu : PauseMenu; 
## TODO This should not immediately create a generic player, fix
static func global_init() -> void:
	Player.root = Node.new();
	Player.root.name = &"Player";
	GlobalControl.root.add_child.call_deferred(Player.root);
	Player.character3D = Character3D.new();
	
	Player.pauseMenu = PauseMenu.new();
	Player.inventory_int = [];
	Player.inventory_int.resize(8);
	
static func addPlayer3D() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Player.root.add_child(character3D);
	
static func requestPauseMenu(b : bool = true) -> void:
	##TODO check if player is allowed to pause?
	if(b):
		Player.root.add_child.call_deferred(Player.pauseMenu);
	else:
		Player.root.remove_child.call_deferred(Player.pauseMenu);
static func collectItem(id : int, count : int = 1)->void:
	Player.inventory_int[id]+=count;
	print("Collected item %s\n%s"%[id, Player.inventory_int]);
	return;
class PauseMenu extends Node:
	func _init() -> void:
		name = &"Pause_Menu";
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS;
	## Add child when entering the tree to avoid accidental reuse of the settings container.
	func _enter_tree() -> void:
		GlobalControl.tree.paused = true;
		add_child.call_deferred(Settings.settingsContainerInstance);
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;
	func _exit_tree() -> void:
		GlobalControl.tree.paused = false;
		remove_child.call_deferred(Settings.settingsContainerInstance);
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED;
	func _unhandled_key_input(event: InputEvent) -> void:
		if(event.is_action_pressed(&"ui_cancel")):
			Player.requestPauseMenu(false);
			GlobalControl.root.set_input_as_handled();
		
