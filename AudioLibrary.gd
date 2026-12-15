## Loads audio files and generates their corresponding [AudioStreamPlayer]s.
@abstract class_name AudioLibrary extends RefCounted

## Valid audio files.
const AUDIOEXTENSIONS : PackedStringArray = ["mp3", "wav", "ogg"];
const AUTOAPPENDS : PackedStringArray = [".remap", ".import"];
## Audio library path
const SFXPATH : StringName = "res://Assets/common/sound/sfx/"
## Contains an array of [AudioStreamPlayer]
static var sfxList : Dictionary[StringName, AudioStreamPlayer];
## Root node.
static var sfxRoot : Node;
## Called from GlobalControl at boot time.
static func global_init() -> void:
	sfxRoot = Node.new();
	sfxRoot.name = &"Audio_SFX";
	GlobalControl.root.add_child.call_deferred(sfxRoot);
	loadSFX();

## Load sfx from [param path] and write to [member sfxList].
static func loadSFX(path : StringName = SFXPATH)->void:
	for subpath : StringName in DirAccess.get_files_at(path):
		for ext : StringName in AUTOAPPENDS:
			subpath = subpath.trim_suffix(ext);
		if AUDIOEXTENSIONS.has(subpath.get_extension()):
			var filename : StringName = subpath.trim_suffix(&"."+subpath.get_extension());
			if(!sfxList.has(filename)):
				var newPlayer : SFXObject = SFXObject.new(path+subpath);
				if(newPlayer!=null):
					newPlayer.name = filename;
					registerSound(filename, newPlayer)
				
## Rebuild the audio library in cases where the sound resources have changed, i.e. when a new PCK is read.
static func deregisterAllSounds()->void:
	for k : StringName in sfxList.keys():
		deregisterSound(k);
## Template for making new audio players.
class SFXObject extends AudioStreamPlayer:
	func _init(path : StringName) -> void:
		name = path.get_file().trim_suffix(&"."+path.get_extension());
		max_polyphony = 16;
		bus = &"SFX";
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
		
	
		
## Register a sound by name.
static func registerSound(name : StringName, player : AudioStreamPlayer) -> void:
	if(!sfxList.has(name)):
		sfxList.set(name, player);
		sfxRoot.add_child.call_deferred(player);

static func deregisterSound(name : StringName)->void:
	if(sfxList.has(name)):
		var subject : AudioStreamPlayer = sfxList.get(name);
		sfxRoot.remove_child(subject as AudioStreamPlayer);
		subject.queue_free();
		sfxList.erase(name);

static func playSound(name : StringName)->void:
	if(sfxList.has(name)):
		(sfxList.get(name) as AudioStreamPlayer).play();
