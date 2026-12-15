## Define all the settings for the game.
## [br] To define a new setting, extend or instantiate any of [Settings.SettingStandard], [Settings.SettingDropdown], or [Settings.SettingKeymap].
@abstract class_name Settings extends RefCounted

enum CATEGORY {
	GAME,
	GRAPHICS,
	CAMERA,
	AUDIO,
	KEYMAP
}
## Settings related to gameplay.
static var game : Dictionary[StringName, Setting] = {};
static var graphics : Dictionary[StringName, Setting] = {};
static var camera : Dictionary[StringName, Setting] = {};
static var audio : Dictionary[StringName, Setting] = {};
static var keymap : Dictionary[StringName, Setting] = {};

## Does nothing but ensure that types are finalized early.
static func global_init() -> void:
	return;
@abstract class Setting extends RefCounted:
	var data : Variant:
		get = getData, set = setData;
	var default : Variant;
	## Default value is set at initialization, so ensure that this is called before loading any files.
	func _init(name : StringName, c : CATEGORY) -> void:
		default = getData();
		Settings.registerSetting(name, c, self);
	func setDefault() -> void:
		data = default;
	@abstract func getData() -> Variant;
	@abstract func setData(v : Variant) -> void;
## For handling basic types like int, float.
@abstract class SettingStandard extends Setting:
	var args : Dictionary[StringName, Variant];
	func _init(name : StringName, c : CATEGORY, newArgs : Dictionary[StringName, Variant] = {}) -> void:
		args = newArgs;
		super(name, c);
## For handling settings with Dropdowns.
@abstract class SettingDropdown extends Setting:
	@abstract func getOptions() -> PackedStringArray;
## For handling Keymaps; necessary since Keymaps may not necessarily be in the Keymap category.
## [br] Functionally, this is a bare Setting that only handles integers.
class SettingKeymap extends Setting:
	var action : StringName = &"";
	var prettyName : StringName = &"";
	var keycode : Key = KEY_NONE;
	func _init(actionName : StringName, newPrettyName : StringName, defaultKey : Key = KEY_NONE, c : CATEGORY = CATEGORY.KEYMAP)->void:
		action = actionName;
		prettyName = newPrettyName;
		if(!InputMap.has_action(actionName)):
			InputMap.add_action(actionName);
			var newInputKey : InputEventKey = InputEventKey.new();
			newInputKey.keycode = defaultKey;
			InputMap.action_add_event(actionName, newInputKey);
		else:
			var eventList : Array[InputEvent] = InputMap.action_get_events(action);
			if(eventList.size()>0 && eventList[0] is InputEventKey):
				keycode = (eventList[0] as InputEventKey).physical_keycode;
		super(newPrettyName, c);
		
	func setData(v : Variant) -> void:
		if(v is int):
			keycode = v;
			InputMap.action_erase_events(action);
			var newEventKey : InputEventKey = InputEventKey.new();
			newEventKey.physical_keycode = v;
			InputMap.action_add_event(action, newEventKey);
		return;
	## Causes an infinite loop if this function is declared above setData TODO investigate
	func getData() -> Key:
		return keycode;	

## Exposes [ProjectSettings] settings.
class SettingProjectSettings extends Settings.SettingStandard:
	var settingName : StringName = &"";
	func _init(projectSettingIdentifier : StringName, name : StringName, c : CATEGORY, newArgs : Dictionary[StringName, Variant] = {}) -> void:
		settingName = projectSettingIdentifier;
		super(name, c, newArgs);
	func getData() -> Variant:
		return ProjectSettings.get_setting(settingName);
	func setData(v : Variant)->void:
		ProjectSettings.set_setting(settingName, v);
## Save the object and add widgets.
static func registerSetting(name : StringName, cat : CATEGORY, setting : Setting) -> void:
	match cat:
		CATEGORY.GAME:
			Settings.game.set(name, setting);
		CATEGORY.GRAPHICS:
			Settings.graphics.set(name, setting);
		CATEGORY.CAMERA:
			Settings.camera.set(name, setting);
		CATEGORY.AUDIO:
			Settings.audio.set(name, setting);
		CATEGORY.KEYMAP:
			Settings.keymap.set(name, setting);
	SettingsContainerObj.registerSetting(name, cat, setting);

class SettingsController extends MarginContainer:
	const SZ_MARGIN : int = 5;
	var hbox : HBoxContainer;
	var setting : Setting;
	var label : RichTextLabel;
	var subControl : Control;
	var defaultButton : Button;
	func _init(displayName : StringName, newSetting : Setting) -> void:
		setting = newSetting;
		
		size_flags_horizontal = Control.SIZE_EXPAND_FILL;
		add_theme_constant_override("margin_top", SZ_MARGIN);
		add_theme_constant_override("margin_left", SZ_MARGIN);
		
		hbox = HBoxContainer.new();
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL;
		add_child(hbox);
		
		label = RichTextLabel.new();
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL;
		label.fit_content = true;
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER;
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
		label.text = displayName;
		label.size_flags_stretch_ratio = 3;
		hbox.add_child(label);
		var data : Variant = setting.data;
		if(setting is SettingStandard):
			match typeof(setting.data):
				TYPE_INT:
					subControl = SpinBox.new();
					(subControl as SpinBox).alignment = HORIZONTAL_ALIGNMENT_CENTER;
					(subControl as SpinBox).value = data;
					(subControl as SpinBox).value_changed.connect(setting.setData);
				TYPE_FLOAT:
					subControl = SpinBox.new();
					(subControl as SpinBox).alignment = HORIZONTAL_ALIGNMENT_CENTER;
					(subControl as SpinBox).value = data;
					(subControl as SpinBox).value_changed.connect(setting.setData);
				TYPE_BOOL:
					subControl = Button.new();
					(subControl as Button).toggle_mode = true;
					(subControl as Button).toggled.connect(setting.setData);
					(subControl as Button).toggled.connect(updateDisplay);
					(subControl as Button).button_pressed = setting.data;
			for key : StringName in (setting as SettingStandard).args.keys():
				if subControl.get(key)!=null:
					subControl.set(key, (setting as SettingStandard).args.get(key));
		elif (setting is SettingDropdown):
			subControl = OptionButton.new();
			(subControl as OptionButton).alignment = HORIZONTAL_ALIGNMENT_CENTER;
			var options : PackedStringArray = (setting as SettingDropdown).getOptions();
			(subControl as OptionButton).selected = data;
			for s : StringName in options:
				(subControl as OptionButton).add_item(s);
			(subControl as OptionButton).item_selected.connect(setting.setData);
			(subControl as OptionButton).item_selected.connect(updateDisplay);
		elif (setting is SettingKeymap):
			subControl = KeymapButton.new(setting as SettingKeymap);
			(subControl as KeymapButton).keymapped.connect(setting.setData);
		updateDisplay();
		subControl.size_flags_horizontal = Control.SIZE_EXPAND_FILL;
		subControl.size_flags_stretch_ratio = 8;
		hbox.add_child(subControl);
		
		defaultButton = Button.new();
		defaultButton.text = &"Default";
		defaultButton.pressed.connect(setDefault);
		hbox.add_child(defaultButton);
		
	## Set default for [member object] and update the displays
	func setDefault() -> void:
		setting.setDefault();
		updateDisplay();
	func updateDisplay(_discard : Variant = null) -> void:
		if(setting is SettingStandard):
			match typeof(setting.data):
				TYPE_INT:
					(subControl as SpinBox).value = setting.data;
					(subControl as SpinBox).step = 1;
				TYPE_FLOAT:
					(subControl as SpinBox).value = setting.data;
				TYPE_BOOL:
					(subControl as Button).button_pressed = setting.data;
					(subControl as Button).text = str(setting.data as bool);
		elif(setting is SettingDropdown):
			(subControl as OptionButton).select(setting.data as int);
		elif(setting is SettingKeymap):
			(subControl as KeymapButton).setKeyText();
class KeymapButton extends Button:
	var timer : float = 0;
	const TIMERMAX : float = 5;
	var setting : SettingKeymap;
	func _init(newSetting : SettingKeymap) -> void:
		setting = newSetting;
		pressed.connect(awaitInput.bind(true));
	func _ready() -> void:
		set_process_input(false);
	func awaitInput(b : bool = false) -> void:
		if(b):
			text = "Awaiting input...";
			timer = TIMERMAX;
		else:
			timer = 0;
			setKeyText();
		set_process_input(b);
	func _process(delta: float) -> void:
		if (timer>0):
			timer-=delta;
			if(timer <=0):
				awaitInput(false);
	func setKeyText() -> void:
		text = OS.get_keycode_string(setting.data as Key);
	func _input(event: InputEvent) -> void:
		if !(event is InputEventKey):
			return;
		else:
			if((event as InputEventKey).keycode != KEY_ESCAPE):
				keymapped.emit((event as InputEventKey).keycode);
			awaitInput(false);
			GlobalControl.root.set_input_as_handled()
	signal keymapped;
# VISUAL SCENE CONTROLS
static var SettingsContainerObj : SettingsContainer = SettingsContainer.new();

class SettingsContainer extends Panel:
	var tabContainer : TabContainer;
	const ANCHORS_TABCONTAINER : PackedFloat32Array = [0.1,0.1,0.9,0.9];
	var tabs : Array[ScrollContainer];
	var tabsVboxes : Array[VBoxContainer];
	func _init() -> void:
		name = &"SettingsPanel";
		process_mode = Node.PROCESS_MODE_ALWAYS;
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);
		
		tabContainer = libcommoncontrols.LCCTabContainer.new();
		add_child(tabContainer);
		for i : int in 4:
			tabContainer.set_anchor(i, ANCHORS_TABCONTAINER[i]);
		tabs.resize(Settings.CATEGORY.size());
		tabsVboxes.resize(Settings.CATEGORY.size());
		for i: int in Settings.CATEGORY.size():
			tabs[i] = (ScrollContainer.new());
			tabs[i].name = (CATEGORY.keys()[i] as String).to_pascal_case();
			tabContainer.add_child(tabs[i]);
	
			tabsVboxes[i] = VBoxContainer.new();
			tabs[i].add_child(tabsVboxes[i]);
			tabsVboxes[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL;
	func registerSetting(newName : StringName, cat : CATEGORY, newSetting : Setting)->void:
		tabsVboxes[cat].add_child(SettingsController.new(newName, newSetting));

## Visually update every setting in every category.
static func visualUpdateAll() -> void:
	for i : int in SettingsContainerObj.tabsVboxes.size():
		for s : SettingsController in SettingsContainerObj.tabsVboxes[i].get_children():
			s.updateDisplay();

## Write all settings to [param path]
static func writeToFile(path : StringName = GlobalControl.SETTINGS_PATH)->void:
	var f : ConfigFile = ConfigFile.new();
	var data : Array[Dictionary] = [game, graphics, camera, audio, keymap];
	for i : int in data.size():
		for j : int in data[i].keys().size():
			f.set_value((CATEGORY.keys()[i] as String), (data[i].keys()[j] as String), (data[i].get(data[i].keys()[j]) as Setting).getData());
	var e : Error = f.save(path);
	if(e!=OK):
		printerr("File write error %s\n%s"%[error_string(e), get_stack()]);

## Load all currently existing settings from [param path]
static func loadFromFile(path : StringName = GlobalControl.SETTINGS_PATH)->void:
	var f : ConfigFile = ConfigFile.new();
	var e : Error = f.load(path);
	var data : Array[Dictionary] = [game, graphics, camera, audio, keymap];
	if(e!=OK):
		printerr("File load error %s\n%s"%[error_string(e), get_stack()]);
		return;
	for section : StringName in f.get_sections():
		var sectionInt : int = CATEGORY.get(section);
		for key : StringName in f.get_section_keys(section):
			if(sectionInt < data.size() && data[sectionInt].has(key)):
				(data[sectionInt].get(key) as Setting).setData(f.get_value(section, key));
	visualUpdateAll();
