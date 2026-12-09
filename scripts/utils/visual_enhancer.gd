class_name VisualEnhancer
extends RefCounted

## Aplica shaders 2D, iluminación dinámica (PointLight2D), rayos de luz, niebla
## volumétrica y viñeta cinematográfica a cualquier capítulo sin alterar gameplay.


static func enhance_level(
	level_root: Node2D,
	chapter_id: int,
	mist_color: Color,
	boss_rim_color: Color
) -> void:
	var sway_shader: Shader = load("res://assets/shaders/foliage_sway.gdshader")
	var water_shader: Shader = load("res://assets/shaders/water_surface.gdshader")
	var rim_shader: Shader = load("res://assets/shaders/hit_flash_rim.gdshader")
	var light_tex: Texture2D = load("res://assets/ui/radial_light.png")

	# 1. Balanceo orgánico en vegetación (cafetales, plátano, helechos, pajonal)
	if level_root.has_node("World/Props"):
		var phase := 0.0
		for child in level_root.get_node("World/Props").get_children():
			if child is Sprite2D:
				var n := child.name
				if n.begins_with("Cafetal") or n.begins_with("Platano"):
					var mat := ShaderMaterial.new()
					mat.shader = sway_shader
					mat.set_shader_parameter("speed", 1.5)
					mat.set_shader_parameter("strength", 3.0)
					mat.set_shader_parameter("phase_offset", phase)
					child.material = mat
					phase += 1.1
				elif n == "FincaHouse":
					_add_point_light(child, light_tex, Vector2(46, -12), Color(1.0, 0.78, 0.42), 1.05, 1.1)

	# 2. Shader de agua animada con reflejos
	if level_root.has_node("World/WaterVisuals"):
		var wmat := ShaderMaterial.new()
		wmat.shader = water_shader
		for w in level_root.get_node("World/WaterVisuals").get_children():
			if w is Sprite2D:
				w.material = wmat

	# 3. Iluminación cálida en fogatas y ramas de café
	if level_root.has_node("Interactables"):
		for item in level_root.get_node("Interactables").get_children():
			if item.name.begins_with("Checkpoint"):
				_add_point_light(item, light_tex, Vector2(0, -18), Color(1.0, 0.65, 0.28), 1.15, 0.95)
			elif item.name.begins_with("SpiritFlower"):
				_add_point_light(item, light_tex, Vector2(0, -10), Color(1.0, 0.82, 0.42), 0.75, 0.35)

	# 4. Luz de borde espectral y aura en el jefe del capítulo
	for boss in level_root.get_tree().get_nodes_in_group("boss"):
		if boss.has_node("AnimatedSprite2D"):
			var rmat := ShaderMaterial.new()
			rmat.shader = rim_shader
			rmat.set_shader_parameter("rim_color", boss_rim_color)
			rmat.set_shader_parameter("rim_intensity", 0.55)
			boss.get_node("AnimatedSprite2D").material = rmat
		_add_point_light(boss, light_tex, Vector2(0, -34), boss_rim_color, 0.85, 0.9)

	# 5. Rayos de luz (god rays) en Bosque Húmedo (Cap. II) y Cuevas del Río (Cap. III)
	if chapter_id == 2 or chapter_id == 3:
		_add_god_rays(level_root, chapter_id)

	# 6. Lluvia fina en Cap. II y luciérnagas nocturnas en Cap. IV
	if chapter_id == 2:
		_add_fine_rain(level_root)
	elif chapter_id == 4:
		_add_savanna_fireflies(level_root)

	# 7. Niebla 2D deslizante + viñeta cinematográfica muy sutil (no bloquea clics)
	_add_screen_atmosphere(level_root, mist_color)


static func _add_point_light(
	parent_node: Node,
	tex: Texture2D,
	offset: Vector2,
	col: Color,
	energy: float,
	scale_val: float
) -> void:
	var light := PointLight2D.new()
	light.texture = tex
	light.position = offset
	light.color = col
	light.energy = energy
	light.texture_scale = scale_val
	parent_node.add_child(light)


static func _add_god_rays(level_root: Node2D, chapter_id: int) -> void:
	var ray_tex: Texture2D = load("res://assets/environment/god_ray.png")
	var xs := [540.0, 1420.0, 2320.0] if chapter_id == 2 else [680.0, 1780.0, 2680.0]
	var col := Color(0.82, 0.96, 0.84, 0.22) if chapter_id == 2 else Color(0.72, 0.92, 1.0, 0.24)
	for rx in xs:
		var sp := Sprite2D.new()
		sp.texture = ray_tex
		sp.position = Vector2(rx, 155.0)
		sp.scale = Vector2(0.75, 0.65)
		sp.rotation_degrees = -12.0
		sp.modulate = col
		sp.z_index = 1
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = mat
		level_root.add_child(sp)


static func _add_fine_rain(level_root: Node2D) -> void:
	var rain := CPUParticles2D.new()
	rain.position = Vector2(1600, 20)
	rain.amount = 70
	rain.lifetime = 1.4
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(1600, 10)
	rain.direction = Vector2(-0.18, 1.0)
	rain.spread = 4.0
	rain.gravity = Vector2(0, 120)
	rain.initial_velocity_min = 190.0
	rain.initial_velocity_max = 250.0
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 1.8
	rain.color = Color(0.76, 0.88, 0.92, 0.30)
	level_root.add_child(rain)


static func _add_savanna_fireflies(level_root: Node2D) -> void:
	var ff := CPUParticles2D.new()
	ff.position = Vector2(1600, 240)
	ff.amount = 28
	ff.lifetime = 4.0
	ff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ff.emission_rect_extents = Vector2(1400, 65)
	ff.gravity = Vector2(0, -3)
	ff.initial_velocity_min = 5.0
	ff.initial_velocity_max = 14.0
	ff.scale_amount_min = 1.6
	ff.scale_amount_max = 2.6
	ff.color = Color(0.98, 0.90, 0.48, 0.62)
	level_root.add_child(ff)


static func _add_screen_atmosphere(level_root: Node2D, mist_color: Color) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	level_root.add_child(layer)

	var mist_rect := ColorRect.new()
	mist_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mmat := ShaderMaterial.new()
	mmat.shader = load("res://assets/shaders/mist_scroll.gdshader")
	mmat.set_shader_parameter("mist_color", mist_color)
	mist_rect.material = mmat
	layer.add_child(mist_rect)

	var vig_rect := ColorRect.new()
	vig_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://assets/shaders/vignette.gdshader")
	vmat.set_shader_parameter("vignette_strength", 0.30)
	vig_rect.material = vmat
	layer.add_child(vig_rect)
