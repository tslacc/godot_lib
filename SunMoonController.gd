class_name SunMoonController extends Node;

@export_category("Sun")
@export var Sun : DirectionalLight3D;
@export var SunEnabled : bool = true;
@export_category("Moon")
@export var Moon : DirectionalLight3D;
@export var MoonEnabled : bool = true;
@export_category("Constants")
@export_range(-PI/2, PI/2) var axialTilt : float = 0*PI/180;
@export_range(-PI/2, PI/2) var latitude : float = 0*PI/90;
@export_category("Time")
## Fraction of day expressed as float [0,1)
@export_range(0, 1) var timeOfDay : float = 0;
func _ready() -> void:
	if Sun == null && SunEnabled:
		Sun = DirectionalLight3D.new();
		Sun.shadow_enabled = true;
		add_child.call_deferred(Sun);
	getSunBaseRotation();
	if Moon == null && MoonEnabled:
		Moon = DirectionalLight3D.new();
		Moon.shadow_enabled = true;
		add_child.call_deferred(Moon);
var time : float = 0;
func _process(delta: float) -> void:
	time+=delta;
	if(Sun!=null):
		var sunQ : Quaternion = SystemTime.getSunQuat(axialTilt, time);
		Sun.quaternion = sunQ*sunBaseQ;
		Sun.light_energy = SystemTime.getLightPower(sunQ*Vector3.BACK);
		
var sunBaseQ : Quaternion;
func getSunBaseRotation()-> void:
	sunBaseQ = SystemTime.getSunBaseQ(axialTilt, 0)
