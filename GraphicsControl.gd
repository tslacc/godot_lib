## Define options for graphics control
@abstract class_name GraphicsControl extends RefCounted

static func global_init() -> void:
	windowModeObj.new(&"windowMode", &"Window Mode", Settings.CATEGORY.GRAPHICS);
	resolutionObj.new(&"3D Resolution Scaling");

class windowModeObj extends Settings.SettingDropdown:
	const OPTIONS : PackedStringArray = [
		"Exclusive Fullscreen",
		"Fullscreen",
		"Windowed"
	];
	func getData() -> int:
		var mode : DisplayServer.WindowMode = DisplayServer.window_get_mode(0);
		match mode:
			DisplayServer.WindowMode.WINDOW_MODE_WINDOWED:
				return 2;
			DisplayServer.WindowMode.WINDOW_MODE_MAXIMIZED:
				return 2;
			DisplayServer.WindowMode.WINDOW_MODE_MINIMIZED:
				return 2;
			DisplayServer.WindowMode.WINDOW_MODE_FULLSCREEN:
				return 1;
			DisplayServer.WindowMode.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				return 0;
			_:
				return 2;
	func setData(v : Variant)->void:
		match (v as int):
			0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN);
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN);
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED);
		return;
	func getOptions() -> PackedStringArray:	
		return OPTIONS;
	
class resolutionObj extends Settings.SettingProjectSettings:
	const IDENTIFIER : StringName = &"rendering/scaling_3d/scale";
	func _init(name : StringName) -> void:
		super(IDENTIFIER, name, Settings.CATEGORY.GRAPHICS, {"min_value" = 0.1, "max_value" = 4.0, "step" = 0.1});
	func setData(v : Variant) -> void:
		super(v);
		GlobalControl.root.scaling_3d_scale = getData();
		return;
