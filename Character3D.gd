## Defines a [Node3D] representing a character in 3D space.
@abstract class_name Character3D extends Node3D

var cameraRig : Cameras.CameraRigCharacter3D;
var interactColliderManual : Area3D;

func _init() -> void:
	cameraRig = Cameras.CameraRigCharacter3D.new(self);
	##TODO Finish
	
