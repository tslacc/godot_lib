## Defines a [Node] representing a character in physical space.
class_name Character3D extends Node

var cameraRig : Cameras.CameraRigCharacter3D;
var physicsBody : PhysicsBody3D;
var visualInstance : Node3D;
var interactColliderAutomatic : Area3D;

func _init()->void:
	name = &"Character3D";
	visualInstance = getVisualInstance();
	cameraRig = Cameras.CameraRigCharacter3D.new();
	physicsBody = RigidBody3DCharacter.new(cameraRig, visualInstance, 50, 2, 0.5)
	## TODO Make the camera subject something controlled by the Character3D
	cameraRig.subject = physicsBody;
	interactColliderAutomatic = Area3D.new();
	interactColliderAutomatic.collision_mask = 1<<8;
	interactColliderAutomatic.add_child.call_deferred(getInteractCollider());
	interactColliderAutomatic.area_entered.connect(touchCollectible);
	physicsBody.add_child.call_deferred(interactColliderAutomatic);
	add_child.call_deferred(cameraRig);
	add_child.call_deferred(physicsBody);;
## TODO Temp func for testing, update with real visuals later
func getVisualInstance() -> MeshInstance3D:
	var result : MeshInstance3D = MeshInstance3D.new();
	var shape : CapsuleMesh = CapsuleMesh.new();
	result.mesh = shape;
	shape.height = 2;
	shape.radius = 0.5;
	return result;
func getInteractCollider() -> CollisionShape3D:
	var result : CollisionShape3D = CollisionShape3D.new();
	var shape : CylinderShape3D = CylinderShape3D.new();
	shape.height = 2;
	shape.radius = 1;
	result.shape = shape;
	return result;
func touchCollectible(area : Area3D)->void:
	## This object should be the child of a RigidBody.
	## Mark as collected and destroy the object.
	if(area.get_parent()!=null&&area.get_parent().get_parent()!=null):
		assert(area.get_parent().get_parent() is ActorCollectible3D_Touch)
		(area.get_parent().get_parent() as ActorCollectible3D_Touch).collect();

func _input(event: InputEvent) -> void:
	if(event.is_action_pressed(&"ui_cancel")):
		Player.requestPauseMenu(true);
		GlobalControl.root.set_input_as_handled();
	elif(event.is_action_pressed(&"debug7")):
		print("Saving config %s"%[get_stack()])
		Settings.writeToFile();
	elif(event.is_action_pressed(&"debug8")):
		print("Loading config %s"%[get_stack()])
		Settings.loadFromFile();
