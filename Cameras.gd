## Defines the cameras used by the game.
@abstract class_name Cameras extends RefCounted

static var Camera3DCharacterList : Array[Camera3DCharacter] = [];
static var AbstractCameraRig3DList : Array[AbstractCameraRig3D] = [];
## A default 3d camera. TODO Fill with stuff
class Camera3DCharacter extends Camera3D:
	func _init() -> void:
		Cameras.Camera3DCharacterList.append(self);

@abstract class AbstractCameraRig3D extends SpringArm3D:
	var camera : Camera3D;
	var subject : Node3D;
	func _init(newSubject: Node3D=null) -> void:
		subject = newSubject;
		Cameras.AbstractCameraRig3DList.append(self);

	func _process(_delta: float) -> void:
		if(subject!=null && subject.is_inside_tree()):
			position = subject.position;

## Intended to handle Springarm3D nodes.
class CameraRigCharacter3D extends AbstractCameraRig3D:
	var inputVec : Vector2;
	func _init(newSubject: Node3D = null, newCamera : Camera3D = null) -> void:
		if(newCamera==null):
			camera = Cameras.Camera3DCharacter.new();
		else:
			camera = newCamera;
		add_child.call_deferred(camera);
		super(newSubject);
	func _ready() -> void:
		shape = SphereShape3D.new();
		(shape as SphereShape3D).radius=0.2
		spring_length = 5.0;
	func _process(delta: float) -> void:
		var rotateVecKey : Vector2 = delta*2048.0*Vector2(Input.get_axis(&"camera_right", &"camera_left"), Input.get_axis(&"camera_down", &"camera_up"));
		rotateVecKey[0]*=(-1 if Cameras.keyInvertHorizontal else 1)*Cameras.keySensitivityHorizontal;
		rotateVecKey[1]*=(-1 if Cameras.keyInvertVertical else 1)*Cameras.keySensitivityVertical;
		rotateCameraByVector(rotateVecKey);
		super(delta);
	func _unhandled_input(event: InputEvent) -> void:
		if(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED):
			return;
		if(event is InputEventMouseMotion):
			inputVec = (event as InputEventMouseMotion).screen_relative;
			inputVec[0] *= (-1 if Cameras.mouseInvertHorizontal else 1)*Cameras.mouseSensitivityHorizontal;
			inputVec[1] *= (-1 if Cameras.mouseInvertVertical else 1)*Cameras.mouseSensitivityVertical;
			rotateCameraByVector(inputVec);
		elif(event.is_action_pressed(&"camera_arm_shorten", true)):
			modifyCameraArmLength(-0.1);
		elif(event.is_action_pressed(&"camera_arm_lengthen", true)):
			modifyCameraArmLength(+0.1);
	func rotateCameraByVector(vec : Vector2)->void:
		rotation.y = rotation.y-vec[0]*0.001;
		rotation.x = clamp(rotation.x-vec[1]*0.001, -PI/2, PI/2);
	func modifyCameraArmLength(f : float) -> void:
		spring_length+=f;
	func resetCameraAngle() -> void:
		rotation = Vector3.ZERO;

static var mouseInvertVertical : bool = false;
static var mouseInvertHorizontal : bool = false;
static var mouseSensitivityVertical : float = 1.0;
static var mouseSensitivityHorizontal : float = 1.0;
static var keyInvertVertical : bool = false;
static var keyInvertHorizontal : bool = false;
static var keySensitivityVertical : float = 1.0;
static var keySensitivityHorizontal : float = 1.0;
static func global_init() -> void:
	Settings.SettingGDScriptProperty.new(Cameras, &"mouseInvertHorizontal", &"Mouse Invert Horizontal", Settings.CATEGORY.CAMERA);
	Settings.SettingGDScriptProperty.new(Cameras, &"mouseInvertVertical", &"Mouse Invert Vertical", Settings.CATEGORY.CAMERA);
	Settings.SettingGDScriptProperty.new(Cameras, &"mouseSensitivityVertical", &"Mouse Sensitivity Vertical", Settings.CATEGORY.CAMERA, CAMERASPEEDS);
	Settings.SettingGDScriptProperty.new(Cameras, &"mouseSensitivityHorizontal", &"Mouse Sensitivity Vertical", Settings.CATEGORY.CAMERA, CAMERASPEEDS);
	Settings.SettingGDScriptProperty.new(Cameras, &"keyInvertVertical", &"Key Invert Vertical", Settings.CATEGORY.CAMERA);
	Settings.SettingGDScriptProperty.new(Cameras, &"keyInvertHorizontal", &"Key Invert Horizontal", Settings.CATEGORY.CAMERA);
	Settings.SettingGDScriptProperty.new(Cameras, &"keySensitivityVertical", &"Key Sensitivity Vertical", Settings.CATEGORY.CAMERA, CAMERASPEEDS);
	Settings.SettingGDScriptProperty.new(Cameras, &"keySensitivityHorizontal", &"Key Sensitivity Vertical", Settings.CATEGORY.CAMERA, CAMERASPEEDS);
const CAMERASPEEDS : Dictionary[StringName, Variant] = {
	"min_value" = 0.1,
	"max_value" = 3.0,
	"step" = 0.1,
	"exp_edit" = true
}
