## Defines the cameras used by the game.
@abstract class_name Cameras extends RefCounted

## A default 3d camera. TODO Fill with stuff
class Camera3DCharacter extends Camera3D:
	pass

@abstract class AbstractCameraRig3D extends SpringArm3D:
	var camera : Camera3D;
	var subject : Node3D;
	func _init(newCamera : Camera3D, newSubject: Node3D) -> void:
		print("Abstract CameraRig init %s\n%s"%[self, get_stack()])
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
		print("CAMERA RIG READY %s"%self)
		shape = SphereShape3D.new();
		spring_length = 5.0;

	func _unhandled_input(event: InputEvent) -> void:
		if(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
			return;
		if(! (event is InputEventMouseMotion)):
			return;
		else:
			inputVec = (event as InputEventMouseMotion).screen_relative;
			inputVec[0] *= (-1 if Cameras.invertHorizontal else 1)*Cameras.amplifyHorizontal;
			inputVec[1] *= (-1 if Cameras.invertVertical else 1)*Cameras.amplifyVertical;
			rotation.y = rotation.y-inputVec[0]*0.001;
			rotation.x = clamp(rotation.x-inputVec[1]*0.001, -PI/2, PI/2);

static var invertVertical : bool = false;
static var invertHorizontal : bool = false;
static var amplifyVertical : float = 1.0;
static var amplifyHorizontal : float = 1.0;

static func global_init() -> void:
	invertVerticalObj.new(&"Invert Vertical", Settings.CATEGORY.CAMERA);
	invertHorizontalObj.new(&"Invert Horizontal", Settings.CATEGORY.CAMERA);
	amplifyVerticalObj.new(&"Vertical Sensitivity");
	amplifyHorizontalObj.new(&"Horizontal Sensitivity");
class invertVerticalObj extends Settings.SettingStandard:
	func getData() -> bool:
		return Cameras.invertVertical;
	func setData(v : Variant) -> void:
		Cameras.invertVertical = v as bool;
class invertHorizontalObj extends Settings.SettingStandard:
	func getData() -> bool:
		return Cameras.invertHorizontal;
	func setData(v : Variant) -> void:
		Cameras.invertHorizontal = v as bool;
const CAMERASPEEDS : Dictionary[StringName, Variant] = {
	"min_value" = 0.1,
	"max_value" = 3.0,
	"step" = 0.1,
	"exp_edit" = true
}
class amplifyVerticalObj extends Settings.SettingStandard:
	func _init(newName : StringName) -> void:
		super(newName, Settings.CATEGORY.CAMERA, Cameras.CAMERASPEEDS);
	func getData() -> Variant:
		return Cameras.amplifyVertical;
	func setData(v : Variant) -> void:
		Cameras.amplifyVertical = v as float;
class amplifyHorizontalObj extends Settings.SettingStandard:
	func _init(newName : StringName) -> void:
		super(newName, Settings.CATEGORY.CAMERA, Cameras.CAMERASPEEDS);
	func getData() -> Variant:
		return Cameras.amplifyHorizontal;
	func setData(v : Variant) -> void:
		Cameras.amplifyHorizontal = v as float;
