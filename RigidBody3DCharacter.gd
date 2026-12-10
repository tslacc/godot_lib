## Defines a physically-controlled character for use with Jolt Physics.
@abstract class_name RigidBody3DCharacter extends RigidBody3D
@export var DebugLabel : RichTextLabel;
## Camera used for motion
var primaryCamera : Camera3D;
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
const GROUNDWALKACCELERATION : float = 16;
##Maximum walking speed (from input forces from player)
const GROUNDWALKSPEEDMAX : float = 10;
const AIRWALKACCELERATION : float = 1;
##TODO Expose variables
var walkAirDrag : float = 0.1;
var floorDetectRange : float = 0.01;
var floorDetectRangeMultiplier : float = 3;
var groundNormal : Vector3 = Vector3.ZERO;
var pressJump : bool = false;
## Impulse of jump. 
## Total time of jump = impulse/g
## Total height of jump = h = 1/2*g*impulse^2/g^2 = 1/2/g*impulse^2
## To achieve a given height, i = sqrt(2*g*h)
var jumpImpulse : float = sqrt(2*9.8*h);
const h : float = 1;
func onGround()->bool:
	return !groundNormal.is_zero_approx();
func defaultWalk(delta : float) -> void:
	## Resultant final force
	var netForce : Vector3 = Vector3.ZERO;
	## User's current input axis
	var rawInput2 : Vector2 = Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_back", &"move_forward"));
	rawInput2 = libvector.SquareToCircle_EllipticMap2D(rawInput2);
	var rawInput3 : Vector3 = Vector3(rawInput2.x, 0, rawInput2.y);
	##Ground testing
	var prevGround : bool = onGround();
	groundNormal = Vector3.ZERO;
	var localGroundNormal : Vector3 = upDir;
	## Test ground position by moving down some small distance
	var groundTest : KinematicCollision3D = move_and_collide(-upDir*floorDetectRange*(floorDetectRangeMultiplier if prevGround else 1.0), true, 0.001, false, 5);
	if groundTest!=null:
		for i : int in groundTest.get_collision_count():
			if (groundTest.get_collider(i) as PhysicsBody3D).collision_layer & 1:
				##TODO Get the ground up vector from the ground test and use it for modifying the walking input.
				if(groundTest.get_normal(i).dot(upDir)>0.6): 
					## TODO Set magic constant to an appropriate ground threshold
					## TODO Additionally test not just for "on ground", test for walkability (i.e. slope, slipperiness... etc.)
					groundNormal = groundTest.get_normal(i);
					localGroundNormal = groundNormal;
					break;
	
	var cameraReferenceBasis : Basis = Basis(primaryCamera.global_basis.x, upDir, upDir.cross(primaryCamera.global_basis.x));
	var groundAdjustedBasis : Basis = Basis(cameraReferenceBasis.x.slide(localGroundNormal).normalized(), upDir, cameraReferenceBasis.z.slide(localGroundNormal).normalized());
	var moveIntent : Vector3 = groundAdjustedBasis*rawInput3;
	## Let Z be the intended direction, Y be the up direction (camera reference y), and X be everything non-desirable
	var moveIntentBasis : Basis = Basis(upDir.cross(moveIntent).normalized(), upDir, moveIntent.normalized());
	## This should give the velocity in the appropriate basis directions.
	var linearVelocityDecomposition : Vector3 = Vector3(linear_velocity.dot(moveIntentBasis.x), linear_velocity.dot(moveIntentBasis.y), linear_velocity.dot(moveIntentBasis.z));
	if(rawInput2.is_zero_approx()):
		moveIntentBasis.x = linear_velocity.slide(moveIntentBasis.y).normalized();
		linearVelocityDecomposition.x = linear_velocity.slide(moveIntentBasis.y).length();
	##TODO methods to slow down/speed up current maximum velocity and acceleration
	##Jump handler
	if(pressJump && onGround()):
		## Consider arresting velocity in line with gravity?
		pressJump = false;
		netForce+=upDir*jumpImpulse/delta;
	var exertableForce : float = GROUNDWALKACCELERATION if onGround() else AIRWALKACCELERATION;
	##Antidrift
	if(onGround()):
		##Perpendicular antidrift
		netForce += mass*(-moveIntentBasis.x)*sign(linearVelocityDecomposition.x)*min(8.0*exertableForce, abs(linearVelocityDecomposition.x)/delta);
		##Inline antidrift
		if(linearVelocityDecomposition.z<=0):
			netForce += mass*(moveIntentBasis.z)*min(exertableForce, -(linearVelocityDecomposition.z)/delta);
	##Direct force
	netForce += mass*moveIntentBasis.z*min(exertableForce, (GROUNDWALKSPEEDMAX-linearVelocityDecomposition.z)/delta);
	DebugLabel.text = "Cam %s\nGround %s\nMoveIntentBasis %s\nMoveIntent %s\nLV %.2s\nLVD %.2s\nFF %.2f %.2s\nDotP %s"%[cameraReferenceBasis, groundAdjustedBasis, moveIntentBasis, moveIntent, linear_velocity, linearVelocityDecomposition, netForce.length(), netForce, netForce.dot(localGroundNormal)];
	apply_central_force(netForce)
func _input(event: InputEvent) -> void:
	match(motion_mode):
		MOTIONMODE.WALK:
			if event.is_action_pressed(&"jump", false):
				pressJump = true;
				GlobalControl.root.set_input_as_handled()
	if event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE;
	elif event.is_action_pressed(&"interact"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED;

func setMotionMode(next : MOTIONMODE) -> void:
	match(next):
		MOTIONMODE.WALK:
			pressJump = false;
	motion_mode = next;
	
