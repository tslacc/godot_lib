## Contains memory variables.
@abstract class_name Memory extends RefCounted

## Global initializer.
static func global_init() -> void:
	dict = {};

## A dict of all the levels available and their associated storages.
static var dict : Dictionary[StringName, MemoryObject];
## The last read dictionary from file.
static var dictData : Dictionary[StringName, Variant];

## Autosave object.
static var autoSave : localSaveObj = localSaveObj.new("Memory");

## Autoregistration method.
## [br]Sets the memory if the last read file contains a match.
static func registerMemoryObject(name : StringName, mem : MemoryObject) -> void:
	if(dictData.has(name)):
		mem.data = dictData.get(name);
	else:
		dict.set(name, mem);

## Local member class for autosaves. For use only in this class.
class localSaveObj extends SaveHandler.AutosaveObject:
	func getData() -> Variant:
		for key : StringName in Memory.dict.keys():
			Memory.dictData.set(key, Memory.dict.get(key).data);
		return Memory.dictData;
	func setData(d : Variant)->void:
		if(!(d is Dictionary)):
			return;
		for key : StringName in (d as Dictionary).keys():
			Memory.dictData.set(key, (d as Dictionary).get(key));
		for key : StringName in Memory.dict.keys():
			if(Memory.dictData.has(key)):
				Memory.dict.get(key).data = Memory.dictData.get(key);
			
## Memory class for autoregistration. For use by other classes.
class MemoryObject extends RefCounted:
	func _init(name : StringName) -> void:
		Memory.registerMemoryObject(name, self);
	var data : PackedByteArray:
		get = getData,
		set = setData;
	func getData() -> PackedByteArray:
		return data;
	func setData(v : Variant) -> void:
		if(v is PackedByteArray):
			data = v;
