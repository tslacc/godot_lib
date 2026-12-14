@abstract class_name AudioLibrary extends RefCounted

## Valid audio files.
const AUDIOEXTENSIONS : PackedStringArray = ["mp3", "wav", "ogg"];
## Audio library path
const SFXPATH : StringName = "res://Assets/common/sound/sfx/"
## Contains an array of [AudioStreamPlayer]
static var audiolist : Dictionary[StringName, AudioStreamPlayer];
## Root node.
static var root : Node;
## Called from GlobalControl at boot time.
static func global_init() -> void:
	root = Node.new();
	root.name = &"Audio";
	GlobalControl.root.add_child.call_deferred(root);
	loadFiles(SFXPATH);

static func loadFiles(path : StringName)->void:
	for subpath : StringName in DirAccess.get_files_at(path):
		if AUDIOEXTENSIONS.has(subpath.get_extension()):
			var newPlayer : AudioObject = AudioObject.initWithPath(path+subpath);
			if(newPlayer!=null):
				##DEBUG
				newPlayer.name = subpath.trim_suffix(&"."+subpath.get_extension());
				registerSound(subpath.trim_suffix(&"."+subpath.get_extension()), newPlayer)
## Template for making new audio players.
class AudioObject extends AudioStreamPlayer:
	func _init() -> void:
		max_polyphony = 16;
		bus = &"SFX";
	## Initialize object from a path. Return null if the path is not valid.
	static func initWithPath(path : StringName) -> AudioObject:
		if AudioLibrary.AUDIOEXTENSIONS.has(path.get_extension()):
			var newStream : Resource = load(path);
			if (!(newStream is AudioStream)):
				return null;
			var newPlayer : AudioObject = AudioObject.new();
			newPlayer.stream = newStream;
			return newPlayer;
		return null;

## Register a sound by name.
static func registerSound(name : StringName, player : AudioStreamPlayer) -> void:
	if(!audiolist.has(name)):
		audiolist.set(name, player);
		root.add_child(player);

static func deregisterSound(name : StringName)->void:
	if(audiolist.has(name)):
		root.remove_child(audiolist.get(name) as AudioStreamPlayer);
		audiolist.erase(name);

static func playSound(name : StringName)->void:
	if(audiolist.has(name)):
		(audiolist.get(name) as AudioStreamPlayer).play();
