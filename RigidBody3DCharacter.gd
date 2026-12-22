## Defines a physically-controlled character for use with Jolt Physics.
@abstract class_name RigidBody3DCharacter extends RigidBody3D
@export var DebugLabel : RichTextLabel;
## TODO Consider making players if necessary? var player : Player;
## CameraRig used for motion
var cameraRig : Cameras.AbstractCameraRig3D;
var physicsCollider : CollisionShape3D;
var visualInstance : MeshInstance3D;
## The current [member MOTIONMODE] of the player
var physicsState : int = PHYSICSSTATE.WALK;
enum PHYSICSSTATE {
	WALK = 0,
	CLIMB = 2
}
## Can the player currently input WASD to move?
var canInputDirection : bool = true;
## TODO There should be an updir variable that only updates if gravity changes
var upDir : Vector3 = Vector3.UP;
## Walking controls ========================================
##The walking acceleration at 1x friction.
var groundWalkAcceleration : float = 10;
##Maximum walking speed (from input forces from player)
const GROUNDWALKSPEEDMAX : float = 10;
const AIRWALKACCELERATION : float = 1;
var airMoveForce : float = mass*1.0;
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
## Cosine of the angle between VERTICAL direction and the normal of the surface.
const GROUNDWALLBORDER : float = 0.8;
const GROUNDWALLFUZZYBORDER : float = 0.05
const WALLGRABTIME : float = 0.01;
## Define a range of angles that are acceptable to grab onto based on intent direction
const WALLGRABINTENTRANGE : float = 0.8;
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
	
	## Wall and floor detection
	for i : int in colliderCount:
		collider = state.get_contact_collider_object(i);
		localNormal = state.get_contact_local_normal(i);
		localNormalDotUp = abs(localNormal.dot(upDir));
		localNormalDotIntent = -localNormal.dot(moveIntentCamera);
		
		var contactVerticalFraction : float = (state.get_contact_local_position(i)-global_position).dot(upDir)/(COLLIDERHEIGHT/2.0);
		## Ground detection
		## Local normal must be within certain angle range, must beat the record for flatness, and must occur central on our own collider.
		## TODO Remove magic constant
		if(localNormalDotUp>(GROUNDWALLBORDER-GROUNDWALLFUZZYBORDER)):
			if(localNormalDotUp>groundDotUpMax && contactVerticalFraction < -0.8): ## This is valid ground
				groundDotUpMax = localNormalDotUp;
				groundIndex = i;
		## Scan for walls
		elif(localNormalDotIntent>WALLGRABINTENTRANGE && localNormalDotIntent > wallDotIntentMax):
			## TODO Additional rules for if a wall is climbable
			if(collider is StaticBody3D || (collider is RigidBody3D && (collider as RigidBody3D).mass > mass*2)):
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
				wallNormal = state.get_contact_local_normal(wallIndex);
				changeState(PHYSICSSTATE.CLIMB, state, true); ##TODO Immediately grab the wall and end walk processing
				return;
	else: ## We did not touch a valid wall, reset everything
		wallCollider = null;
		wallTouchTime = 0.0;
	var groundAdjustedBasis : Basis;
	
	if(groundIndex != -1): ## Something may be valid ground
		collider = state.get_contact_collider_object(groundIndex);
		localNormal = state.get_contact_local_normal(groundIndex);
		## NOTE For use outside this function, if necessary
		groundNormal = localNormal;
		groundAdjustedBasis = Basis(cameraReferenceBasis.x.slide(groundNormal).normalized(), upDir, cameraReferenceBasis.z.slide(groundNormal).normalized());
		referenceVelocity = state.get_contact_collider_velocity_at_position(groundIndex);
		var jointVelocity : Vector3 = state.get_contact_local_velocity_at_position(groundIndex) - referenceVelocity;
		normalVelocity = jointVelocity.project(localNormal);
		var friction : float = 0.0;
		if(normalVelocity.dot(localNormal)<0):## Velocity is towards the surface, ok to do friction			
			if(collider is RigidBody3D):
				friction = getFinalFriction(physics_material_override, (collider as RigidBody3D).physics_material_override);
			else: ## it is a staticbody3d
				friction = getFinalFriction(physics_material_override, (collider as StaticBody3D).physics_material_override);
			## Exert force proportional to the friction on the surface.
			## By default, exert enough force to exactly overcome static friction, plus some value. 
			forceExertable = mass*friction*(normalVelocity.length()/state.step+groundWalkAcceleration);
	else: # Not on ground
		groundAdjustedBasis = cameraReferenceBasis;
	##TODO methods to slow down/speed up current maximum velocity and acceleration
	## Handle jump first, as jumping disconnects from ground
	if(pressJump):
		pressJump = false;
		if (-1!=groundIndex): #jump and disable ground on this frame
			state.apply_central_impulse(upDir*jumpImpulse); ## Jump straight up, not in the direction of the ground normal.
			groundNormal = upDir;
			groundIndex=-1;
	## Resultant final force from directional input and friction
	var netForce : Vector3 = Vector3.ZERO;
	
	## move intent adjusted for ground
	var moveIntentGround : Vector3 = groundAdjustedBasis*rawInput3;
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	## This should give the velocity in the appropriate basis directions.
	## Let y be the velocity in the normal direction
	## Let z be the velocity in the plane projected to the intent
	## Let x be the shear velocity in the plane
	var frameVelocityDecomposition : Basis = Basis();
	frameVelocityDecomposition.z = Vector3.ZERO;
	frameVelocityDecomposition.y = frameVelocity.project(groundNormal);
	if(!(moveIntentGround.is_zero_approx())):
		frameVelocityDecomposition.z = (frameVelocity-frameVelocityDecomposition.y).project(moveIntentGround);
	frameVelocityDecomposition.x = frameVelocity - frameVelocityDecomposition.y - frameVelocityDecomposition.z;
	
	##Only apply horizontal braking if the object is grounded
	if(groundIndex!=-1):# Perpendicular antidrift		
		netForce += -(frameVelocityDecomposition.x.normalized())*min(forceExertable, mass*frameVelocityDecomposition.x.length()/state.step);
		netForce += moveIntentGround*min(forceExertable, mass*(GROUNDWALKSPEEDMAX-frameVelocityDecomposition.z.length())/state.step);
	else: # no ground, aerial move mode
		netForce += moveIntentGround*airMoveForce;
	DebugLabel.text = "Cam %s\nGroundAdjustedBasis %s\nFrameDecompositionV %s\nMIG %s\nfE%s\nf %s\n||f|| %s"%[cameraReferenceBasis, groundAdjustedBasis, frameVelocityDecomposition, moveIntentGround, forceExertable, netForce, netForce.length()]
	state.apply_central_force(netForce)

const WALLCLIMBMAXSPEED : float = 1.0;
var wallNormal : Vector3 = Vector3.ZERO;
var wallMoveBasis : Basis = Basis();
func stateClimb(state : PhysicsDirectBodyState3D)->void:
	if(pressDismount):
		pressDismount = false;
		changeState(PHYSICSSTATE.WALK, state, true);
		return;
	## TODO Implement
	var colliderCount : int = state.get_contact_count();
	var collider : Object;
	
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
		if(normalDotUp < (GROUNDWALLBORDER-GROUNDWALLFUZZYBORDER) &&  normalDotVelocity>normalDotVelocityMax && -0.8<colliderIntersectFraction && colliderIntersectFraction < 0.8):
			wallIndex = i;
			normalDotVelocityMax = normalDotVelocity;
	if(wallIndex == -1): ##No wall was touched
		wallCollider = null;
		changeState(PHYSICSSTATE.WALK, state, true);
		return;
	## A valid wall was touched.
	wallCollider = state.get_contact_collider_object(wallIndex);
	if(collider is RigidBody3D):
		friction = getFinalFriction(physics_material_override, (collider as RigidBody3D).physics_material_override);
	else: ## it is a staticbody3d
		friction = getFinalFriction(physics_material_override, (collider as StaticBody3D).physics_material_override);
	
	wallNormal = state.get_contact_local_normal(wallIndex);
	var referenceVelocity : Vector3 = state.get_contact_collider_velocity_at_position(wallIndex);
	var frameVelocity : Vector3 = state.linear_velocity - referenceVelocity;
	
	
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
	
	## Tilt wall quat
	## Tilting is pivoted around the centerpoint, not the point of contact!
	var wallQuat : Quaternion = Quaternion(wallMoveBasis.x.normalized(), -upDir.dot(wallNormal));
	## The original true offset
	var contactPointOffset : Vector3  = state.get_contact_local_position(wallIndex)-global_position;
	## The offset, if it were in an unrotated (upright) collider[br]
	## We remap vector back into the identity basis with a change of base.[br]
	## NOTE Change of base formula is inverted: normally it is x_old = A*x_new where A is the transition matrix. A is the the transposition of the collider basis.[br]
	## In Godot, there is a shorthand in the Vec3*Basis operator.
	var contactPointUnrotated : Vector3 = contactPointOffset*(physicsCollider.basis);
	tiltCollider(wallQuat);
	## The amount of distance the contact point has moved from this adjustmen
	contactPointOffset = contactPointOffset - wallQuat*contactPointUnrotated;
	global_position+=contactPointOffset;
	## TODO Remove magic constant
	var forceExertable : float = friction*100*mass;
	var netForce : Vector3 = Vector3();
	## Towards wall component
	netForce+=wallMoveBasis.y*forceExertable*0.1*frameVelocity.length();
	## Braking component
	netForce += -(frameVelocityDecomposition.x.normalized())*min(forceExertable, mass*frameVelocityDecomposition.x.length()/state.step);
	## Intended motion
	netForce += intendedMotion*min(forceExertable, mass*(WALLCLIMBMAXSPEED-frameVelocityDecomposition.z.length())/state.step);
	state.apply_central_force(netForce);
	DebugLabel.text = "WallNormal %s\nWallMoveBasis %s\nFrameVelocityD %s\nIntendedMotion %s\nNetForce %s\nFE %s"%[wallNormal, wallMoveBasis, frameVelocityDecomposition, intendedMotion, netForce, forceExertable]
	
	
## Change state, set defaults, and optionally do one frame of processing in that state.
func changeState(newState : int, state : PhysicsDirectBodyState3D = null, immediatelyProcess : bool = false, ) -> void:
	DebugLabel.text = &"";
	match(physicsState):
		PHYSICSSTATE.CLIMB:
			tiltCollider(Quaternion.IDENTITY);
			wallMoveBasis = Basis.IDENTITY;
			gravity_scale = 1.0;
	match(newState):
		PHYSICSSTATE.WALK:
			tiltCollider(Quaternion.IDENTITY);
			tiltMesh(Quaternion.IDENTITY);
			gravity_scale=1.0;
			pressJump = false;
			## TODO Function to set visual/collider rotation
			if(visualInstance!=null):
				visualInstance.quaternion = Quaternion();
			if(physicsCollider!=null):
				physicsCollider.quaternion = Quaternion();
			if(immediatelyProcess):
				stateWalk(state)
		PHYSICSSTATE.CLIMB:
			gravity_scale=0.0;
			pressDismount = false;
			if(immediatelyProcess):
				stateClimb(state);
		_:
			## Bad or custom state. Do nothing
			return;
	physicsState = newState;
var pressDismount : bool = false;

## TODO This will not work 
func tiltCollider(q : Quaternion)->void:
	if(physicsCollider!=null):
		physicsCollider.quaternion = q;
func tiltMesh(q : Quaternion)->void:
	if(visualInstance!=null):
		visualInstance.quaternion = q;
func _input(event: InputEvent) -> void:
	match(physicsState):
		PHYSICSSTATE.WALK:
			if event.is_action_pressed(&"jump", false):
				pressJump = true;
				GlobalControl.root.set_input_as_handled()
		PHYSICSSTATE.CLIMB:
			if(event.is_action_pressed(&"dismount", false)):
				pressDismount = true;
				GlobalControl.root.set_input_as_handled()

func _process(delta: float) -> void:
	match physicsState:
		PHYSICSSTATE.CLIMB:
			if(visualInstance!=null):
				tiltMesh(Quaternion(wallMoveBasis.x.normalized(), -upDir.dot(wallNormal)))
func _physics_process(delta: float) -> void:
	cameraReferenceBasis = Basis(cameraRig.camera.global_basis.x, upDir, upDir.cross(cameraRig.camera.global_basis.x));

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
		PHYSICSSTATE.WALK:
			stateWalk(state);
		PHYSICSSTATE.CLIMB:
			stateClimb(state);
