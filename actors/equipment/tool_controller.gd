extends Node3D

# Each tool might be null!
signal tool_switch(from: RoadworkTool, to: RoadworkTool)

@export var trajectory: Trajectory
@export var view: PlayerView
@export var road_chunk: RoadChunk
@export var runway: Runway
@export var tool_nodes: Dictionary[ToolPanel.Tools, RoadworkTool]

@export_range(0., 10.) var draw_strength: float = 0.15
@export_range(0., 10.) var asphalt_addition: float = 0.25
@export_range(0., 10.) var asphalt_removal: float = 0.25
@export_range(0., 1.) var draw_radius: float = 0.03:
	set(v):
		draw_radius = v
		if road_chunk: road_chunk.update_brush_radius = draw_radius

## Tools deployed by the runway (if the given tool has an assigned runway)
func _ready() -> void:
	for c in get_children(): # Connect driver intention changed signals for piloted tools
		if(
			"controlled_by" in c and c.controlled_by == RoadworkTool.ControlMethods.PILOTED
			and c.has_signal("driver_intention_changed")
		): c.driver_intention_changed.connect(piloted_tool_driver_intention_changed)

func piloted_tool_driver_intention_changed(is_moving: bool, forward: bool) -> void:
	if ( # Update angle of piloted tool based on driver intention
		is_moving and tool_nodes.has(active_tool) and tool_nodes[active_tool]
		and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.PILOTED
	):
		if forward: road_chunk.tool_angle_offset = tool_nodes[active_tool].tool_angle
		else: road_chunk.tool_angle_offset = tool_nodes[active_tool].tool_angle + PI

var asphalt_delta: float = 0.
var active_tool: ToolPanel.Tools = ToolPanel.Tools.UNKNOWN
func select_tool(tool: ToolPanel.Tools) -> void:
	# Cleanup after previously used tool
	if tool_nodes.has(active_tool) and tool_nodes[active_tool] and tool != active_tool:
		tool_nodes[active_tool].stop_working()
		view.lock_view(self, false)

		# Rewire driver intention changed
		if tool_nodes[active_tool].driver_intention_changed.is_connected(piloted_tool_driver_intention_changed):
			tool_nodes[active_tool].driver_intention_changed.disconnect(piloted_tool_driver_intention_changed)
		tool_nodes[active_tool].driver_intention_changed.connect(piloted_tool_driver_intention_changed)

		if( # Camera transition from the piloted tool to level overview
			tool_nodes[active_tool].get_node_or_null("OrbitCamera")
			and tool_nodes[active_tool].get_node("OrbitCamera").get_current()
			and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.PILOTED
		): tool_nodes[active_tool].get_node("OrbitCamera").transition_to(view)

		# Put to parking if not within level bounds
		if not road_chunk.is_within_bounds(tool_nodes[active_tool].global_position):
			runway.call_to_park(tool_nodes[active_tool])

	# Rewire trajectory drawn signal if a drawn trajectory is available
	if trajectory:
		if tool_nodes.has(active_tool) and tool_nodes[active_tool] and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.DRAWN:
			trajectory.trajectory_drawn.disconnect(tool_nodes[active_tool].trajectory_drawn)
		if tool_nodes.has(tool):
			trajectory.is_enabled = tool_nodes[tool].controlled_by == RoadworkTool.ControlMethods.DRAWN
			if tool_nodes[tool].controlled_by == RoadworkTool.ControlMethods.DRAWN:
				trajectory.trajectory_drawn.connect(tool_nodes[tool].trajectory_drawn)

	tool_switch.emit(
		null if not tool_nodes.has(active_tool) else tool_nodes[active_tool],
		null if not tool_nodes.has(tool) else tool_nodes[tool]
	)

	# Early exit if no tools are selected
	if tool == ToolPanel.Tools.UNKNOWN:
		active_tool = ToolPanel.Tools.UNKNOWN
		if view: view.cursor.visible = true
		if runway: runway.following = null
		return

	if tool_nodes.has(tool): # Configure tool for level and runway
		if not runway or not runway.tool_selected_to_deploy:
			$ToolSelectedSound.play()
		var ready_to_deploy = true
		if runway:
			ready_to_deploy = runway.ready_to_deploy()
			runway.call_twice_to_deploy(tool_nodes[tool])
			if (
				tool_nodes[tool].controlled_by == RoadworkTool.ControlMethods.DRAGGED
				or road_chunk.is_within_bounds(tool_nodes[tool].global_position)
			): # Deploy drawn tools and tools within the level from the get go
				runway.call_twice_to_deploy(tool_nodes[tool])
				ready_to_deploy = true
		if road_chunk and ready_to_deploy:
			asphalt_delta = tool_nodes[tool].tool_strength
			road_chunk.configure_to(tool_nodes[tool]) # Configure tool
			tool_nodes[tool].start_working()
			if( # Camera transition from level overview if tool camera is available
				view.get_current()
				and tool_nodes[tool].get_node_or_null("OrbitCamera")
				and tool_nodes[tool].controlled_by == RoadworkTool.ControlMethods.PILOTED
			):
				if "camera_transition_duration_sec" in tool_nodes[tool]:
					view.transition_to(
						tool_nodes[tool].get_node("OrbitCamera"),
						tool_nodes[tool].camera_transition_duration_sec
					)
				else: view.transition_to(tool_nodes[tool].get_node("OrbitCamera"))
	active_tool = tool

@export_range(0., 5.) var shovel_icon_duration_sec: float = 1.
@export var shovel_icon_travel_distance: float = 2.
@export var shovel_icon_y_offset: float = 2.
@export var shovel_icon_dig_travel_y: Curve
@export var shovel_icon_fill_travel_y: Curve
func dig_shovel_into(target_position: Vector3) -> void:
	$ShovelIcon.modulate = Color.WHITE
	if asphalt_delta < 0.: # Digging
		var shovel_icon_start_position: Vector3 = target_position + Vector3(0., shovel_icon_y_offset, 0.)
		$ShovelIcon.global_position = shovel_icon_start_position
		create_tween().tween_method(
			func(w: float):
				$ShovelIcon.global_position = (
					shovel_icon_start_position
					+ Vector3(0., shovel_icon_dig_travel_y.sample(w) * shovel_icon_travel_distance, 0.)
				),
			0., 1., shovel_icon_duration_sec
		).set_ease(Tween.EASE_IN_OUT)
	else:
		var shovel_icon_start_position: Vector3 = (target_position + Vector3(0., shovel_icon_travel_distance + shovel_icon_y_offset, 0.))
		$ShovelIcon.global_position = shovel_icon_start_position
		create_tween().tween_method(
			func(w: float):
				$ShovelIcon.global_position = (
					shovel_icon_start_position
					+ Vector3(0., shovel_icon_fill_travel_y.sample(w) * shovel_icon_travel_distance, 0.)
				),
			0., 1., shovel_icon_duration_sec
		).set_ease(Tween.EASE_IN_OUT)
	create_tween().tween_property(
		$ShovelIcon, "modulate", Color.TRANSPARENT,
		shovel_icon_duration_sec
	)

@export var max_distance_to_still_select_tool: float = 10.
func _unhandled_input(event: InputEvent) -> void:
	# Handle dragged control and tool selection
	if(
		(
			event is InputEventMouseButton
			and event.button_index != MOUSE_BUTTON_MIDDLE
			and event.button_index != MOUSE_BUTTON_WHEEL_UP
			and event.button_index != MOUSE_BUTTON_WHEEL_DOWN
		)
		or event.is_action_pressed("move_forward")
		or event.is_action_pressed("move_backwards")
		or event.is_action_pressed("move_left")
		or event.is_action_pressed("move_right")
	):
		if event.is_pressed():
			# Select desired(pointed at) tool and deactivate selection, confirm deployment if ready!
			if(
				UsageIndicator.displayed and UsageIndicator.displayed.get_parent() is RoadworkTool
				and (UsageIndicator.displayed.global_position - view.cursor.global_position).length() < max_distance_to_still_select_tool
			):
				select_tool(UsageIndicator.displayed.get_parent().tool_enum)
				UsageIndicator.displayed = null
			elif runway and runway.ready_to_deploy(): select_tool(active_tool)

			# Lock View if the currently active tool is controlled by mouse drag
			view.lock_view(
				self,
				event.is_pressed() and tool_nodes.has(active_tool)
				and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.DRAGGED
			)

			# Handel Shovel UI
			if active_tool == ToolPanel.Tools.SHOVEL:
				dig_shovel_into(view.cursor.global_position)
		elif(
			event.button_index == MOUSE_BUTTON_LEFT
			and tool_nodes.has(active_tool)
			and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.DRAGGED
			and (
				not runway or runway.tool_selected_to_deploy == null
				or runway.tool_selected_to_deploy.controlled_by == RoadworkTool.ControlMethods.DRAGGED
			)
		): select_tool(ToolPanel.Tools.UNKNOWN)

	# Handle releasing the payload
	if not tool_nodes.has(active_tool): return
	if Input.is_action_just_pressed("deploy_payload"):
		tool_nodes[active_tool].payload_triggered = true
	elif Input.is_action_just_released("deploy_payload"):
		tool_nodes[active_tool].payload_triggered = false

func _process(_delta: float) -> void:
	if(
		tool_nodes.has(active_tool) and tool_nodes[active_tool].has_node("OrbitCamera")
		and tool_nodes[active_tool].controlled_by == RoadworkTool.ControlMethods.DRAGGED
	): view.crash_trajectory = tool_nodes[active_tool].get_node("OrbitCamera").crash_trajectory
	else: view.crash_trajectory = lerp(view.crash_trajectory, Vector3.ZERO, 0.5)

	# Decide if a tool is being hightlighted
	var highlighted_tool: RoadworkTool = null
	if view: for tool in RoadworkTool.highlighted_tools:
		if(
			not highlighted_tool
			or(
				tool.global_position.distance_to(view.cursor.global_position)
				< highlighted_tool.global_position.distance_to(view.cursor.global_position)
			)
		): highlighted_tool = tool
	if highlighted_tool and highlighted_tool.has_node("ToolBubbleIndicator"):
		highlighted_tool.get_node("ToolBubbleIndicator").show_tooltip(true)

const VALUE_EPSILON: float = 0.001;
var update_tools: bool = true
func _physics_process(delta: float) -> void:
	# Configure the level to be updated based on the active tool, move tool to cursor
	if update_tools and tool_nodes.has(active_tool):
		if tool_nodes[active_tool].is_working:
			if view: view.cursor.visible = false
			if tool_nodes[active_tool].payload_triggered or not tool_nodes[active_tool].has_payload:
				road_chunk.asphalt_delta = asphalt_delta * delta
			else: road_chunk.asphalt_delta = 0.
			road_chunk.set_update_brush_center(tool_nodes[active_tool].global_position)
			road_chunk.tool_angle = atan2(tool_nodes[active_tool].basis.z.z, tool_nodes[active_tool].basis.z.x)
			tool_nodes[active_tool].work_at_cursor(view.cursor.global_position)
			road_chunk.update_asphalt()
		else:
			asphalt_delta *= (1. - tool_nodes[active_tool].tool_responsiveness)
			if abs(asphalt_delta) < VALUE_EPSILON: asphalt_delta = 0.

func _on_hud_exit_tool() -> void:
	if runway and tool_nodes.has(active_tool):
		runway.may_be_outside_bounds(tool_nodes[active_tool])
	select_tool(ToolPanel.Tools.UNKNOWN)

func _on_runway_payload_reset(tool_enum: ToolPanel.Tools) -> void:
	if active_tool == tool_enum: select_tool(ToolPanel.Tools.UNKNOWN)

func _on_asphalt_bomb_asphalt_bomb_exploded(_blast_pos: Vector3, _explode_radius: float, _amount_to_add_asphalt: float) -> void:
	update_tools = false
	get_tree().create_timer(0.7).timeout.connect(func(): update_tools = true)
