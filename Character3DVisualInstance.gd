## Defines the visual instance for a character.
class_name Character3DVisualInstance extends Node3D
## The parent of this instance. Control rotation states based off of this body.
var rigidBody : RigidBody3DCharacter;

## Define and initialize this body, then add self as child of the new rigid body.
func _init(newRigidBody : RigidBody3DCharacter) -> void:
	rigidBody = newRigidBody;
	rigidBody.physicsStateChanged.connect(physicsStateChange);
	var mesh : MeshInstance3D = MeshInstance3D.new();
	var shape : CapsuleMesh = CapsuleMesh.new();
	mesh.mesh = shape;
	shape.height = 2;
	shape.radius = 0.5;
	var lightBall : MeshInstance3D = MeshInstance3D.new();
	lightBall.mesh = SphereMesh.new();
	var light : OmniLight3D = OmniLight3D.new();
	light.add_child.call_deferred(lightBall)
	add_child.call_deferred(mesh);
	add_child.call_deferred(light);
	light.position = Vector3(1,0,0)
	newRigidBody.add_child.call_deferred(self);

## Maximum walking rotation speed in radians per second
const WALKROTATIONSPEED : float = 2*PI;
func _process(delta: float) -> void:
	match rigidBody.physicsState:
		RigidBody3DCharacter.PHYSICSSTATE.WALK:
			var velocityDecompositionBasis : Basis = Basis(
				rigidBody.upDir.cross(basis.z),
				rigidBody.upDir,
				basis.z
			)
			var velocityDecompositionV3 : Vector3 = rigidBody.frameVelocity*velocityDecompositionBasis;
			if(!(is_zero_approx(velocityDecompositionV3.x)&&is_zero_approx(velocityDecompositionV3.z))):
				quaternion = Quaternion(rigidBody.upDir, clamp(Vector3.MODEL_FRONT.signed_angle_to(velocityDecompositionV3.slide(velocityDecompositionBasis.y).normalized(), velocityDecompositionBasis.y), -WALKROTATIONSPEED*delta, WALKROTATIONSPEED*delta) as float)*quaternion;
		RigidBody3DCharacter.PHYSICSSTATE.CLIMB:
			basis.z = -rigidBody.wallNormal;
			basis.x = rigidBody.upDir.cross(basis.z).normalized();
			basis.y = basis.z.cross(basis.x).normalized();
	rigidBody.DebugLabel.text+="\nBasis %s\nMBasis %s"%[basis, basis.get_scale()];
## Force update the body when this occurs
func physicsStateChange(state : RigidBody3DCharacter.PHYSICSSTATE)->void:
	match state:
		RigidBody3DCharacter.PHYSICSSTATE.WALK:
			basis.y = rigidBody.upDir;
			basis.z = basis.x.cross(basis.y)
