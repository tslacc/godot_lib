## Defines controls for instantiating and loading scenes.
@abstract class_name LevelController extends RefCounted

const PATH_LEVELS : StringName = &"res://Assets/Scenes/levels/";
static var levelPaths : PackedStringArray;
static var levelArrayPacked : Dictionary[StringName, PackedScene];
## TODO Ensure that unpacked levels match abstract signature.
static var levelArrUnpacked : Dictionary[StringName, Node];
const EXTENSIONS : PackedStringArray = [&"tscn", &"scn"];
static func global_init() -> void:
	getScenePathsInFolder(PATH_LEVELS, levelPaths);
## Load a level from its name. 
static func loadLevel(name : StringName, initialize : bool = true)->void:
	## Simply set the node, if it exists, as the current node.
	if(!initialize):
		if(levelArrUnpacked.has(name)):
			setLevel(levelArrUnpacked.get(name) as Node);
			return;
	else:
		## Destroy the node if it already exists.
		if(levelArrUnpacked.has(name)):
			(levelArrUnpacked.get(name) as Node).queue_free();
			levelArrUnpacked.erase(name);
	## Check in the current packed scenes.
	if(levelArrayPacked.has(name)):
		## Unpack, TODO Validate the node, and append to the unpacked list.
		var newNode : Node = (levelArrayPacked.get(name) as PackedScene).instantiate();
		if(validateNode(newNode)):
			levelArrUnpacked.set(name, newNode);
			setLevel(newNode);
			return;
	else: ## Check for a match in paths.
		var newPackedScene : PackedScene = getPackedSceneFromName(name);
		if(newPackedScene!=null):
			var newNode : Node = loadPackedScene(name, newPackedScene);
			if(newNode!=null):
				setLevel(newNode);

## Load packed scene as TODO Leveltype, and validate.
## [br]Additionally autoregister the scene under unpacked nodes.
static func loadPackedScene(n : StringName, s : PackedScene) -> Node:
	var unpacked : Node = s.instantiate();
	if(!validateNode(unpacked)):
		## Destroy the node if it doesn't match
		unpacked.queue_free();
		return;
	levelArrUnpacked.set(n, unpacked);
	return unpacked;
## Iterate through paths and load a packed scene if a match is found. Return the scene itself.
static func getPackedSceneFromName(name : StringName)->PackedScene:
	for filepath : StringName in levelPaths:
		if(name==filepath.get_file().trim_suffix("."+filepath.get_extension())):
			##Valid match
			var newPackedScene : Resource = load(filepath);
			if(!(newPackedScene is Resource)):
				printerr("Level at %s is not a valid PackedScene"%[filepath, get_stack()]);
			else:
				levelArrayPacked.set(name, newPackedScene);
				return newPackedScene;
	return null;
	
## Type-check the node for compliance; only needs to be performed on instantiation
static func validateNode(newNode : Node) -> bool:
	##TODO Actually validate the node
	return true;
static func setLevel(newNode : Node) -> void:
	## TODO Force initialization of the node itself via abstract functions.
	## TODO Also begin a loading screen.
	GlobalControl.tree.change_scene_to_node(newNode);
	
	
## Get all the valid scenes within the folders one step inside this folder, and write to a [PackedStringArray].
static func getScenePathsInFolder(path : StringName, arr : PackedStringArray) -> void:
	if !(DirAccess.dir_exists_absolute(path)):
		return;
	##Parse a single sublayer
	for subdir : StringName in DirAccess.get_directories_at(path):
		for file : StringName in DirAccess.get_files_at(path+subdir):
			if (EXTENSIONS.has(file.get_extension())):
				## Assume this is a valid Scene
				arr.append(path+subdir+"/"+file);


## Place players. TODO Clean this up
static func setScene3D(level3D : AbstractLevel3D) -> void:
	var initialTransforms : Array[Transform3D] = level3D.placePlayers(Player.playerList);
	GlobalControl.tree.change_scene_to_node(level3D);
	for i : int in Player.playerList.size():
		if (Player.playerList[i].body3D.owner!=GlobalControl.root):
			GlobalControl.root.add_child.call_deferred(Player.playerList[i].body3D)
			GlobalControl.root.add_child.call_deferred(Player.playerList[i].body3D.cameraRig)
		Player.playerList[i].body3D.global_transform = initialTransforms[i];			

## Template for Level3D nodes.
@abstract class AbstractLevel3D extends Node3D:
	## The level's name for use in save structures and other display.
	@export var levelName : StringName = &"";
	## Force initial placement of players and other variables.
	## TODO Get information from the players themselves about where they should be placed.
	## Defaults to IDMatrix
	func placePlayers(players : Array[Player]) -> Array[Transform3D]:
		var result : Array[Transform3D];
		result.resize(players.size());
		for i : int in players.size():
			result[i] = Transform3D.IDENTITY;
		return result;
