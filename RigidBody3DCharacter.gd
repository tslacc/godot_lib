## Defines a physically-controlled character for use with Jolt Physics.
@abstract class_name RigidBody3DCharacter extends RigidBody3D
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
##Antidrift strength
const GROUNDFRICTIONACCELERATION : float = 100;
##Apply to acceleration when walking
const GROUNDWALKACCELERATION : float = 100;
##Maximum walking speed (from input forces from player)
const GROUNDWALKSPEEDMAX : float = 100;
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
	var netForce : Vector3 = Vector3.ZERO;
	##TODO More aggressive ground testing if the player was previously on the floor on the previous frame.
	var prevGround : bool = onGround();
	groundNormal = Vector3.ZERO;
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
					break;	
	if(pressJump && onGround()):
		## Consider arresting velocity in line with gravity?
		pressJump = false;
		apply_central_impulse(upDir*jumpImpulse);
	var rawInput : Vector2 = Vector2(Input.get_axis(&"move_left", &"move_right"),
	Input.get_axis(&"move_back", &"move_forward")).normalized();
	##TODO keep move intent as fractional value.
	##TODO Basis*Vector3 transforms the Vector3 by the basis. Try making a proper camera basis.
	var moveIntent : Vector3 = rawInput[0]*primaryCamera.global_transform.basis.x-rawInput[1]*(primaryCamera.global_transform.basis.x.cross(upDir));
	
	if(onGround()): ## Move intention is perpendicular to the ground and is NOT damped based on vertical angle
		var planeVelocity : Vector3 = linear_velocity.slide(groundNormal);
		## Component of velocity in the plane of the normal that is NOT in the direction of intended motion.
		## WRT direction of intended motion.
		var planeVelocityPerpendicular : Vector3 = planeVelocity;
		var planeVelocityParallel : Vector3 = Vector3.ZERO;
		if moveIntent.is_zero_approx():
			pass
		else:
			moveIntent = moveIntent.slide(groundNormal);
			planeVelocityParallel = planeVelocity.project(moveIntent);
			planeVelocityPerpendicular = planeVelocity - planeVelocityParallel;
		## Maximize input force to limit final speed
		## Linear component
		## Only apply a positive force if the Parallel velocity is too low
		## Delta v is MaxSpeed - CurrentSpeed. If currentSpeed is too high, then speed becomes negative??
		## When speed is close to zero, acceleration is maximized. 
		var wf : Vector3 = moveIntent*mass*min(GROUNDWALKACCELERATION, (GROUNDWALKSPEEDMAX-planeVelocityParallel.length()*sign(planeVelocityParallel.dot(moveIntent)))/delta)
		netForce += wf
		print("WF %s %s"%[wf, wf.length()])
		## Drift component
		var adf : Vector3 = -planeVelocityPerpendicular.normalized()*mass*(min(GROUNDWALKACCELERATION,planeVelocityPerpendicular.length()/delta) as float);
		netForce += adf
		print("FF %s %s"%[adf, adf.length()])
		print("angle %s"%[wf.angle_to(adf)])
		print("angle PV %s"%[moveIntent.angle_to(planeVelocityPerpendicular)])
		apply_central_force(netForce);
	print("MI %s %s\n\tNF %s %s"%[moveIntent, moveIntent.length(), netForce, netForce.length()])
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
	
