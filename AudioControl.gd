## Defines Audio settings.
@abstract class_name AudioControl extends RefCounted

static func global_init() -> void:
	SettingsVolumeBus.new("Master");
	SettingsVolumeBus.new("Music");
	SettingsVolumeBus.new("SFX");
	SettingsVolumeBus.new("Voice");
class SettingsVolumeBus extends Settings.Setting:
	var busName : StringName = &"";
	var busIdx : int = 0;
	## Initialize with only the name of the bus.
	func _init(newBusName : StringName) -> void:
		busName = newBusName;
		busIdx = AudioServer.get_bus_index(busName);
		assert(busIdx!=-1);
		if(busIdx < 0):
			printerr("Audio bus \"%s\" does not exist\n%s"%[busName, get_stack()]);
		super(busName+"_Volume", busName+" Volume", Settings.CATEGORY.AUDIO, {"max_value"=1.0, "step"=0.01});
	func getData() -> float:
		return AudioServer.get_bus_volume_linear(busIdx);
	func setData(v : Variant) -> void:
		AudioServer.set_bus_mute(busIdx, (v as float)<=0);
		AudioServer.set_bus_volume_linear(busIdx, v as float);
		return;
