@abstract class_name Keymap extends RefCounted

static func global_init() -> void:
	Settings.SettingKeymap.new("interact", "Interact");
	Settings.SettingKeymap.new("move_forward", "Move Forward");
	Settings.SettingKeymap.new("move_back", "Move Back");
	Settings.SettingKeymap.new("move_right", "Move Right");
	Settings.SettingKeymap.new("move_left", "Move Left");
	Settings.SettingKeymap.new("jump", "Jump");
	## interact move_forward move_back move_right move_left jump
