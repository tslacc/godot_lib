## Global control object that points to the local SceneTree.
@abstract class_name GlobalControl extends Object
##Dialogue resource cache directory
const DIALOGUE_CACHE_PATH : StringName = &"res://Assets/Generated/Dialogue/";
##Last dialogue build validation code: this isn't written to the global cache but instead the local dialogue caches.
const DIALOGUE_CACHE_VALIDATION_KEY : StringName = &"Build 0.0a";
##Global cache path
const GLOBAL_CACHE_PATH : StringName = &"user://global.bin";
##Global cache validation string
const BUILD_STRING : StringName = &"Build 0.0a";
## Config path for settings TODO change later
const SETTINGS_PATH : StringName = &"/tmp/config.txt"
## TODO Global cache should never be written to file: it should just be consts in GlobalControl
static var global_cache: Dictionary;
static var tree : SceneTree;
static var root : Window;


## Run once at boot to intialize program values.
static func _static_init() -> void:
	tree = (Engine.get_main_loop() as SceneTree);
	root = tree.root;
	## HACK Done here to avoid error
	## "Finalizing a GDType from a subtype from another thread."
	Audio.global_init();
	## Basic library initialization: this should not rely on custom user data.
	## Trigger static initializers only for jobs that can be done in async.
	var preinitialization_jobs : Array[Callable] = [
		LevelController.global_init,
		LibChemical.boot_init,
		## TODO Implement
		LibItemDefs.boot_init,
		Keymap.global_init,
		Cameras.global_init,
		SystemTime.global_init,
		AudioLibrary.global_init,
		##TODO Initialize Player 
		Player.global_init
	]
	var postJob : Callable = tree.change_scene_to_file.bind("res://Assets/Scenes/title/title.tscn");
	LoadingScreen.doJobs(preinitialization_jobs, postJob);

## Call this function to safely and cleanly shutdown the program.
static func safe_quit() -> void:
	tree.quit(0);
