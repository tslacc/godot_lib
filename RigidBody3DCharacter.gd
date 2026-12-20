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
## Can the player currently input WASD to move?
var canInputDirection : bool = true;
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
## w = mgh, t = time to apex
## h = known = gt^2/2
## v(max) = gt
## t = sqrt(2h/g)
## v = g*sqrt(2h/g)
## j = mgsqrt(2h/g)
## TODO Recalculate jump impulse live
var jumpImpulse : float = calculateImpulseJumpMagnitude(1, 9.8);
var cameraReferenceBasis : Basis;
var groundNormal : Vector3 = Vector3.ZERO;
var wallCollider : Object;
var wallTouchTime : float = 0.0;
## TODO move this to external library
func calculateImpulseJumpMagnitude(h : float, g : float)->float:
	return mass*g*sqrt(2*h/9.8);
## Now we must now also consider the ground. Select a single collider as the ground, and from the surface velocity wrt that ground collider, apply walking force.
## You can also do friction for ANY objects we happen to be touching.
## TODO Use this function to track walls that we're touching as well.
## TODO Keep a list of every potentially intended wall via signal? 
## TODO Consider the friction force as intentional by the player? i.e. using friction to "catch up" to the platform takes away from the exertable force in the walk step. After surface velocity lines up, then the player should be able to walk normally again.
## TODO Aerial input walking
func stateWalk(state : PhysicsDirectBodyState3D)->void:
	## Reset states
	groundNormal = upDir;
	var forceExertable : float = 0.0;
	## Set up repeating variables
	var colliderCount : int = state.get_contact_count();
	var collider : Object;
	## By definition, normal velocity should be positive. We only need to search for the normal velocity with the highest length.
	## At the same time, we can also search for the ground.
	## Allocate some temporary variables.
	## TODO expose this variable as export
	const GROUNDTHRESHOLD : float = 0.7;
	
	var referenceVelocity : Vector3 = Vector3.ZERO;
	var normalVelocity : Vector3 = Vector3.ZERO;
	
	## Get the user's inputs
	## User's current input axis
	var rawInput2 : Vector2 = Vector2.ZERO;
	if(canInputDirection):
		rawInput2 = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_back", &"move_forward"));
	rawInput2 = libvector.SquareToCircle_EllipticMap2D(rawInput2);
	var rawInput3 : Vector3 = Vector3(rawInput2.x, 0, rawInput2.y);
	var moveIntentCamera : Vector3 = cameraReferenceBasis*rawInput3;
	
	var groundDotUpMax : float = 0.0;
	var groundIndex : int = -1;
	var localNormal : Vector3 = Vector3.ZERO;
	var localNormalDotUp : float = 0.0;
	## For wall detection.
	var localNormalDotIntent : float = 0.0;
	#TODO MOVE VARIABLES ELSEWHERE
	const COLLIDERHEIGHT : float = 2;
	const WALLTHRESHOLD : float = 0.8;
	const WALLGRABTIME : float = 1.0;
	for i : int in colliderCount:
		collider = state.get_contact_collider_object(i);
		localNormal = state.get_contact_local_normal(i);
		localNormalDotUp = localNormal.dot(upDir);
		localNormalDotIntent = localNormal.dot(moveIntentCamera);
		
		var contactVerticalFraction : float = (state.get_contact_local_position(i)-global_position).dot(upDir)/(COLLIDERHEIGHT/2.0);
		## Ground detection
		## Local normal must be within certain angle range, must beat the record for flatness, and must occur low on our own collider.
		if(localNormalDotUp>GROUNDTHRESHOLD && localNormalDotUp>groundDotUpMax && contactVerticalFraction < -0.8):
			## TODO Also validate that the ground contact point is low on our own collider
			groundDotUpMax = localNormalDotUp;
			groundIndex = i;
		elif(localNormalDotIntent>WALLTHRESHOLD):
			if(collider == wallCollider): # We are still touching the same wall and actively moving towards it
				wallTouchTime+=state.step;
				if(wallTouchTime > WALLGRABTIME):
					## TODO Make a state enum
					changeState(2, true);
					return; ##Exit processing and begin wall processing instead
	if(groundIndex != -1): ## Something may be valid ground
		collider = state.get_contact_collider_object(groundIndex);
		localNormal = state.get_contact_local_normal(groundIndex);
		## NOTE For use outside this function, if necessary
		groundNormal = localNormal;
		referenceVelocity = state.get_contact_collider_velocity_at_position(groundIndex);
		var jointVelocity : Vector3 = state.get_contact_local_velocity_at_position(groundIndex) - referenceVelocity;
		normalVelocity = jointVelocity.project(localNormal);
		var frictionC : float = 0.0;
		if(collider is RigidBody3D):
			frictionC = getFinalFriction(physics_material_override, (collider as RigidBody3D).physics_material_override);
		else: ## it is a staticbody3d
			frictionC = getFinalFriction(physics_material_override, (collider as StaticBody3D).physics_material_override);
		### Apply the lesser force: that of friction, or that which is enough to match the speed of the surface velocities.
		## Goal is to match the surface velocity.
		## First, we assert that we can exert up to this much force as a result of friction without slipping.
		forceExertable = 3*mass*frictionC*normalVelocity.length()/state.step;
		##TODO Here instead of immediately applying friction, let the residual surface velocity be included as part of our walking intent, and only apply damping in the shear velocity direction.
		## TODO Insert ground walking HERE
	## Resultant final force
	var netForce : Vector3 = Vector3.ZERO;
	var groundAdjustedBasis : Basis = Basis(cameraReferenceBasis.x.slide(groundNormal).normalized(), upDir, cameraReferenceBasis.z.slide(groundNormal).normalized());
	## TODO Redo ground walking moveIntent
	var moveIntent : Vector3 = groundAdjustedBasis*rawInput3;
	## TODO recheck that referenceVelocity and not shear velocity is intended here
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	## This should give the velocity in the appropriate basis directions.
	var frameVelocityDecomposition : Basis = Basis();
	frameVelocityDecomposition.z = Vector3.ZERO;
	frameVelocityDecomposition.y = frameVelocity.project(groundNormal);
	if(!(moveIntent.is_zero_approx())):
		frameVelocityDecomposition.z = (frameVelocity-frameVelocityDecomposition.y).project(moveIntent);
	frameVelocityDecomposition.x = frameVelocity - frameVelocityDecomposition.y - frameVelocityDecomposition.z;
	##TODO methods to slow down/speed up current maximum velocity and acceleration
	##Jump handler
	if(pressJump):
		pressJump = false;
		if (-1!=groundIndex):
			state.apply_central_impulse(upDir*jumpImpulse);
	##Only apply horizontal braking if the object is grounded
	if(groundIndex!=-1):
		#Perpendicular antidrift
		## Force vector is at max forceExertable
		#forceV = min(forceExertable, mass*abs(frameVelocityDecomposition.x)/state.step)
		
		netForce += -(frameVelocityDecomposition.x.normalized())*min(forceExertable, mass*abs(frameVelocityDecomposition.x.length())/state.step);
	##Inline antidrift inline force, in case you happen to be braking rapidly
	##TODO Evaluate: is this needed?
	#if(frameVelocityDecomposition.z<=0):
	#	netForce += mass*(moveIntentBasis.z)*min(forceExertable*moveIntent.length(), -(frameVelocityDecomposition.z)/state.step);
	##Direct force
	## TODO Recompute to make sure this doesn't exceed fE
	netForce += moveIntent*min(forceExertable, mass*(GROUNDWALKSPEEDMAX-frameVelocityDecomposition.z.length())/state.step);
	DebugLabel.text = "Cam %s\nGroundAdjustedBasis %s\nFrameDecompositionV %s\nMI %s\nfE%s\nf %s\n||f|| %s"%[cameraReferenceBasis, groundAdjustedBasis, frameVelocityDecomposition, moveIntent, forceExertable, netForce, netForce.length()]
	state.apply_central_force(netForce)

func stateClimb(state : PhysicsDirectBodyState3D)->void:
	## TODO Implement
	var colliderCount : int = state.get_contact_count();
	var collider : Object;
	var wallNormal : Vector3 = Vector3.ZERO;
	## Current wall should be wallCollider from the previous step.
	## On every step we must
	## Exert damping force based on reference frame and the shear of intent
	## Apply a new force based on actual intent
	## WallMoveBasis is : the "left/right" direction, the "up/down" direction, and the "into the wall" direction, which is always zero.
	var wallMoveBasis : Basis = Basis();
	wallMoveBasis.x = upDir.cross(wallNormal);
	wallMoveBasis.y = wallNormal.cross(wallMoveBasis.x);
	
	var rawInput2 : Vector2 = Vector2.ZERO;
	if(canInputDirection):
		rawInput2 = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_back", &"move_forward"));
	rawInput2 = libvector.SquareToCircle_EllipticMap2D(rawInput2);
	var rawInput3 : Vector3 = Vector3(rawInput2.x, 0, rawInput2.y);
	var intendedMotion : Vector3 = wallMoveBasis*rawInput3;
	## TODO Get reference velocity from the current wall
	var referenceVelocity : Vector3;
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	## Let this decomposition be as follows:
	## x = velocity in the plane of the wall that is not in the intended motion direction
	## y = velocity that is not in the plane of the wall
	## z = velocity in the plane of the wall that is in the intended motion direction
	var frameVelocityDecomposition : Basis = Basis();
	frameVelocityDecomposition.y = frameVelocity.project(wallNormal);
	frameVelocityDecomposition.z = (frameVelocity-frameVelocity.project(wallNormal));
	if(!intendedMotion.is_zero_approx()):
		frameVelocityDecomposition.z = frameVelocityDecomposition.z.project(intendedMotion);
	frameVelocityDecomposition.x = frameVelocity - frameVelocityDecomposition.y - frameVelocityDecomposition.z;
	
	
	pass
func changeState(newState : int, immediatelyProcess : bool = false) -> void:
	## TODO Implement
	pass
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
			return b.friction;
		return a.friction;
	if(a.rough && b.rough):
		return max(a.friction, b.friction);
	elif(a.rough):
		return a.friction;
	elif(b.rough):
		return b.friction;
	else:
		return min(a.friction, b.friction);
		
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	stateWalk(state);
