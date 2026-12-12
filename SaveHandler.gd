## Handles all saving and loading.
@abstract class_name SaveHandler extends RefCounted

## The most recently read file as a Dictionary.
static var lastLoadedFileDict : Dictionary[StringName, Variant];
static var currentFilepath : StringName;
## The list of objects to load or save from file.
static var dict : Dictionary[StringName, AutosaveObject];
## Register an object. This should be done at initialization time.
## [br] If data already exists at registration time, then print an error
static func registerObject(name : StringName, obj : AutosaveObject)->void:
	if(dict.has(name)):
		obj.data = lastLoadedFileDict.get(name);
	else:
		dict.set(name, obj);

## Writes data from all the objects in [member objectList] to [param path].
static func writeToFile(path : StringName = currentFilepath) -> void:
	var f : FileAccess = FileAccess.open(path, FileAccess.WRITE);
	if(FileAccess.get_open_error()!=OK):
		printerr("File error: %s\n%s"%[FileAccess.get_open_error(), get_stack()]);
		return;
	var dictToSave : Dictionary[StringName, Variant];
	for key : StringName in dict.keys():
		dictToSave.set(key, dict.get(key).data);
	f.store_var(dictToSave);
	f.close();

## Loads and populates data from [param path] into [member objectList]
static func loadFromFile(path : StringName = currentFilepath) -> void:
	if !FileAccess.file_exists(path) || FileAccess.get_size(path)<=0:
		return;
	var f : FileAccess = FileAccess.open(path, FileAccess.READ);
	
	if(FileAccess.get_open_error()!=OK):
		printerr("File error: %s\n%s"%[error_string(FileAccess.get_open_error()), get_stack()]);
		## TODO Remove
		OS.alert("File error: %s\n%s"%[error_string(FileAccess.get_open_error()), get_stack()]);
		return;
	var testRead : Variant = f.get_var();
	if(!(testRead is Dictionary)):
		printerr("Corrupt file read:\n%s"%[get_stack()]);
		## TODO Remove
		OS.alert("Corrupt file read:\n%s"%[get_stack()]);
		return;
	lastLoadedFileDict = testRead as Dictionary;
	currentFilepath = path;
	## Only copy the relevant parts from the program dictionary, not the file; this will result in dropping everything that isn't currently used.
	for key : StringName in dict.keys():
		if(dict.has(key) && (lastLoadedFileDict.has(key)) && (dict.get(key) as AutosaveObject)!=null && (lastLoadedFileDict.get(key))!=null):
			(dict.get(key) as AutosaveObject).data = lastLoadedFileDict.get(key);
	f.close();
		
	
