## Defines a physically-controlled character for use with Jolt Physics.
@abstract class_name RigidBody3DCharacter extends RigidBody3D
@export var DebugLabel : RichTextLabel;
## TODO Consider making players if necessary? var player : Player;
## CameraRig used for motion
var cameraRig : Cameras.AbstractCameraRig3D;
enum MOTIONMODE{
	WALK = 0,
	FLY = 1,
	CUSTOMCONTROL = 10,
}
## The current [member MOTIONMODE] of the player
var motion_mode : MOTIONMODE = MOTIONMODE.WALK;
## TODO There should be an updir variable that only updates if gravity changes
var upDir : Vector3 = Vector3.UP;
## Walking controls ========================================
##Apply to acceleration when walking
const GROUNDWALKACCELERATION : float = 100*9.8;
##Maximum walking speed (from input forces from player)
const GROUNDWALKSPEEDMAX : float = 10;
const AIRWALKACCELERATION : float = 1;
##TODO Expose variables
var walkAirDrag : float = 0.1;
var floorDetectRange : float = 0.01;
var floorDetectRangeMultiplier : float = 3;
var pressJump : bool = false;
## Impulse of jump. 
## Total time of jump = impulse/g
## Total height of jump = h = 1/2*g*impulse^2/g^2 = 1/2/g*impulse^2
## To achieve a given height, i = sqrt(2*g*h)
var jumpImpulse : float = sqrt(2*9.8*h);
const h : float = 1;
var cameraReferenceBasis : Basis;
func onGround()->bool:
	## TODO Update this: ground normal is not this
	return true;
## TODO Walk based on a state. 
## Now we must now also consider the ground. Select a single collider as the ground, and from the surface velocity wrt that ground collider, apply walking force.
## You can also do friction for ANY objects we happen to be touching.
## TODO Use this function to track walls that we're touching as well.
## TODO Consider the friction force as intentional by the player? i.e. using friction to "catch up" to the platform takes away from the exertable force in the walk step. After surface velocity lines up, then the player should be able to walk normally again.
func stateWalk(state : PhysicsDirectBodyState3D)->void:
	if(pressJump):
		pass
	var forceExertable : float = 0.0;
	var colliderCount : int = state.get_contact_count();
	var collider : Object;
	## By definition, normal velocity should be positive. We only need to search for the normal velocity with the highest length.
	## At the same time, we can also search for the ground.
	## Allocate some temporary variables.
	## TODO expose this variable as export
	const GROUNDTHRESHOLD : float = 0.7;
	var localMaxF : float = 0.0;
	var localF : float = 0.0;
	var localI : int = -1;
	var localNormal : Vector3 = Vector3.ZERO;
	var referenceVelocity : Vector3 = Vector3.ZERO;
	var normalVelocity : Vector3 = Vector3.ZERO;
	var surfaceVelocity : Vector3 = Vector3.ZERO;
	for i : int in colliderCount:
		collider = state.get_contact_collider_object(i);
		localNormal = state.get_contact_local_normal(i);
		localF = localNormal.dot(upDir);
		if(localF>GROUNDTHRESHOLD && localF>localMaxF):
			localMaxF = localF;
			localI = i;
	if(localI != -1): ## Something is valid ground
		collider = state.get_contact_collider_object(localI);
		localNormal = state.get_contact_local_normal(localI);
		referenceVelocity = state.get_contact_collider_velocity_at_position(localI);
		var jointVelocity : Vector3 = state.get_contact_local_velocity_at_position(localI) - referenceVelocity;
		normalVelocity = jointVelocity.project(localNormal);
		surfaceVelocity = jointVelocity-normalVelocity;
		var frictionC : float = 0.0;
		if(collider is RigidBody3D):
			frictionC = getFinalFriction(physics_material_override, (collider as RigidBody3D).physics_material_override);
		else: ## it is a staticbody3d
			frictionC = getFinalFriction(physics_material_override, (collider as StaticBody3D).physics_material_override);
		### Apply the lesser force: that of friction, or that which is enough to match the speed of the surface velocities.
		## Goal is to match the surface velocity.
		## First, we assert that we can exert up to this much force as a result of friction without slipping.
		forceExertable = 20*mass*frictionC*normalVelocity.length()/state.step;
		##TODO Here instead of immediately applying friction, let the residual surface velocity be included as part of our walking intent, and only apply damping in the shear velocity direction.
		## TODO Insert ground walking HERE
	## Resultant final force
	var netForce : Vector3 = Vector3.ZERO;
	## User's current input axis
	var rawInput2 : Vector2 = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_back", &"move_forward"));
	rawInput2 = libvector.SquareToCircle_EllipticMap2D(rawInput2);
	var rawInput3 : Vector3 = Vector3(rawInput2.x, 0, rawInput2.y);
	var groundAdjustedBasis : Basis = Basis(cameraReferenceBasis.x.slide(upDir).normalized(), upDir, cameraReferenceBasis.z.slide(upDir).normalized());
	var moveIntent : Vector3 = groundAdjustedBasis*rawInput3;
	## Let Z be the intended direction, Y be the up direction (camera reference y), and X be everything non-desirable
	var moveIntentBasis : Basis = Basis(upDir.cross(moveIntent).normalized(), upDir, moveIntent.normalized());
	## TODO recheck that referenceVelocity and not shear velocity is intended here
	var linearVelocityInFrame : Vector3 = state.linear_velocity - referenceVelocity;
	## This should give the velocity in the appropriate basis directions.
	var linearVelocityDecomposition : Vector3 = Vector3(linearVelocityInFrame.dot(moveIntentBasis.x), linearVelocityInFrame.dot(moveIntentBasis.y), linearVelocityInFrame.dot(moveIntentBasis.z));
	if(rawInput2.is_zero_approx()):
		moveIntentBasis.x = linearVelocityInFrame.slide(moveIntentBasis.y).normalized();
		linearVelocityDecomposition.x = linearVelocityInFrame.slide(moveIntentBasis.y).length();
	##TODO methods to slow down/speed up current maximum velocity and acceleration
	##Jump handler
	if(pressJump && true):
		## Consider arresting velocity in line with gravity?
		pressJump = false;
		## TODO Just do it as an impulse, not as a force.
		netForce+=upDir*mass*500;
	##Only apply horizontal braking if the object is grounded
	if(!(localNormal.is_zero_approx())):
		#Perpendicular antidrift
		## Force vector is at max forceExertable
		#forceV = min(forceExertable, mass*abs(linearVelocityDecomposition.x)/state.step)
		var frictionBraking : float =  min(forceExertable, mass*abs(linearVelocityDecomposition.x)/state.step);
		netForce += -moveIntentBasis.x*sign(linearVelocityDecomposition.x)*frictionBraking;
		forceExertable = forceExertable - frictionBraking;
	##Inline antidrift inline force, in case you happen to be braking rapidly
	##TODO Evaluate: is this needed?
	#if(linearVelocityDecomposition.z<=0):
	#	netForce += mass*(moveIntentBasis.z)*min(groundAntidrift*forceExertable*moveIntent.length(), -(linearVelocityDecomposition.z)/state.step);
	##Direct force
	## TODO Recompute to make sure this doesn't exceed fE
	netForce += moveIntent*min(forceExertable, mass*(GROUNDWALKSPEEDMAX-linearVelocityDecomposition.z)/state.step);
	DebugLabel.text = "Cam %s\nMVB %s\nMI %s\nfE%s\nf %s\n||f|| %s"%[cameraReferenceBasis, moveIntentBasis, moveIntent, forceExertable, netForce, netForce.length()]
	state.apply_central_force(netForce)
func _input(event: InputEvent) -> void:
	match(motion_mode):
		MOTIONMODE.WALK:
			if event.is_action_pressed(&"jump", false):
				pressJump = true;
				GlobalControl.root.set_input_as_handled()
func _physics_process(delta: float) -> void:
	cameraReferenceBasis = Basis(cameraRig.camera.global_basis.x, upDir, upDir.cross(cameraRig.camera.global_basis.x));
func setMotionMode(next : MOTIONMODE) -> void:
	match(next):
		MOTIONMODE.WALK:
			pressJump = false;
	motion_mode = next;

func getFinalFriction(a : PhysicsMaterial, b : PhysicsMaterial)->float:
	if(a==null||b==null):
		if(a==null&&b==null):
			return 0;
		elif(a==null&&b!=null):
			return b.rough;
		return a.rough;
	if(a.rough && b.rough):
		return max(a.rough, b.rough);
	elif(a.rough):
		return a.friction;
	elif(b.rough):
		return b.friction;
	else:
		return min(a.friction, b.friction);
		
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	stateWalk(state);
