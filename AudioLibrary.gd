## Loads audio files and generates their corresponding [AudioStreamPlayer]s.
@abstract class_name AudioLibrary extends RefCounted

## Valid audio files.
const AUDIOEXTENSIONS : PackedStringArray = ["mp3", "wav", "ogg"];
const AUTOAPPENDS : PackedStringArray = [".remap", ".import"];
enum AUDIOTYPE {
	SFX,
	SFX_SYSTEM,
	MUSIC
}
## TODO Potentially change this list to multiple lists for faster lookups (Probably negligible, just cache the results)
## Contains an array of [AudioStreamPlayer]
static var sfxList : Dictionary[StringName, AudioObject];
## Audio library path
const SFXPATH : StringName = "res://Assets/common/sound/sfx/";
## Args for SFX nodes
const ARGS_SFX : Dictionary[StringName, Variant] = {
	"max_polyphony" = 16
}
## Root node.
static var root : Node;
## SFX root : pausable
static var sfxRoot : Node;
## Music root : non pausable
static var musicRoot : Node;

static var sysSfxRoot : Node;
## Called from GlobalControl at boot time.
static func global_init() -> void:
	root = Node.new();
	root.name = &"Audio"
	sfxRoot = Node.new();
	sfxRoot.name = &"SFX";
	sfxRoot.process_mode = Node.PROCESS_MODE_PAUSABLE;
	root.add_child.call_deferred(sfxRoot);
	
	sysSfxRoot = Node.new();
	sysSfxRoot.name = &"SFX_System"
	sysSfxRoot.process_mode = Node.PROCESS_MODE_ALWAYS;
	root.add_child.call_deferred(sysSfxRoot)
	
	musicRoot = Node.new();
	musicRoot.name = &"Music"
	musicRoot.process_mode = Node.PROCESS_MODE_ALWAYS;
	root.add_child.call_deferred(musicRoot)
	
	GlobalControl.root.add_child.call_deferred(root);
	
	## TODO Load audio files, but use only one function.
	## loadAudioFiles(nodeParent : Node, path : StringName, args : Dictionary[StringName, Variant]) -> void;
	loadAudioFiles(sfxRoot, SFXPATH, AUDIOTYPE.SFX);

static func loadAudioFiles(nodeParent : Node, dirPath : StringName, audioType : AUDIOTYPE)->void:
	for filePath : StringName in DirAccess.get_files_at(dirPath):
		for ext : StringName in AUTOAPPENDS:
			filePath = filePath.trim_suffix(ext);
		if AUDIOEXTENSIONS.has(filePath.get_extension()):
			var filename : StringName = filePath.trim_suffix(&"."+filePath.get_extension());
			if(getSound(audioType, filename)==null):
				var newPlayer : AudioObject = null;
				match audioType:
					AUDIOTYPE.SFX:
						newPlayer = AudioObject.new(dirPath.path_join(filePath), &"SFX", ARGS_SFX);
					_:
						printerr("Attempted to register sound with bad audioType %s\n%s"%[audioType, get_stack()]);
				registerSound(filename, newPlayer, nodeParent, audioType);
			else:
				printerr("Attempted to register duplicate sound %s\n%s"%[dirPath.path_join(filePath), get_stack()]);
				
static func getAudioDict(audioType : AUDIOTYPE)->Variant:
	match audioType:
		AUDIOTYPE.SFX:
			return sfxList;
		_:
			return null;
			
static func getAudioNode(audioType : AUDIOTYPE)->Node:
	match audioType:
		AUDIOTYPE.SFX:
			return sfxRoot;
		_:
			return null; 
## Rebuild the audio library in cases where the sound resources have changed, i.e. when a new PCK is read.
## Continue
static func deregisterAllSounds(audioType : AUDIOTYPE)->void:
	var dict : Dictionary = getAudioDict(audioType);
	for key : StringName in dict.keys():
		deregisterSound(audioType, key);

class AudioObject extends AudioStreamPlayer:
	## Accept a valid audio path
	func _init(path : StringName, busName : StringName, args : Dictionary[StringName, Variant] = {}) -> void:
		name = path.get_file().trim_suffix(&"."+path.get_extension());
		bus = busName;
		if AudioLibrary.AUDIOEXTENSIONS.has(path.get_extension()):
			var newStream : AudioStream;
			match path.get_extension():
				&"mp3":
					newStream = AudioStreamMP3.load_from_file(path);
				&"ogg":
					newStream = AudioStreamOggVorbis.load_from_file(path);
				&"wav":
					newStream = AudioStreamWAV.load_from_file(path);
			if(newStream==null):
				return;
			stream = newStream;
		else:
			return;
		for property : StringName in args.keys():
			if(get(property)!=null):
				set(property, args.get(property));
		
## Register a sound by name
static func registerSound(name : StringName, player : AudioStreamPlayer, nodeParent : Node, audioType : AUDIOTYPE) -> void:
	player.name = name;
	if(player.stream==null):
		printerr("Attempted to register  AudioStreamPlayer with empty sound: %s\n%s"%[name, get_stack()]);
		player.queue_free();
		return;
	var appendList : Dictionary[StringName, AudioObject] = getAudioDict(audioType);
	if(appendList==null):
		printerr("Attempted to register AudioStreamPlayer with bad audio type %s\n%s"%[audioType, get_stack()]);
		player.queue_free();
		return;
	if(appendList!=null && appendList.has(name)):
		printerr("Attempted to register duplicate sound %s\n%s"%[name, get_stack()]);
		player.queue_free();
		return;
	appendList.set(name, player);
	nodeParent.add_child.call_deferred(player);
		
static func deregisterSound(audioType : AUDIOTYPE, name : StringName)->void:
	var p : AudioObject = getSound(audioType, name);
	if(p==null):
		return;
	var node : Node = getAudioNode(audioType);
	if(node!=null):
		node.remove_child.call_deferred(p);
	var dict : Dictionary[StringName, AudioObject] = getAudioDict(audioType);
	dict.erase(name);
	p.queue_free();
	
static func getSound(audioType : AUDIOTYPE, name : StringName)->AudioObject:
	var dict : Dictionary[StringName, AudioObject] = getAudioDict(audioType);
	return dict.get(name);
	
static func playSound(audioType : AUDIOTYPE, name : StringName)->void:
	var p : AudioObject = getSound(audioType, name);
	if(p!=null):
		p.play();
