@tool
extends MeshInstance3D
## Referenced from https://store.godotengine.org/asset/godot-foundation/compute-texture-demo/

## The result texture.
var texture : Texture2DRD
@export var textureSize : Vector2i = Vector2i(512, 512)

## The index of the next texture
var nextTextureIDX : int = 0;

func _ready() -> void:
	## Initialize on render thread.
	RenderingServer.call_on_render_thread(_initializeComputeCode.bind(textureSize))

	# Get our shader material.
	var material: ShaderMaterial = mesh.surface_get_material(0);
	if material:
		material.set_shader_parameter(&"effect_texture_size", textureSize)

		# Get our texture object.
		texture = material.get_shader_parameter(&"effect_texture")

var localDropTimer : float = 0.0;
const DROPTIMERMAX : float = 0.1;
var add_wave_point : Vector4

func _process(delta: float) -> void:
	localDropTimer += delta
	if localDropTimer > DROPTIMERMAX:
		localDropTimer = 0
		add_wave_point.x = randi_range(0, textureSize.x)
		add_wave_point.y = randi_range(0, textureSize.y)
		add_wave_point.z = 3.0
	else:
		add_wave_point.z = 0.0
		
	# Increase our next texture index.
	nextTextureIDX = (nextTextureIDX + 1) % 3
	
	# Update our texture to show our next result (we are about to create).
	# Note that `_initialize_compute_code` may not have run yet so the first
	# frame this my be an empty RID.
	if texture:
		texture.texture_rd_rid = texture_rds[nextTextureIDX]

	# While our render_process may run on the render thread it will run before our texture
	# is used and thus our next_rd will be populated with our next result.
	# It's probably overkill to sent texture_size and damp as parameters as these are static
	# but we sent add_wave_point as it may be modified while process runs in parallel.
	RenderingServer.call_on_render_thread(_render_process.bind(nextTextureIDX, add_wave_point, textureSize, 4.0))


## Called every process frame on the render thread.
func _render_process(p_nextTexture : int,  wave_point: Vector4, tex_size: Vector2i, p_damp: float) -> void:
	## Generate our push constant
	var push_constant : PackedFloat32Array = PackedFloat32Array()
	push_constant.push_back(wave_point.x)
	push_constant.push_back(wave_point.y)
	push_constant.push_back(wave_point.z)
	push_constant.push_back(wave_point.w)

	push_constant.push_back(tex_size.x)
	push_constant.push_back(tex_size.y)
	push_constant.push_back(p_damp)
	push_constant.push_back(0.0)

	# Calculate our dispatch group size.
	# We do `n - 1 / 8 + 1` in case our texture size is not nicely
	# divisible by 8.
	# In combination with a discard check in the shader this ensures
	# we cover the entire texture.
	@warning_ignore("integer_division")
	var x_groups : int = (tex_size.x - 1) / 8 + 1
	@warning_ignore("integer_division")
	var y_groups : int = (tex_size.y - 1) / 8 + 1
	
	# Assign texture based on the current index
	var current_set : RID = texture_sets[p_nextTexture * 3]
	var previous_set : RID = texture_sets[p_nextTexture * 3 + 1]
	var next_set : RID = texture_sets[p_nextTexture * 3 + 2]
	
	## Fail if anything isn't valid
	if !(pipeline.is_valid() and current_set.is_valid() and previous_set.is_valid() and next_set.is_valid()):
		return
	
	# Actually use the pipeline
	# Runs the given [param pipeline] with bound uniforms, a push constant, and textureSize/8 groups (rounded up).
	var compute_list : int = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, pipeline)
	rd.compute_list_bind_uniform_set(compute_list, current_set, 0)
	rd.compute_list_bind_uniform_set(compute_list, previous_set, 1)
	rd.compute_list_bind_uniform_set(compute_list, next_set, 2)
	rd.compute_list_set_push_constant(compute_list, push_constant.to_byte_array(), push_constant.size() * 4)
	rd.compute_list_dispatch(compute_list, x_groups, y_groups, 1)
	
	rd.compute_list_end()
	
# Render thread components
## Current [RenderingDevice]
var rd : RenderingDevice
## The compute shader
var shader : RID
## The compute pipeline
var pipeline : RID

## Array of rendered textures from [RenderingServer];
## Let the textures represent the current, previous, and pre-previous frames.
var texture_rds : Array[RID] = [RID(), RID(), RID()];
## 
var texture_sets: Array[RID] = [RID(), RID(), RID(), RID(), RID(), RID(), RID(), RID(), RID()]

## Generate, bind, and return a [RDUniform] to [member shader]
func _create_uniform_set(texture_rd: RID, uniform_set: int) -> RID:
	## Define the default [RDUniform] (Image type)
	var uniform : RDUniform = RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = 0
	uniform.add_id(texture_rd)
	return rd.uniform_set_create([uniform], shader, uniform_set)

## Initialize the shader
func _initializeComputeCode(p_textureSize : Vector2i) -> void:
	## We use the global render device since we're actually drawing something.
	rd = RenderingServer.get_rendering_device()
	
	var shader_file : RDShaderFile = load("res://Assets/Shaders/compute/waterCompute.glsl")
	var shader_spirv : RDShaderSPIRV = shader_file.get_spirv()
	shader = rd.shader_create_from_spirv(shader_spirv)
	pipeline = rd.compute_pipeline_create(shader)
	
	# Create our textures to manage our wave.
	## The format struct for our textures
	var tf: RDTextureFormat = RDTextureFormat.new()
	tf.format = RenderingDevice.DATA_FORMAT_R32_SFLOAT
	tf.texture_type = RenderingDevice.TEXTURE_TYPE_2D
	tf.width = p_textureSize.x
	tf.height = p_textureSize.y
	tf.depth = 1
	tf.array_layers = 1
	tf.mipmaps = 1
	tf.usage_bits = (
			RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT |
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT |
			RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
		)
	
	# Create and preclear all our textures
	for i : int in 3:
		# Create our texture.
		texture_rds[i] = rd.texture_create(tf, RDTextureView.new(), [])

		# Make sure our textures are cleared.
		rd.texture_clear(texture_rds[i], Color(0, 0, 0, 0), 0, 1, 0, 1)
		
	# Ensure all 3 textures have been initialized before creating the uniform sets.
	# We create nine uniform sets. Let each iteration define rotating RIDs.
	# TODO Evaluate exactly why this needs to run three times, if this sets the uniform. It seems to overwrite the tex at *.glsl lines 8-10.
	for i : int in 3:
		var next_texture_rd : RID = texture_rds[i]
		var current_texture_rd : RID = texture_rds[(i + 2) % 3]
		var previous_texture_rd : RID = texture_rds[(i + 1) % 3]

		texture_sets[i * 3 + 0] = _create_uniform_set(current_texture_rd, 0)
		texture_sets[i * 3 + 1] = _create_uniform_set(previous_texture_rd, 1)
		texture_sets[i * 3 + 2] = _create_uniform_set(next_texture_rd, 2)
	

func _exit_tree() -> void:
	# Assign a blank RID to our texture
	if texture:
		texture.texture_rd_rid = RID()
	RenderingServer.call_on_render_thread(_free_compute_resources)

func _free_compute_resources()->void:
	# Note that our sets and pipeline are cleaned up automatically as they are dependencies :P
	for i : int in 3:
		if texture_rds[i]:
			rd.free_rid(texture_rds[i])

	for i : int in 9:
		if texture_sets[i] && texture_sets[i].is_valid():
			rd.free_rid(texture_sets[i])

	if shader:
		rd.free_rid(shader)
