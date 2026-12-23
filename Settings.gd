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
# The visual object for manipulating settings.
static var settingsContainerInstance : SettingsContainer = SettingsContainer.new();
## Settings related to gameplay.
static var game : Dictionary[StringName, Setting] = {};
static var graphics : Dictionary[StringName, Setting] = {};
static var camera : Dictionary[StringName, Setting] = {};
static var audio : Dictionary[StringName, Setting] = {};
static var keymap : Dictionary[StringName, Setting] = {};

## Does nothing but ensure that types are finalized early.
static func global_init() -> void:
	return;

## A default setting.
@abstract class Setting extends RefCounted:
	var data : Variant:
		get = getData, set = setData;
	var default : Variant;
	## Default value is set at initialization, so ensure that this is called before loading any files.
	func _init(internalName : StringName, prettyName : StringName, c : CATEGORY, args : Dictionary[StringName, Variant] = {}) -> void:
		default = getData();
		match c:
			CATEGORY.GAME:
				Settings.game.set(internalName, self);
			CATEGORY.GRAPHICS:
				Settings.graphics.set(internalName, self);
			CATEGORY.CAMERA:
				Settings.camera.set(internalName, self);
			CATEGORY.AUDIO:
				Settings.audio.set(internalName, self);
			CATEGORY.KEYMAP:
				Settings.keymap.set(internalName, self);
		Settings.settingsContainerInstance.registerSetting(prettyName, c, self, args);
	## Set the value to stored default.
	func setDefault() -> void:
		data = default;
	@abstract func getData() -> Variant;
	@abstract func setData(v : Variant) -> void;
## For handling settings with Dropdowns.
@abstract class SettingDropdown extends Setting:
	@abstract func getOptions() -> PackedStringArray;
## For setting properties on a class instead of an instance.
class SettingGDScriptProperty extends Setting:
	var targetScript : GDScript = null;
	var propertyName : StringName = &"";
	func _init(newScript : GDScript, newPropertyName : StringName, prettyName : StringName, c : CATEGORY, args : Dictionary[StringName, Variant] = {}) -> void:
		targetScript = newScript;
		propertyName = newPropertyName;
		super(newPropertyName, prettyName, c, args);
	func getData() -> Variant:
		return targetScript.get(propertyName);
	func setData(v : Variant) -> void:
		targetScript.set(propertyName, v);
		
## For handling Keymaps; necessary since Keymaps may not necessarily be in the Keymap category.
## [br] Functionally, this is a bare Setting that only handles integers.
class SettingKeymap extends Setting:
	var action : StringName = &"";
	var keycode : Key = KEY_NONE;
	func _init(actionName : StringName, newPrettyName : StringName, defaultKey : Key = KEY_NONE, c : CATEGORY = CATEGORY.KEYMAP)->void:
		action = actionName;
		if(!InputMap.has_action(actionName)):
			InputMap.add_action(actionName);
			var newInputKey : InputEventKey = InputEventKey.new();
			newInputKey.keycode = defaultKey;
			InputMap.action_add_event(actionName, newInputKey);
		else:
			var eventList : Array[InputEvent] = InputMap.action_get_events(action);
			if(eventList.size()>0 && eventList[0] is InputEventKey):
				keycode = (eventList[0] as InputEventKey).physical_keycode;
		super(actionName, newPrettyName, c);
		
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
class SettingProjectSettings extends Settings.Setting:
	var settingName : StringName = &"";
	func _init(projectSettingIdentifier : StringName, prettyName : StringName, c : CATEGORY, newArgs : Dictionary[StringName, Variant] = {}) -> void:
		settingName = projectSettingIdentifier;
		super(projectSettingIdentifier, prettyName, c, newArgs);
	func getData() -> Variant:
		return ProjectSettings.get_setting(settingName);
	func setData(v : Variant)->void:
		ProjectSettings.set_setting(settingName, v);

	

class SettingsController extends MarginContainer:
	const SZ_MARGIN : int = 5;
	var hbox : HBoxContainer;
	var setting : Setting;
	var label : RichTextLabel;
	var subControl : Control;
	var defaultButton : Button;
	func _init(displayName : StringName, newSetting : Setting, args : Dictionary[StringName, Variant]) -> void:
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
		## Generate the subcontrol
		if (setting is SettingDropdown):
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
		else: ## Default setting
			match typeof(setting.data):
				TYPE_INT:
					subControl = newSpinBox(setting, data);
				TYPE_FLOAT:
					subControl = newSpinBox(setting, data);
				TYPE_BOOL:
					subControl = Button.new();
					(subControl as Button).toggle_mode = true;
					(subControl as Button).toggled.connect(setting.setData);
					(subControl as Button).toggled.connect(updateDisplay);
					(subControl as Button).button_pressed = setting.data;
		for key : StringName in args.keys():
			if subControl.get(key)!=null:
				subControl.set(key, args.get(key));
		updateDisplay();
		subControl.size_flags_horizontal = Control.SIZE_EXPAND_FILL;
		subControl.size_flags_stretch_ratio = 8;
		hbox.add_child(subControl);
		
		defaultButton = Button.new();
		defaultButton.text = &"Default";
		defaultButton.pressed.connect(setDefault);
		hbox.add_child(defaultButton);
	func newSpinBox(newSetting : Setting, data : Variant = null)-> SpinBox:
		if (data == null):
			data = newSetting.getData();
		var s : SpinBox = SpinBox.new();
		s.alignment = HORIZONTAL_ALIGNMENT_CENTER;
		s.value = data;
		s.select_all_on_focus = true;
		s.value_changed.connect(setting.setData);
		return s;
	## Set default for [member object] and update the displays
	func setDefault() -> void:
		setting.setDefault();
		updateDisplay();
	func updateDisplay(_discard : Variant = null) -> void:
		if(setting is SettingDropdown):
			(subControl as OptionButton).select(setting.data as int);
		elif(setting is SettingKeymap):
			(subControl as KeymapButton).setKeyText();
		else:
			match typeof(setting.data):
				TYPE_INT:
					(subControl as SpinBox).value = setting.data;
					(subControl as SpinBox).step = 1;
				TYPE_FLOAT:
					(subControl as SpinBox).value = setting.data;
				TYPE_BOOL:
					(subControl as Button).button_pressed = setting.data;
					(subControl as Button).text = str(setting.data as bool);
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


class SettingsContainer extends Panel:
	var tabContainer : TabContainer;
	const ANCHORS_TABCONTAINER : PackedFloat32Array = [0.1,0.1,0.9,0.9];
	var tabs : Array[ScrollContainer];
	var tabsVboxes : Array[VBoxContainer];
	var controls : Array[Array];
	func _init() -> void:
		name = &"SettingsPanel";
		process_mode = Node.PROCESS_MODE_ALWAYS;
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);
		
		controls.resize(Settings.CATEGORY.size());
		
		tabContainer = TabContainer.new();
		add_child(tabContainer);
		for i : int in 4:
			tabContainer.set_anchor(i, ANCHORS_TABCONTAINER[i]);
		tabs.resize(Settings.CATEGORY.size());
		tabsVboxes.resize(Settings.CATEGORY.size());
		for i: int in Settings.CATEGORY.size():
			tabs[i] = (ScrollContainer.new());
			(tabs[i] as ScrollContainer).follow_focus = true;
			tabs[i].focus_behavior_recursive=Control.FOCUS_BEHAVIOR_ENABLED;
			tabs[i].name = (CATEGORY.keys()[i] as String).to_pascal_case();
			tabContainer.add_child(tabs[i]);
	
			tabsVboxes[i] = VBoxContainer.new();
			tabs[i].add_child(tabsVboxes[i]);
			tabsVboxes[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL;
	func registerSetting(newName : StringName, c : CATEGORY, newSetting : Setting, args : Dictionary[StringName, Variant])->void:
		var newController : SettingsController = SettingsController.new(newName, newSetting, args)
		tabsVboxes[c].add_child(newController);
		controls[c].push_back(newController);
	## current tab is known as tabContainer.current_tab
	var focusRow : int = -1;
	var focusCol : int = 0;
	func _input(event: InputEvent) -> void:
		if(event.is_action_pressed(&"ui_cancel")&&GlobalControl.root.gui_get_focus_owner()!=null):
			focusRow = -1;
			focusCol = 0;
			GlobalControl.root.gui_release_focus();
			GlobalControl.root.set_input_as_handled();
		if(event.is_action_pressed(&"ui_left", true)||event.is_action_pressed(&"move_left", true)):
			select(-1,0)
			GlobalControl.root.set_input_as_handled();
		elif(event.is_action_pressed(&"ui_right", true)||event.is_action_pressed(&"move_right", true)):
			select(1, 0)
			GlobalControl.root.set_input_as_handled();
		elif(event.is_action_pressed(&"ui_down", true)||event.is_action_pressed(&"move_back", true)):
			select(0, -1)
			GlobalControl.root.set_input_as_handled();
		elif(event.is_action_pressed(&"ui_up", true)||event.is_action_pressed(&"move_forward", true)):
			select(0, 1)
			GlobalControl.root.set_input_as_handled();
	func select(dx : int, dy : int)->void:
		print("[%s, %s]+[%s, %s]"%[focusRow, focusCol, dx, dy])
		focusCol+=dx;
		if(dx>0&&focusRow==-1):
			tabContainer.select_next_available();
			focusCol = 0;
			GlobalControl.root.gui_release_focus();
		elif(dx<0&&focusRow==-1):
			tabContainer.select_previous_available();
			focusCol = 0;
			GlobalControl.root.gui_release_focus();
		if(focusCol<0||1<focusCol):
			focusCol = 0;
			focusRow = -1;
			GlobalControl.root.gui_release_focus();
		focusRow = clamp(focusRow-dy, -1, controls[tabContainer.current_tab].size()-1)
		if(focusRow!=-1):
			var subControl : Control = (controls[tabContainer.current_tab][focusRow] as SettingsController).subControl;
			if(focusCol == 0):
				if(subControl is SpinBox):
					(subControl as SpinBox).get_line_edit().grab_focus();
				else:
					subControl.grab_focus()
			else:
				(controls[tabContainer.current_tab][focusRow] as SettingsController).defaultButton.grab_focus(false);
		else:
			GlobalControl.root.gui_release_focus();
		print("=[%s, %s]"%[focusRow, focusCol])
## Visually update every setting in every category.
static func visualUpdateAll() -> void:
	for i : int in settingsContainerInstance.tabsVboxes.size():
		for s : SettingsController in settingsContainerInstance.tabsVboxes[i].get_children():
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
