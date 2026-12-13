## Defines the cameras used by the game.
@abstract class_name Cameras extends RefCounted

## A default 3d camera. TODO Fill with stuff
class Camera3DCharacter extends Camera3D:
	pass

@abstract class AbstractCameraRig3D extends SpringArm3D:
	var camera : Camera3D;
	var subject : Node3D;
	func _init(newCamera : Camera3D, newSubject: Node3D) -> void:
		camera = newCamera;
		add_child(camera);
		subject = newSubject;

	func _process(_delta: float) -> void:
		if(subject!=null && subject.is_inside_tree()):
			position = subject.position;

## Intended to handle Springarm3D nodes.
class CameraRigCharacter3D extends AbstractCameraRig3D:
	var inputVec : Vector2;
	func _ready() -> void:
		shape = SphereShape3D.new();
		spring_length = 5.0;

	func _unhandled_input(event: InputEvent) -> void:
		if(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
			return;
		if(! (event is InputEventMouseMotion)):
			return;
		else:
			inputVec = (event as InputEventMouseMotion).screen_relative;
			rotation.y = rotation.y-inputVec[0]*0.001;
			rotation.x = clamp(rotation.x-inputVec[1]*0.001, -PI/2, PI/2);

static var invertVertical : bool = false;
static func global_init() -> void:
	invertVerticalObj.new("Invert Vertical", Settings.CATEGORY.CAMERA);
	foo.new("DropdownOption", Settings.CATEGORY.GAME)
class invertVerticalObj extends Settings.SettingStandard:
	func getData() -> bool:
		return Cameras.invertVertical;
	func setData(v : Variant) -> void:
		Cameras.invertVertical = v as bool;
class foo extends Settings.SettingDropdown:
	var internal : int = 0;
	func getData() -> int:
		return internal;
	func setData(v : Variant) -> void:
		internal = v as int;
	func getOptions() -> PackedStringArray:
		return ["Option1", "Option2", "Another option", "A very long option that might be a little too long for this box"]
