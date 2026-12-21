## Defines a physically-controlled character for use with Jolt Physics.
@abstract class_name RigidBody3DCharacter extends RigidBody3D
@export var DebugLabel : RichTextLabel;
## TODO Consider making players if necessary? var player : Player;
## CameraRig used for motion
var cameraRig : Cameras.AbstractCameraRig3D;
var physicsCollider : CollisionShape3D;
var visualInstance : MeshInstance3D;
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
#TODO MOVE VARIABLES ELSEWHERE
const COLLIDERHEIGHT : float = 2;
const WALLTHRESHOLD : float = 0.8;
const WALLGRABTIME : float = 0.01;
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
	var wallDotIntentMax : float = 0.0;
	var wallIndex : int = -1;
	var localNormal : Vector3 = Vector3.ZERO;
	var localNormalDotUp : float = 0.0;
	## For wall detection.
	var localNormalDotIntent : float = 0.0;
	
	for i : int in colliderCount:
		collider = state.get_contact_collider_object(i);
		localNormal = state.get_contact_local_normal(i);
		localNormalDotUp = localNormal.dot(upDir);
		localNormalDotIntent = -localNormal.dot(moveIntentCamera);
		
		var contactVerticalFraction : float = (state.get_contact_local_position(i)-global_position).dot(upDir)/(COLLIDERHEIGHT/2.0);
		## Ground detection
		## Local normal must be within certain angle range, must beat the record for flatness, and must occur low on our own collider.
		if(localNormalDotUp>GROUNDTHRESHOLD && localNormalDotUp>groundDotUpMax && contactVerticalFraction < -0.8):
			## TODO Also validate that the ground contact point is low on our own collider
			groundDotUpMax = localNormalDotUp;
			groundIndex = i;
			## TODO Check if the contact fraction is in an acceptable range = mid body
		elif(localNormalDotIntent>WALLTHRESHOLD && localNormalDotIntent > wallDotIntentMax):
			wallIndex = i;
			wallDotIntentMax = localNormalDotIntent;
	if(wallIndex!=-1): ## We touched a valid wall
		collider = state.get_contact_collider_object(wallIndex);
		if(wallCollider!=collider):
			wallTouchTime=0;
			wallCollider = collider;
		else:
			wallTouchTime+=state.step;
			if(wallTouchTime > WALLGRABTIME):
				changeState(PHYSICS_STATE.CLIMB, state, true); ##TODO Immediately grab the wall and end walk processing
				return;
	else: ## We did not touch a valid wall, reset everything
		wallCollider = null;
		wallTouchTime = 0.0;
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
		forceExertable = 2*mass*frictionC*normalVelocity.length()/state.step;
		##TODO Here instead of immediately applying friction, let the residual surface velocity be included as part of our walking intent, and only apply damping in the shear velocity direction.
		## TODO Insert ground walking HERE
	
	##TODO methods to slow down/speed up current maximum velocity and acceleration
	if(pressJump):
		pressJump = false;
		if (-1!=groundIndex):
			state.apply_central_impulse(upDir*jumpImpulse); ## Jump straight up, not in the direction of the ground normal.
			
	## Resultant final force from directional input and friction
	var netForce : Vector3 = Vector3.ZERO;
	var groundAdjustedBasis : Basis = Basis(cameraReferenceBasis.x.slide(groundNormal).normalized(), upDir, cameraReferenceBasis.z.slide(groundNormal).normalized());
	var moveIntent : Vector3 = groundAdjustedBasis*rawInput3;
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	## This should give the velocity in the appropriate basis directions.
	## Let y be the velocity in the normal direction
	## Let z be the velocity in the plane projected to the intent
	## Let x be the shear velocity in the plane
	var frameVelocityDecomposition : Basis = Basis();
	frameVelocityDecomposition.z = Vector3.ZERO;
	frameVelocityDecomposition.y = frameVelocity.project(groundNormal);
	if(!(moveIntent.is_zero_approx())):
		frameVelocityDecomposition.z = (frameVelocity-frameVelocityDecomposition.y).project(moveIntent);
	frameVelocityDecomposition.x = frameVelocity - frameVelocityDecomposition.y - frameVelocityDecomposition.z;
	
	##Only apply horizontal braking if the object is grounded
	if(groundIndex!=-1):# Perpendicular antidrift		
		netForce += -(frameVelocityDecomposition.x.normalized())*min(forceExertable, mass*frameVelocityDecomposition.x.length()/state.step);
	##TODO Review if this is needed. 
	##Apply extra force in case you are trying to rapidly reverse direction.
	#if(frameVelocityDecomposition.z.dot(moveIntent)<0):
	#	netForce += moveIntent*min(forceExertable, mass*frameVelocityDecomposition.z.length()/state.step);
	##Direct force
	netForce += moveIntent*min(forceExertable, mass*(GROUNDWALKSPEEDMAX-frameVelocityDecomposition.z.length())/state.step);
	DebugLabel.text = "Cam %s\nGroundAdjustedBasis %s\nFrameDecompositionV %s\nMI %s\nfE%s\nf %s\n||f|| %s"%[cameraReferenceBasis, groundAdjustedBasis, frameVelocityDecomposition, moveIntent, forceExertable, netForce, netForce.length()]
	state.apply_central_force(netForce)

const WALLCLIMBMAXIMUMANGLE : float = 0.8;
const WALLCLIMBMAXSPEED : float = 1.0;
func stateClimb(state : PhysicsDirectBodyState3D)->void:
	## TODO Implement
	var colliderCount : int = state.get_contact_count();
	var collider : Object;
	var wallNormal : Vector3 = Vector3.ZERO;
	var localVelocity : Vector3 = state.linear_velocity;
	var normalDotVelocity : float = 0.0;
	var normalDotVelocityMax : float = -2.0;
	var normalDotUp : float = 0.0;
	var wallIndex : int = -1;
	var friction : float = 0.0;
	## Where, relatively, on the collider are we touching this wall?
	var colliderIntersectFraction : float = 0.0;
	## Search for the wall that meets these criteria:
	## most normal to local velocity
	## is climbable
	## has a contact point in valid grab positions
	## TODO Track valid floors as well. If you touch a valid floor and are holding "down", interpret as a need to dismount the wall.
	for i : int in colliderCount:
		collider = state.get_contact_collider_object(i);
		wallNormal = state.get_contact_local_normal(i);
		## TODO Validate that the collider is a legally climbable wall by parameter
		normalDotVelocity = localVelocity.dot(wallNormal);
		## Check conditions
		colliderIntersectFraction = (state.get_contact_local_position(i)-global_position).dot(upDir)/COLLIDERHEIGHT;
		normalDotUp = abs(upDir.dot(wallNormal));
		## Wall validation
		if(!(normalDotUp > WALLCLIMBMAXIMUMANGLE) &&  normalDotVelocity>normalDotVelocityMax && -0.8<colliderIntersectFraction && colliderIntersectFraction < 0.8):
			wallIndex = i;
			normalDotVelocityMax = normalDotVelocity;
	if(wallIndex == -1): ##No wall was touched
		wallCollider = null;
		changeState(PHYSICS_STATE.WALK, state, true);
		return;
	## A valid wall was touched.
	wallCollider = state.get_contact_collider_object(wallIndex);
	if(collider is RigidBody3D):
		friction = getFinalFriction(physics_material_override, (collider as RigidBody3D).physics_material_override);
	else: ## it is a staticbody3d
		friction = getFinalFriction(physics_material_override, (collider as StaticBody3D).physics_material_override);
	var wallStateRID : RID = state.get_contact_collider(wallIndex)
	
	wallNormal = state.get_contact_local_normal(wallIndex);
	var referenceVelocity : Vector3 = state.get_contact_collider_velocity_at_position(wallIndex);
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	
	var wallMoveBasis : Basis = Basis();
	wallMoveBasis.x = upDir.cross(wallNormal);
	wallMoveBasis.y = -wallNormal;
	wallMoveBasis.z = wallNormal.cross(wallMoveBasis.x);
	var rawInput2 : Vector2 = Vector2.ZERO;
	if(canInputDirection):
		rawInput2 = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_back", &"move_forward"));
	rawInput2 = libvector.SquareToCircle_EllipticMap2D(rawInput2);
	var rawInput3 : Vector3 = Vector3(rawInput2.x, 0, rawInput2.y);
	var intendedMotion : Vector3 = wallMoveBasis*rawInput3;
		
	## Let this decomposition be as follows:
	## x = velocity in the plane of the wall that is not in the intended motion direction
	## y = velocity that is not in the plane of the wall
	## z = velocity in the plane of the wall that is in the intended motion direction
	var frameVelocityDecomposition : Basis = Basis();
	frameVelocityDecomposition.y = frameVelocity.project(wallNormal);
	frameVelocityDecomposition.z = Vector3.ZERO;
	if(!intendedMotion.is_zero_approx()):
		frameVelocityDecomposition.z = (frameVelocity-frameVelocity.project(wallNormal)).project(intendedMotion);
	frameVelocityDecomposition.x = frameVelocity - frameVelocityDecomposition.y - frameVelocityDecomposition.z;
	
	## TODO Remove magic constant
	var forceExertable : float = friction*2*mass/state.step;
	var netForce : Vector3 = Vector3();
	## Towards wall component
	netForce+=wallMoveBasis.y*forceExertable*0.1*frameVelocity.length();
	## Braking component
	netForce += -(frameVelocityDecomposition.x.normalized())*min(forceExertable, mass*frameVelocityDecomposition.x.length()/state.step);
	## Intended motion
	netForce += intendedMotion*min(forceExertable, mass*(WALLCLIMBMAXSPEED-frameVelocityDecomposition.z.length())/state.step);
	state.apply_central_force(netForce);
	DebugLabel.text = "WallNormal %s\nWallMoveBasis %s\nFrameVelocityD %s\nIntendedMotion %s\nNetForce %s\nFE %s"%[wallNormal, wallMoveBasis, frameVelocityDecomposition, intendedMotion, netForce, forceExertable]
	## TODO Every frame, update the rotation of the collider and visual mesh to face the wall.
	#var wallQuat : Quaternion = Quaternion(wallMoveBasis.x, wallNormal.dot(upDir));
	#if(visualInstance!=null):
	#	visualInstance.quaternion = wallQuat;
	#if(physicsCollider!=null):
	#	physicsCollider.quaternion = wallQuat;
	#pass
	
enum PHYSICS_STATE {
	WALK = 0,
	CLIMB = 2
}
var physicsState : int = PHYSICS_STATE.WALK;
## Change state, set defaults, and optionally do one frame of processing in that state.
func changeState(newState : int, state : PhysicsDirectBodyState3D = null, immediatelyProcess : bool = false, ) -> void:
	DebugLabel.text = &"";
	match(newState):
		PHYSICS_STATE.WALK:
			gravity_scale=1.0;
			pressJump = false;
			## TODO Function to set visual/collider rotation
			if(visualInstance!=null):
				visualInstance.quaternion = Quaternion();
			if(physicsCollider!=null):
				physicsCollider.quaternion = Quaternion();
			if(immediatelyProcess):
				stateWalk(state)
		PHYSICS_STATE.CLIMB:
			gravity_scale=0.0;
			if(immediatelyProcess):
				stateClimb(state);
		_:
			## Bad or custom state. Do nothing
			return;
	physicsState = newState;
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
	match physicsState:
		PHYSICS_STATE.WALK:
			stateWalk(state);
		PHYSICS_STATE.CLIMB:
			stateClimb(state);
