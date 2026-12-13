extends RefCounted

var env = Environment.new()
var sun = DirectionalLight3D.new()
var sky = ProceduralSkyMaterial.new()
var lens = ShaderMaterial.new()
var focus = CameraAttributesPractical.new()
var viewport
var city
var camera
var quality = 3
var fog = true
var shadows = true
var taa = true
var last_view = Projection()
var history = false
var day = -1.0
const LABELS = ["Low", "Medium", "High", "Ultra"]


func _init(parent, level, eye):
	city = level
	camera = eye
	viewport = parent.get_viewport()
	var world = WorldEnvironment.new()
	parent.add_child(world)
	world.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	sky.sun_angle_max = 8.0
	sky.sky_curve = .21
	sky.ground_bottom_color = Color("343645")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = .32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.14
	env.tonemap_white = 4.8
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = .94
	env.glow_enabled = true
	env.glow_intensity = .74
	env.glow_bloom = .075
	env.glow_hdr_threshold = 1.55
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = .41
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = .36
	env.sdfgi_energy = .81
	env.ssr_max_steps = 72
	env.ssao_radius = 1.27
	env.ssao_intensity = 1.72
	env.ssao_power = 1.38
	env.fog_sun_scatter = .21
	env.fog_density = .0016
	env.volumetric_fog_length = 85
	env.volumetric_fog_anisotropy = .34
	env.volumetric_fog_temporal_reprojection_amount = .86
	env.volumetric_fog_density = .0031
	env.volumetric_fog_albedo = Color("b8c2d0")
	sun.directional_shadow_max_distance = 107
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .046
	sun.light_angular_distance = .7
	parent.add_child(sun)
	camera.attributes = focus
	focus.dof_blur_far_distance = 57.0
	focus.dof_blur_far_transition = 54.0
	focus.dof_blur_amount = .042
	var screen = MeshInstance3D.new()
	screen.mesh = QuadMesh.new()
	screen.mesh.size = Vector2(2, 2)
	screen.extra_cull_margin = 16384
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.ignore_occlusion_culling = true
	lens.shader = preload("res://shaders/lens.gdshader")
	lens.render_priority = 110
	screen.material_override = lens
	camera.add_child(screen)
	set_sun(0)
	preset(3)


func preset(index):
	quality = index
	fog = index > 0
	shadows = index > 0
	taa = index >= 2
	apply()


func apply():
	env.sdfgi_enabled = quality == 3
	env.ssr_enabled = quality >= 2
	env.ssao_enabled = quality >= 1
	env.glow_enabled = quality > 0
	env.volumetric_fog_enabled = fog
	env.fog_enabled = fog
	focus.dof_blur_far_enabled = quality > 1
	sun.shadow_enabled = shadows
	sun.directional_shadow_max_distance = [40, 58, 80, 107][quality]
	viewport.use_taa = taa
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if taa else Viewport.SCREEN_SPACE_AA_FXAA
	viewport.scaling_3d_scale = [.68, .83, 1., 1.][quality]
	for l in city.lights:
		l.shadow_enabled = shadows and quality >= 2
	history = false


func set_sun(fraction):
	if absf(day - fraction) < .002:
		return
	day = fraction
	sun.rotation_degrees = Vector3(-47 + 42 * day, -31 + 28 * day, 0)
	sun.light_energy = lerpf(1.82, .33, day)
	sun.light_color = Color("ffefda").lerp(Color("ff9856"), day)
	sky.sky_top_color = Color("3c76a9").lerp(Color("101329"), day)
	sky.sky_horizon_color = Color("ffedd7").lerp(Color("c56849"), day)
	sky.ground_horizon_color = sky.sky_horizon_color
	env.background_energy_multiplier = lerpf(1.08, .44, day)
	env.ambient_light_color = Color("ccdff8").lerp(Color("7486b3"), day)
	env.ambient_light_energy = lerpf(.62, .39, day)
	env.fog_light_color = Color("d4ddea").lerp(Color("735574"), day)


func frame(clock, pain, film, delta):
	if DisplayServer.get_name() == "headless":
		return
	var view = Projection(camera.global_transform.affine_inverse())
	lens.set_shader_parameter("previous_view", last_view if history else view)
	lens.set_shader_parameter(
		"shutter", clampf(.006 / maxf(.001, delta), .1, .78) if quality >= 2 and history else 0.
	)
	lens.set_shader_parameter("pain", pain)
	lens.set_shader_parameter("relapse", film.red)
	lens.set_shader_parameter("scan_tear", film.tear)
	lens.set_shader_parameter("heartbeat", film.beat)
	lens.set_shader_parameter("clock_time", clock)
	last_view = view
	history = true
