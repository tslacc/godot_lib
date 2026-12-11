## Handles all saving and loading.
@abstract class_name SaveHandler extends RefCounted

static var lastLoadedFileDict : Dictionary;
static var currentFilepath : StringName;
## The list of objects to load or save from file.
static var objectList : Array[AutosaveObject];
## Register an object. This should be done at initialization time.
## Additionally immediately writes data to that object if there's already something there.
static func registerObject(obj : AutosaveObject)->void:
	objectList.push_back(obj);
	if lastLoadedFileDict.has(obj.name):
		obj.data = lastLoadedFileDict[obj.name];

## Writes data from all the objects in [member objectList] to [param path].
static func writeToFile(path : StringName = currentFilepath) -> void:
	var f : FileAccess = FileAccess.open(path, FileAccess.WRITE);
	if(FileAccess.get_open_error()!=OK):
		printerr("File error: %s\n%s"%[FileAccess.get_open_error(), get_stack()]);
		## TODO Remove
		OS.alert("File error: %s\n%s"%[FileAccess.get_open_error(), get_stack()])
		return;
	var dict : Dictionary = {}
	for obj : AutosaveObject in objectList:
		dict.set(obj.name, obj.data);
	f.store_var(dict);
	f.close();

## Loads and populates data from [param path] into [member objectList]
static func loadFromFile(path : StringName = currentFilepath) -> void:
	var f : FileAccess = FileAccess.open(path, FileAccess.READ);
	if(FileAccess.get_open_error()!=OK):
		printerr("File error: %s\n%s"%[FileAccess.get_open_error(), get_stack()]);
		## TODO Remove
		OS.alert("File error: %s\n%s"%[FileAccess.get_open_error(), get_stack()]);
		return;
	var dict : Variant = f.get_var();
	if(!(dict is Dictionary)):
		printerr("Corrupt file read:\n%s"%[get_stack()]);
		## TODO Remove
		OS.alert("Corrupt file read:\n%s"%[get_stack()]);
		return;
	currentFilepath = path;
	lastLoadedFileDict = dict;
	for obj : AutosaveObject in objectList:
		if((dict as Dictionary).has(obj.name)):
			obj.data = (dict as Dictionary).get(obj.name);
	
		
	
