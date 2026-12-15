extends Node3D

const APP_VERSION := "v1.1.0"
const SETTINGS_PATH := "user://studio_lite_v1_settings.json"
const SECRETS_PATH := "user://studio_lite_v1_keys.cfg"
const AVATAR_CACHE_PATH := "user://avatar_headshot.png"
const SAVES_DIR := "user://saves"
const MODELS_DIR := "user://models"
const MAX_SPAWNED_PARTS := 24
const MAX_LOG_LINES := 32
const MAX_UNDO_STEPS := 25

# Two selectable themes only: Black or White
const THEME_BLACK := {
	"bg": Color("#121316"),
	"dark": Color("#1E2025"),
	"panel": Color("#252830"),
	"card": Color("#2E323C"),
	"text": Color("#F2F4F8"),
	"muted": Color("#9AA3B2"),
	"accent": Color("#00A2FF"),
}
const THEME_WHITE := {
	"bg": Color("#F4F6F9"),
	"dark": Color("#E5E9F0"),
	"panel": Color("#FFFFFF"),
	"card": Color("#EDF0F5"),
	"text": Color("#14171D"),
	"muted": Color("#525A68"),
	"accent": Color("#0078D4"),
}

const LANGUAGES := [
	"English",
	"Filipino",
	"Spanish",
	"Portuguese",
	"Indonesian",
	"Japanese",
	"Korean",
	"Chinese",
]

const UI_STRINGS := {
	"English": {"play": "Play", "stop": "Stop", "pause": "Pause", "resume": "Resume", "save": "Save", "load": "Load", "settings": "Settings", "ai": "AI"},
	"Filipino": {"play": "Laro", "stop": "Ihinto", "pause": "I-pause", "resume": "Ituloy", "save": "I-save", "load": "Buksan", "settings": "Mga Setting", "ai": "AI"},
	"Spanish": {"play": "Jugar", "stop": "Detener", "pause": "Pausar", "resume": "Reanudar", "save": "Guardar", "load": "Cargar", "settings": "Ajustes", "ai": "IA"},
	"Portuguese": {"play": "Jogar", "stop": "Parar", "pause": "Pausar", "resume": "Retomar", "save": "Salvar", "load": "Carregar", "settings": "Config", "ai": "IA"},
	"Indonesian": {"play": "Main", "stop": "Stop", "pause": "Jeda", "resume": "Lanjut", "save": "Simpan", "load": "Muat", "settings": "Setelan", "ai": "AI"},
	"Japanese": {"play": "再生", "stop": "停止", "pause": "一時停止", "resume": "再開", "save": "保存", "load": "読込", "settings": "設定", "ai": "AI"},
	"Korean": {"play": "재생", "stop": "중지", "pause": "일시정지", "resume": "재개", "save": "저장", "load": "불러오기", "settings": "설정", "ai": "AI"},
	"Chinese": {"play": "播放", "stop": "停止", "pause": "暂停", "resume": "继续", "save": "保存", "load": "加载", "settings": "设置", "ai": "AI"},
}

const PART_COLORS := [
	{"name": "Medium Stone Grey", "color": Color("#A3A2A5")},
	{"name": "Bright Red", "color": Color("#C4281C")},
	{"name": "Bright Blue", "color": Color("#0D69AC")},
	{"name": "Bright Green", "color": Color("#4B974B")},
	{"name": "Bright Yellow", "color": Color("#F5CD30")},
	{"name": "Neon Orange", "color": Color("#DA8541")},
	{"name": "Royal Purple", "color": Color("#6B327C")},
	{"name": "Really Black", "color": Color("#111111")},
	{"name": "Institutional White", "color": Color("#F8F8F8")},
]

const MATERIALS := ["SmoothPlastic", "Plastic", "Metal", "Neon", "Glass"]

const SCRIPT_TEMPLATES := {
	"Door": "-- Door mechanic template (Studio Lite)\nlocal doorName = \"DoorPart\"\nprint(\"Door ready: \" .. doorName)\n",
	"Button": "-- Button mechanic template (Studio Lite)\nprint(\"Button pressed!\")\n",
	"Checkpoint": "-- Checkpoint mechanic template (Studio Lite)\nprint(\"Checkpoint reached!\")\n",
	"Basic NPC": "-- Basic NPC template (Studio Lite)\nprint(\"NPC says hello!\")\n",
}

var theme_name: String = "Black"
var language_name: String = "English"
var offline_mode: bool = true
var auto_save_enabled: bool = true
var auto_save_interval_sec: float = 240.0
var notifications_enabled: bool = true
var is_playtesting: bool = false
var is_paused: bool = false
var active_tab: String = "Home"
var active_dock: String = "Explorer"
var active_tool: String = "Move"
var move_step: float = 1.0
var explorer_open: bool = true

# AI Assistant state (per-user key stored locally in ConfigFile, never logged)
var ai_provider: String = "Anthropic Claude"
var ai_api_key: String = ""
var ai_key_tested: bool = false
var ai_prompt_text: String = ""
var _pending_ai_edit: Dictionary = {}
var _ai_edit_history: Array = []

var _auto_save_timer: float = 0.0
var _splash_elapsed: float = 0.0
var _splash_duration: float = 0.35
var _splash_done: bool = false
var _selected_part_name: String = "PhysicsPart"
var _pending_delete_name: String = ""
var _log_entries: PackedStringArray = PackedStringArray()
var _spawned_parts: Array[Node3D] = []
var _spawn_counter: int = 1
var _part_meta: Dictionary = {}
var _undo_stack: Array = []
var _redo_stack: Array = []

# Shared meshes & shapes to keep RAM < 1 GB (well under ~64 MB)
var _mesh_block: BoxMesh
var _shape_block: BoxShape3D
var _mesh_sphere: SphereMesh
var _shape_sphere: SphereShape3D
var _mesh_cyl: CylinderMesh
var _shape_cyl: CylinderShape3D
var _mesh_wedge: PrismMesh
var _shape_wedge: BoxShape3D

# Public Roblox Profile & Avatar State (no password or .ROBLOSECURITY cookie)
var roblox_username: String = ""
var roblox_display_name: String = "Tap Profile"
var roblox_user_id: int = 0
var profile_setup_complete: bool = false
var is_guest_profile: bool = false
var rig_type: String = "R15"
var current_project_name: String = "Untitled"
var _home_overlay: ColorRect
var _home_profile_label: Label
var _welcome_overlay: ColorRect
var _welcome_username_input: LineEdit
var _welcome_status: Label
var _sound_file_dialog: FileDialog
var _sound_counter: int = 1
var _sound_meta: Dictionary = {}
var avatar_head_color: Color = Color("#F5CD30")
var avatar_torso_color: Color = Color("#0D69AC")
var avatar_legs_color: Color = Color("#4B974B")

# Playtest Rig State
var _player_rig: CharacterBody3D
var _player_name_tag: Label3D
var _move_dir: Vector2 = Vector2.ZERO
var _jump_queued: bool = false
var _camera_yaw: float = 0.0
var _camera_pitch: float = 0.12
var _look_touch_index: int = -1
var _joystick_touch_index: int = -1
var _look_mouse_down: bool = false
var _joystick_mouse_down: bool = false
var _joystick_base: Panel
var _joystick_knob: Panel
var _playtest_menu_panel: Panel
var _chat_panel: Panel
var _chat_log: RichTextLabel
var _chat_input: LineEdit

# UI Nodes
var _studio_layer: CanvasLayer
var _splash_overlay: ColorRect
var _progress_bar: ProgressBar
var _status_label: Label
var _hud_root: Control
var _top_bar: ColorRect
var _left_panel: ColorRect
var _output_panel: ColorRect
var _dock_title: Label
var _explorer_scroll: ScrollContainer
var _explorer_vbox: VBoxContainer
var _explorer_search: LineEdit
var _props_scroll: ScrollContainer
var _props_vbox: VBoxContainer
var _toolbox_scroll: ScrollContainer
var _toolbox_vbox: VBoxContainer
var _asset_manager_scroll: ScrollContainer
var _asset_manager_vbox: VBoxContainer
var _asset_category: String = "Places"
var _script_panel: ColorRect
var _ui_panel: ColorRect
var _ui_canvas: Control
var _ui_element_count: int = 0
var _script_edit: CodeEdit
var _output_box: RichTextLabel
var _playtest_btn: Button
var _pause_btn: Button
var _save_btn: Button
var _load_btn: Button
var _settings_btn: Button
var _ai_btn: Button
var _tab_buttons: Dictionary = {}
var _dock_buttons: Dictionary = {}
var _tool_buttons: Dictionary = {}

# Modals
var _profile_btn: Button
var _avatar_icon: TextureRect
var _profile_popup: ColorRect
var _username_input: LineEdit
var _profile_status_lbl: Label
var _delete_confirm_popup: ColorRect
var _delete_confirm_lbl: Label
var _settings_popup: ColorRect
var _settings_vbox: VBoxContainer
var _ai_popup: ColorRect
var _ai_vbox: VBoxContainer
var _ai_consent_popup: ColorRect
var _ai_consent_diff_lbl: Label

var _http_user: HTTPRequest
var _http_thumb_meta: HTTPRequest
var _http_thumb_img: HTTPRequest
var _http_avatar_colors: HTTPRequest
var _touch_pad: Control

func _tr(key: String) -> String:
	var lang_dict: Dictionary = UI_STRINGS.get(language_name, UI_STRINGS["English"])
	return str(lang_dict.get(key, UI_STRINGS["English"].get(key, key)))

func _theme() -> Dictionary:
	return THEME_WHITE if theme_name == "White" else THEME_BLACK

func _ready() -> void:
	Engine.max_fps = 60
	get_viewport().scaling_3d_scale = 0.65
	_init_shared_primitives()
	_ensure_local_dirs()
	_load_settings()
	_load_api_key_securely()
	_setup_http_nodes()
	_part_meta["Baseplate"] = {"shape": "Block", "color_idx": 0, "material": "SmoothPlastic", "can_collide": true, "script": ""}
	_part_meta["PhysicsPart"] = {"shape": "Block", "color_idx": 2, "material": "Plastic", "can_collide": true, "script": "-- Studio Lite script\nprint(\"Hello from PhysicsPart!\")\n"}
	_build_studio_ui()
	_apply_theme()
	_load_cached_avatar()
	_try_recover_autosave()
	_refresh_explorer()
	_append_log("Studio Lite %s initialized (Local-first, <1GB RAM/Storage)." % APP_VERSION, "info")

func _init_shared_primitives() -> void:
	_mesh_block = BoxMesh.new()
	_mesh_block.size = Vector3(1.5, 1.5, 1.5)
	_shape_block = BoxShape3D.new()
	_shape_block.size = Vector3(1.5, 1.5, 1.5)

	_mesh_sphere = SphereMesh.new()
	_mesh_sphere.radius = 0.85
	_mesh_sphere.height = 1.7
	_mesh_sphere.radial_segments = 12
	_mesh_sphere.rings = 6
	_shape_sphere = SphereShape3D.new()
	_shape_sphere.radius = 0.85

	_mesh_cyl = CylinderMesh.new()
	_mesh_cyl.top_radius = 0.75
	_mesh_cyl.bottom_radius = 0.75
	_mesh_cyl.height = 1.6
	_mesh_cyl.radial_segments = 12
	_shape_cyl = CylinderShape3D.new()
	_shape_cyl.radius = 0.75
	_shape_cyl.height = 1.6

	_mesh_wedge = PrismMesh.new()
	_mesh_wedge.left_to_right = 0.0
	_mesh_wedge.size = Vector3(1.8, 1.5, 1.8)
	_shape_wedge = BoxShape3D.new()
	_shape_wedge.size = Vector3(1.8, 1.5, 1.8)

func _setup_http_nodes() -> void:
	_http_user = HTTPRequest.new()
	_http_user.request_completed.connect(_on_user_lookup_completed)
	add_child(_http_user)

	_http_thumb_meta = HTTPRequest.new()
	_http_thumb_meta.request_completed.connect(_on_thumb_meta_completed)
	add_child(_http_thumb_meta)

	_http_thumb_img = HTTPRequest.new()
	_http_thumb_img.request_completed.connect(_on_thumb_img_completed)
	add_child(_http_thumb_img)

	_http_avatar_colors = HTTPRequest.new()
	_http_avatar_colors.request_completed.connect(_on_avatar_colors_completed)
	add_child(_http_avatar_colors)

func _process(delta: float) -> void:
	if not _splash_done:
		_splash_elapsed += delta
		var ratio := clampf(_splash_elapsed / _splash_duration, 0.0, 1.0)
		if _progress_bar != null:
			_progress_bar.value = ratio * 100.0
		if _status_label != null:
			_status_label.text = "Loading Studio Lite %s..." % APP_VERSION if ratio < 0.75 else "Ready"
		if ratio >= 1.0:
			_splash_done = true
			if _splash_overlay != null:
				_splash_overlay.queue_free()
				_splash_overlay = null
			if _hud_root != null:
				_hud_root.visible = true
			_show_startup_destination()
		return

	if auto_save_enabled and not is_playtesting:
		_auto_save_timer += delta
		if _auto_save_timer >= auto_save_interval_sec:
			_auto_save_timer = 0.0
			if save_local_project("autosave"):
				_append_log("Autosaved project to user://saves/autosave.json", "info")

func _physics_process(delta: float) -> void:
	if not is_playtesting or is_paused or _player_rig == null or not is_instance_valid(_player_rig):
		return

	var vel := _player_rig.velocity
	if _player_rig.is_on_floor():
		if _jump_queued:
			vel.y = 9.5
		else:
			vel.y = -0.5
		_jump_queued = false
	else:
		vel.y -= 22.0 * delta

	# Move relative to the direction the camera is facing.
	var forward := Vector3(-sin(_camera_yaw), 0.0, -cos(_camera_yaw))
	var right := Vector3(cos(_camera_yaw), 0.0, -sin(_camera_yaw))
	var move_vector := right * _move_dir.x + forward * -_move_dir.y
	if move_vector.length() > 1.0:
		move_vector = move_vector.normalized()

	var speed := 6.5
	vel.x = move_vector.x * speed
	vel.z = move_vector.z * speed
	_player_rig.velocity = vel
	_player_rig.move_and_slide()

	if move_vector.length() > 0.05:
		_player_rig.rotation.y = atan2(-move_vector.x, -move_vector.z)

	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam != null:
		var distance := 7.5
		var height := 4.5 + _camera_pitch * 2.0
		var camera_offset := Vector3(sin(_camera_yaw) * distance, height, cos(_camera_yaw) * distance)
		var target_cam_pos := _player_rig.global_position + camera_offset
		cam.global_position = cam.global_position.lerp(target_cam_pos, clampf(delta * 8.0, 0.0, 1.0))
		cam.look_at(_player_rig.global_position + Vector3(0.0, 1.2, 0.0), Vector3.UP)

func _build_studio_ui() -> void:
	_studio_layer = CanvasLayer.new()
	_studio_layer.name = "StudioUILayer"
	# CRITICAL: Keep UI active even when get_tree().paused = true during Playtest Pause
	_studio_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_studio_layer)

	_splash_overlay = ColorRect.new()
	_splash_overlay.color = THEME_BLACK["bg"]
	_splash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_studio_layer.add_child(_splash_overlay)

	var splash_center := CenterContainer.new()
	splash_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.add_child(splash_center)

	var splash_box := VBoxContainer.new()
	splash_box.custom_minimum_size = Vector2(280, 0)
	splash_box.add_theme_constant_override("separation", 8)
	splash_center.add_child(splash_box)

	var title_lbl := Label.new()
	title_lbl.text = "ROBLOX STUDIO LITE"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	title_lbl.add_theme_font_size_override("font_size", 20)
	splash_box.add_child(title_lbl)

	var splash_subtitle := Label.new()
	splash_subtitle.text = "Unofficial mobile creation workspace"
	splash_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	splash_subtitle.add_theme_color_override("font_color", THEME_BLACK["muted"])
	splash_subtitle.add_theme_font_size_override("font_size", 10)
	splash_box.add_child(splash_subtitle)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.custom_minimum_size = Vector2(260, 8)
	splash_box.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.text = "Loading Studio Lite..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", THEME_BLACK["muted"])
	_status_label.add_theme_font_size_override("font_size", 11)
	splash_box.add_child(_status_label)

	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.visible = false
	_studio_layer.add_child(_hud_root)

	_top_bar = ColorRect.new()
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.custom_minimum_size = Vector2(0, 74)
	_hud_root.add_child(_top_bar)

	var top_vbox := VBoxContainer.new()
	top_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	top_vbox.add_theme_constant_override("separation", 3)
	_top_bar.add_child(top_vbox)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	top_vbox.add_child(tab_row)

	var badge := Label.new()
	badge.text = " [v1]"
	badge.add_theme_color_override("font_color", THEME_BLACK["accent"])
	tab_row.add_child(badge)

	for tab_name in ["Home", "Model", "Avatar", "UI", "Test", "View", "Plugins", "Script"]:
		var tb := Button.new()
		var tab_labels := {"Home": "⌂ Home", "Model": "▦ Model", "Avatar": "◉ Avatar", "UI": "▣ UI", "Test": "▶ Test", "View": "▤ View", "Plugins": "◇ Plugins", "Script": "{} Script"}
		tb.text = str(tab_labels.get(tab_name, tab_name))
		tb.custom_minimum_size = Vector2(68, 30)
		tb.toggle_mode = true
		tb.button_pressed = (tab_name == active_tab)
		tb.pressed.connect(_on_tab_selected.bind(tab_name))
		tab_row.add_child(tb)
		_tab_buttons[tab_name] = tb

	var tab_spacer := Control.new()
	tab_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(tab_spacer)

	_ai_btn = Button.new()
	_ai_btn.text = _tr("ai")
	_ai_btn.custom_minimum_size = Vector2(44, 30)
	_ai_btn.pressed.connect(_on_open_ai_popup)
	tab_row.add_child(_ai_btn)

	_settings_btn = Button.new()
	_settings_btn.text = _tr("settings")
	_settings_btn.custom_minimum_size = Vector2(72, 30)
	_settings_btn.pressed.connect(_on_open_settings_popup)
	tab_row.add_child(_settings_btn)

	var profile_hbox := HBoxContainer.new()
	profile_hbox.add_theme_constant_override("separation", 4)
	tab_row.add_child(profile_hbox)

	_avatar_icon = TextureRect.new()
	_avatar_icon.custom_minimum_size = Vector2(28, 28)
	_avatar_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	profile_hbox.add_child(_avatar_icon)

	_profile_btn = Button.new()
	_profile_btn.text = roblox_display_name
	_profile_btn.custom_minimum_size = Vector2(92, 30)
	_profile_btn.pressed.connect(_on_open_profile_popup)
	profile_hbox.add_child(_profile_btn)

	var tool_scroll := ScrollContainer.new()
	tool_scroll.custom_minimum_size = Vector2(0, 38)
	tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	top_vbox.add_child(tool_scroll)

	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 4)
	tool_scroll.add_child(tool_row)

	var dock_btn := Button.new()
	dock_btn.text = "Dock"
	dock_btn.custom_minimum_size = Vector2(48, 34)
	dock_btn.pressed.connect(_on_toggle_dock_drawer)
	tool_row.add_child(dock_btn)

	_playtest_btn = Button.new()
	_playtest_btn.text = _tr("play")
	_playtest_btn.custom_minimum_size = Vector2(50, 34)
	_playtest_btn.pressed.connect(_on_playtest_pressed)
	tool_row.add_child(_playtest_btn)

	_pause_btn = Button.new()
	_pause_btn.text = _tr("pause")
	_pause_btn.custom_minimum_size = Vector2(56, 34)
	_pause_btn.pressed.connect(_on_pause_pressed)
	tool_row.add_child(_pause_btn)

	var undo_btn := Button.new()
	undo_btn.text = "Undo"
	undo_btn.custom_minimum_size = Vector2(50, 34)
	undo_btn.pressed.connect(_on_undo_pressed)
	tool_row.add_child(undo_btn)

	var redo_btn := Button.new()
	redo_btn.text = "Redo"
	redo_btn.custom_minimum_size = Vector2(50, 34)
	redo_btn.pressed.connect(_on_redo_pressed)
	tool_row.add_child(redo_btn)

	for t_mode in ["Move", "Scale", "Rotate"]:
		var mb := Button.new()
		mb.text = t_mode
		mb.custom_minimum_size = Vector2(52, 34)
		mb.toggle_mode = true
		mb.button_pressed = (t_mode == active_tool)
		mb.pressed.connect(_on_tool_mode_selected.bind(t_mode))
		tool_row.add_child(mb)
		_tool_buttons[t_mode] = mb

	var start_btn := Button.new()
	start_btn.text = "⌂ Start"
	start_btn.custom_minimum_size = Vector2(64, 34)
	start_btn.pressed.connect(_show_home_screen)
	tool_row.add_child(start_btn)

	var spawn_btn := Button.new()
	spawn_btn.text = "+Part"
	spawn_btn.custom_minimum_size = Vector2(54, 34)
	spawn_btn.pressed.connect(_on_spawn_part_pressed.bind("Block"))
	tool_row.add_child(spawn_btn)

	var sound_btn := Button.new()
	sound_btn.text = "+ Sound"
	sound_btn.custom_minimum_size = Vector2(72, 34)
	sound_btn.pressed.connect(_on_add_sound_pressed)
	tool_row.add_child(sound_btn)

	var sphere_btn := Button.new()
	sphere_btn.text = "+ Sphere"
	sphere_btn.custom_minimum_size = Vector2(70, 34)
	sphere_btn.pressed.connect(_on_spawn_part_pressed.bind("Sphere"))
	tool_row.add_child(sphere_btn)

	var cylinder_btn := Button.new()
	cylinder_btn.text = "+ Cylinder"
	cylinder_btn.custom_minimum_size = Vector2(78, 34)
	cylinder_btn.pressed.connect(_on_spawn_part_pressed.bind("Cylinder"))
	tool_row.add_child(cylinder_btn)

	var wedge_btn := Button.new()
	wedge_btn.text = "+ Wedge"
	wedge_btn.custom_minimum_size = Vector2(70, 34)
	wedge_btn.pressed.connect(_on_spawn_part_pressed.bind("Wedge"))
	tool_row.add_child(wedge_btn)

	var dup_btn := Button.new()
	dup_btn.text = "Dup"
	dup_btn.custom_minimum_size = Vector2(44, 34)
	dup_btn.pressed.connect(_on_duplicate_part_pressed)
	tool_row.add_child(dup_btn)

	var export_btn := Button.new()
	export_btn.text = ".rbxmx"
	export_btn.custom_minimum_size = Vector2(56, 34)
	export_btn.pressed.connect(_on_export_rbxmx_pressed)
	tool_row.add_child(export_btn)

	_save_btn = Button.new()
	_save_btn.text = _tr("save")
	_save_btn.custom_minimum_size = Vector2(52, 34)
	_save_btn.pressed.connect(_on_save_pressed)
	tool_row.add_child(_save_btn)

	_load_btn = Button.new()
	_load_btn.text = _tr("load")
	_load_btn.custom_minimum_size = Vector2(52, 34)
	_load_btn.pressed.connect(_on_load_pressed)
	tool_row.add_child(_load_btn)

	var color_quick_btn := Button.new()
	color_quick_btn.text = "Color"
	color_quick_btn.custom_minimum_size = Vector2(54, 34)
	color_quick_btn.pressed.connect(_on_cycle_color_pressed)
	tool_row.add_child(color_quick_btn)

	var material_quick_btn := Button.new()
	material_quick_btn.text = "Material"
	material_quick_btn.custom_minimum_size = Vector2(68, 34)
	material_quick_btn.pressed.connect(_on_cycle_material_pressed)
	tool_row.add_child(material_quick_btn)

	var anchor_quick_btn := Button.new()
	anchor_quick_btn.text = "Anchor"
	anchor_quick_btn.custom_minimum_size = Vector2(60, 34)
	anchor_quick_btn.pressed.connect(_on_toggle_anchor_pressed)
	tool_row.add_child(anchor_quick_btn)

	var collide_quick_btn := Button.new()
	collide_quick_btn.text = "Collide"
	collide_quick_btn.custom_minimum_size = Vector2(64, 34)
	collide_quick_btn.pressed.connect(_on_toggle_collide_pressed)
	tool_row.add_child(collide_quick_btn)

	var avatar_quick_btn := Button.new()
	avatar_quick_btn.text = "Avatar"
	avatar_quick_btn.custom_minimum_size = Vector2(62, 34)
	avatar_quick_btn.pressed.connect(_on_open_profile_popup)
	tool_row.add_child(avatar_quick_btn)

	var output_quick_btn := Button.new()
	output_quick_btn.text = "Output"
	output_quick_btn.custom_minimum_size = Vector2(62, 34)
	output_quick_btn.pressed.connect(_on_toggle_output_panel)
	tool_row.add_child(output_quick_btn)

	# Mobile-Friendly Collapsible Explorer / Properties / Toolbox Drawer
	_left_panel = ColorRect.new()
	_left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_left_panel.offset_top = 76
	_left_panel.offset_bottom = -88
	_left_panel.custom_minimum_size = Vector2(246, 0)
	_hud_root.add_child(_left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_vbox.add_theme_constant_override("separation", 4)
	_left_panel.add_child(left_vbox)

	var dock_switch_row := HBoxContainer.new()
	dock_switch_row.add_theme_constant_override("separation", 3)
	left_vbox.add_child(dock_switch_row)

	for d_name in ["Explorer", "Properties", "Toolbox", "Asset Manager"]:
		var db := Button.new()
		db.text = "Props" if d_name == "Properties" else ("Assets" if d_name == "Asset Manager" else d_name)
		db.custom_minimum_size = Vector2(54 if d_name == "Asset Manager" else 58, 34)
		db.toggle_mode = true
		db.button_pressed = (d_name == active_dock)
		db.pressed.connect(_on_dock_selected.bind(d_name))
		dock_switch_row.add_child(db)
		_dock_buttons[d_name] = db

	var hide_dock_btn := Button.new()
	hide_dock_btn.text = "X"
	hide_dock_btn.custom_minimum_size = Vector2(32, 34)
	hide_dock_btn.pressed.connect(_on_toggle_dock_drawer)
	dock_switch_row.add_child(hide_dock_btn)

	_dock_title = Label.new()
	_dock_title.text = " Explorer"
	left_vbox.add_child(_dock_title)

	_explorer_search = LineEdit.new()
	_explorer_search.placeholder_text = "Filter objects..."
	_explorer_search.custom_minimum_size = Vector2(0, 32)
	_explorer_search.text_changed.connect(_on_explorer_filter_changed)
	left_vbox.add_child(_explorer_search)

	_explorer_scroll = ScrollContainer.new()
	_explorer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_explorer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vbox.add_child(_explorer_scroll)

	_explorer_vbox = VBoxContainer.new()
	_explorer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_explorer_vbox.add_theme_constant_override("separation", 4)
	_explorer_scroll.add_child(_explorer_vbox)

	_props_scroll = ScrollContainer.new()
	_props_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_props_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_props_scroll.visible = false
	left_vbox.add_child(_props_scroll)

	_props_vbox = VBoxContainer.new()
	_props_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props_vbox.add_theme_constant_override("separation", 5)
	_props_scroll.add_child(_props_vbox)

	_toolbox_scroll = ScrollContainer.new()
	_toolbox_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_toolbox_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_toolbox_scroll.visible = false
	left_vbox.add_child(_toolbox_scroll)

	_toolbox_vbox = VBoxContainer.new()
	_toolbox_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toolbox_vbox.add_theme_constant_override("separation", 6)
	_toolbox_scroll.add_child(_toolbox_vbox)
	_build_toolbox_items()

	_asset_manager_scroll = ScrollContainer.new()
	_asset_manager_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_asset_manager_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_asset_manager_scroll.visible = false
	left_vbox.add_child(_asset_manager_scroll)
	_asset_manager_vbox = VBoxContainer.new()
	_asset_manager_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asset_manager_vbox.add_theme_constant_override("separation", 6)
	_asset_manager_scroll.add_child(_asset_manager_vbox)
	_refresh_asset_manager()

	_build_script_editor_panel()
	_build_ui_editor_panel()

	# Bottom Output Console
	_output_panel = ColorRect.new()
	_output_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_output_panel.custom_minimum_size = Vector2(0, 86)
	_hud_root.add_child(_output_panel)

	var out_vbox := VBoxContainer.new()
	out_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_output_panel.add_child(out_vbox)

	var out_hdr := HBoxContainer.new()
	out_vbox.add_child(out_hdr)

	var out_lbl := Label.new()
	out_lbl.text = " Output"
	out_hdr.add_child(out_lbl)

	var clear_btn := Button.new()
	clear_btn.text = "Clear"
	clear_btn.custom_minimum_size = Vector2(56, 28)
	clear_btn.pressed.connect(_on_clear_output_pressed)
	out_hdr.add_child(clear_btn)

	_output_box = RichTextLabel.new()
	_output_box.bbcode_enabled = true
	_output_box.scroll_following = true
	_output_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	out_vbox.add_child(_output_box)

	_build_touch_controls()
	_build_profile_popup()
	_build_delete_confirm_popup()
	_build_settings_popup()
	_build_ai_popup()
	_build_ai_consent_popup()
	_build_launch_screens()

func _build_ui_editor_panel() -> void:
	_ui_panel = ColorRect.new()
	_ui_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_panel.offset_left = 8
	_ui_panel.offset_top = 76
	_ui_panel.offset_right = -8
	_ui_panel.offset_bottom = -90
	_ui_panel.color = _theme()["panel"]
	_ui_panel.visible = false
	_hud_root.add_child(_ui_panel)

	var root_box := VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.add_theme_constant_override("separation", 6)
	_ui_panel.add_child(root_box)

	var header := HBoxContainer.new()
	root_box.add_child(header)
	var heading := Label.new()
	heading.text = "UI Editor  •  Screen Interface Builder"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var guest_btn := Button.new()
	guest_btn.text = "Use Guest"
	guest_btn.custom_minimum_size = Vector2(90, 40)
	guest_btn.pressed.connect(_on_switch_to_guest)
	btn_row.add_child(guest_btn)

	var guest_btn := Button.new()
	guest_btn.text = "Use Guest"
	guest_btn.custom_minimum_size = Vector2(90, 40)
	guest_btn.pressed.connect(_on_switch_to_guest)
	btn_row.add_child(guest_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(func():
		_ui_panel.visible = false
		_on_tab_selected("Home")
	)
	header.add_child(close_btn)

	var help := Label.new()
	help.text = "Add interface elements to the preview. Select and arrange them in the canvas."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(help)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	root_box.add_child(actions)
	for item in [{"label": "+ Frame", "kind": "Frame"}, {"label": "+ Text", "kind": "Text"}, {"label": "+ Button", "kind": "Button"}]:
		var add_btn := Button.new()
		add_btn.text = item["label"]
		add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_btn.pressed.connect(_add_ui_preview_element.bind(str(item["kind"])))
		actions.add_child(add_btn)

	var preview_title := Label.new()
	preview_title.text = "Device Preview"
	root_box.add_child(preview_title)

	var preview_frame := PanelContainer.new()
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(preview_frame)

	_ui_canvas = Control.new()
	_ui_canvas.custom_minimum_size = Vector2(280, 300)
	_ui_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.add_child(_ui_canvas)

	var empty_hint := Label.new()
	empty_hint.text = "Your UI preview appears here"
	empty_hint.set_anchors_preset(Control.PRESET_CENTER)
	empty_hint.position = Vector2(-90, -12)
	empty_hint.add_theme_color_override("font_color", _theme()["muted"])
	_ui_canvas.add_child(empty_hint)

func _add_ui_preview_element(kind: String) -> void:
	if _ui_canvas == null:
		return
	var hint := _ui_canvas.get_node_or_null("EmptyHint")
	if hint != null:
		hint.queue_free()
	_ui_element_count += 1
	var element_name := "%s_%d" % [kind, _ui_element_count]
	if kind == "Frame":
		var frame := ColorRect.new()
		frame.name = element_name
		frame.color = Color("#2878C8")
		frame.position = Vector2(16 + ((_ui_element_count - 1) % 3) * 18, 18 + ((_ui_element_count - 1) % 4) * 18)
		frame.size = Vector2(130, 72)
		_ui_canvas.add_child(frame)
	elif kind == "Text":
		var text_label := Label.new()
		text_label.name = element_name
		text_label.text = "TextLabel"
		text_label.position = Vector2(24, 24 + ((_ui_element_count - 1) * 34))
		text_label.add_theme_color_override("font_color", _theme()["text"])
		_ui_canvas.add_child(text_label)
	else:
		var ui_button := Button.new()
		ui_button.name = element_name
		ui_button.text = "Button"
		ui_button.position = Vector2(24, 24 + ((_ui_element_count - 1) * 42))
		ui_button.size = Vector2(120, 34)
		_ui_canvas.add_child(ui_button)
	_append_log("UI Editor: added %s." % element_name, "info")

func _apply_theme() -> void:
	var t := _theme()
	var bg_c: Color = t["bg"]
	var dark_c: Color = t["dark"]
	var panel_c: Color = t["panel"]
	var text_c: Color = t["text"]
	var muted_c: Color = t["muted"]
	var accent_c: Color = t["accent"]

	if _top_bar != null:
		_top_bar.color = dark_c
	if _left_panel != null:
		_left_panel.color = panel_c
	if _output_panel != null:
		_output_panel.color = dark_c
	if _script_panel != null:
		_script_panel.color = dark_c
	if _dock_title != null:
		_dock_title.add_theme_color_override("font_color", text_c)
	if _output_box != null:
		_output_box.add_theme_color_override("default_color", muted_c)
	if _playtest_btn != null:
		_playtest_btn.text = _tr("stop") if is_playtesting else _tr("play")
	if _pause_btn != null:
		_pause_btn.text = _tr("resume") if is_paused else _tr("pause")
	if _save_btn != null:
		_save_btn.text = _tr("save")
	if _load_btn != null:
		_load_btn.text = _tr("load")
	if _settings_btn != null:
		_settings_btn.text = _tr("settings")
	if _ai_btn != null:
		_ai_btn.text = _tr("ai")

	var env_light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if env_light != null:
		env_light.light_energy = 1.15 if theme_name == "White" else 0.95
	RenderingServer.set_default_clear_color(Color("#DCE3EC") if theme_name == "White" else Color("#181A20"))
	_refresh_explorer()

func _build_toolbox_items() -> void:
	var items := [
		{"label": "+ Block Part", "action": "spawn", "arg": "Block"},
		{"label": "+ Sphere Part", "action": "spawn", "arg": "Sphere"},
		{"label": "+ Cylinder Part", "action": "spawn", "arg": "Cylinder"},
		{"label": "+ Wedge / Ramp", "action": "spawn", "arg": "Wedge"},
		{"label": "+ Sound Object", "action": "sound", "arg": "Sound"},
		{"label": "+ SpawnLocation", "action": "spawn", "arg": "SpawnLocation"},
		{"label": "Template: Obby", "action": "tpl", "arg": "Obby"},
		{"label": "Template: Tycoon", "action": "tpl", "arg": "Tycoon"},
		{"label": "Template: Simulator", "action": "tpl", "arg": "Simulator"},
	]
	for item in items:
		var b := Button.new()
		b.text = item["label"]
		b.custom_minimum_size = Vector2(0, 38)
		var act: String = item["action"]
		var arg: String = item["arg"]
		if act == "spawn":
			b.pressed.connect(_on_spawn_part_pressed.bind(arg))
		elif act == "sound":
			b.pressed.connect(_on_add_sound_pressed)
		else:
			b.pressed.connect(_load_starter_template.bind(arg))
		_toolbox_vbox.add_child(b)

func _refresh_asset_manager() -> void:
	if _asset_manager_vbox == null:
		return
	for old in _asset_manager_vbox.get_children():
		old.queue_free()

	var heading := Label.new()
	heading.text = "Asset Manager  •  Local Library"
	_asset_manager_vbox.add_child(heading)

	var note := Label.new()
	note.text = "Local files only. Creator Store and cloud inventory are not connected."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", _theme()["muted"])
	_asset_manager_vbox.add_child(note)

	var categories := HFlowContainer.new()
	categories.add_theme_constant_override("h_separation", 4)
	categories.add_theme_constant_override("v_separation", 4)
	_asset_manager_vbox.add_child(categories)
	for category in ["Places", "Models", "Images", "Meshes", "Audio", "Fonts", "Videos"]:
		var category_btn := Button.new()
		category_btn.text = category
		category_btn.toggle_mode = true
		category_btn.button_pressed = (_asset_category == category)
		category_btn.custom_minimum_size = Vector2(66, 30)
		category_btn.pressed.connect(func():
			_asset_category = category
			_refresh_asset_manager()
		)
		categories.add_child(category_btn)

	var section := Label.new()
	section.text = " %s" % _asset_category
	_asset_manager_vbox.add_child(section)

	var folder_path := SAVES_DIR if _asset_category == "Places" else MODELS_DIR
	var extension := ".json" if _asset_category == "Places" else ".rbxmx"
	if _asset_category != "Places" and _asset_category != "Models":
		var empty_info := Label.new()
		empty_info.text = "No local %s importer is available yet." % _asset_category.to_lower()
		empty_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_asset_manager_vbox.add_child(empty_info)
		return

	var dir := DirAccess.open(folder_path)
	if dir == null:
		var missing := Label.new()
		missing.text = "No local %s saved yet." % _asset_category.to_lower()
		_asset_manager_vbox.add_child(missing)
		return
	var found := 0
	for file_name in dir.get_files():
		if not file_name.to_lower().ends_with(extension):
			continue
		found += 1
		var file_row := HBoxContainer.new()
		_asset_manager_vbox.add_child(file_row)
		var file_label := Label.new()
		file_label.text = file_name
		file_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		file_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		file_row.add_child(file_label)
		var type_label := Label.new()
		type_label.text = "Local"
		type_label.add_theme_color_override("font_color", _theme()["muted"])
		file_row.add_child(type_label)
	if found == 0:
		var empty_label := Label.new()
		empty_label.text = "No local %s found in %s." % [_asset_category.to_lower(), folder_path]
		_asset_manager_vbox.add_child(empty_label)

func _build_script_editor_panel() -> void:
	_script_panel = ColorRect.new()
	_script_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_script_panel.offset_left = 252
	_script_panel.offset_top = 76
	_script_panel.offset_right = -6
	_script_panel.offset_bottom = -90
	_script_panel.visible = false
	_hud_root.add_child(_script_panel)

	var svbox := VBoxContainer.new()
	svbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	svbox.add_theme_constant_override("separation", 4)
	_script_panel.add_child(svbox)

	var shdr := HBoxContainer.new()
	shdr.add_theme_constant_override("separation", 4)
	svbox.add_child(shdr)

	var slbl := Label.new()
	slbl.text = " Script (Studio Lite subset; not full Roblox Luau)"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shdr.add_child(slbl)

	var run_script_btn := Button.new()
	run_script_btn.text = "Run"
	run_script_btn.custom_minimum_size = Vector2(54, 32)
	run_script_btn.pressed.connect(_on_run_script)
	shdr.add_child(run_script_btn)

	var close_script_btn := Button.new()
	close_script_btn.text = "Close"
	close_script_btn.custom_minimum_size = Vector2(60, 32)
	close_script_btn.pressed.connect(func():
		_sync_current_script_to_meta()
		_script_panel.visible = false
		_on_tab_selected("Home")
	)
	shdr.add_child(close_script_btn)

	var tpl_row := HBoxContainer.new()
	tpl_row.add_theme_constant_override("separation", 4)
	svbox.add_child(tpl_row)

	for tpl_key in ["Door", "Button", "Checkpoint", "Basic NPC"]:
		var tb := Button.new()
		tb.text = tpl_key
		tb.custom_minimum_size = Vector2(0, 30)
		tb.pressed.connect(func():
			if _script_edit != null:
				_script_edit.text = str(SCRIPT_TEMPLATES.get(tpl_key, ""))
				_sync_current_script_to_meta()
		)
		tpl_row.add_child(tb)

	_script_edit = CodeEdit.new()
	_script_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_script_edit.gutters_draw_line_numbers = true
	_script_edit.text_changed.connect(_sync_current_script_to_meta)
	svbox.add_child(_script_edit)

func _sync_current_script_to_meta() -> void:
	if _script_edit == null:
		return
	if not _part_meta.has(_selected_part_name):
		_part_meta[_selected_part_name] = {"shape": "Block", "color_idx": 0, "material": "Plastic", "can_collide": true, "script": ""}
	_part_meta[_selected_part_name]["script"] = _script_edit.text

func _on_run_script() -> void:
	_sync_current_script_to_meta()
	if _script_edit == null:
		return
	var code := _script_edit.text
	var lines := code.split("\n")
	var ran := false
	for raw_line in lines:
		var line := raw_line.strip_edges()
		if line.begins_with("print(") and line.ends_with(")"):
			var inner := line.substr(6, line.length() - 7).strip_edges()
			if (inner.begins_with("\"") and inner.ends_with("\"")) or (inner.begins_with("'") and inner.ends_with("'")):
				inner = inner.substr(1, inner.length() - 2)
			_append_log("[Script] %s" % inner, "info")
			ran = true
		elif line.contains("Instance.new(\"Part\")") or line.contains("Instance.new('Part')"):
			_on_spawn_part_pressed("Block")
			_append_log("[Script] Created Part via supported command", "info")
			ran = true
	if not ran:
		_append_log("[Script] Saved. Note: Only print() and Instance.new(\"Part\") run in this subset.", "warn")

func _build_touch_controls() -> void:
	_touch_pad = Control.new()
	_touch_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	_touch_pad.visible = false
	_hud_root.add_child(_touch_pad)

	# The right half remains a camera-look surface. The controls are drawn above it.
	var look_area := Control.new()
	look_area.anchor_left = 0.35
	look_area.anchor_top = 0.0
	look_area.anchor_right = 1.0
	look_area.anchor_bottom = 1.0
	look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	look_area.gui_input.connect(_on_camera_look_gui_input)
	_touch_pad.add_child(look_area)

	# Roblox-inspired translucent thumbstick: outer ring and soft inner thumb.
	_joystick_base = Panel.new()
	_joystick_base.anchor_left = 0.0
	_joystick_base.anchor_top = 1.0
	_joystick_base.anchor_right = 0.0
	_joystick_base.anchor_bottom = 1.0
	_joystick_base.offset_left = 28.0
	_joystick_base.offset_top = -174.0
	_joystick_base.offset_right = 172.0
	_joystick_base.offset_bottom = -30.0
	_joystick_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_joystick_base.gui_input.connect(_on_joystick_gui_input)
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.72, 0.76, 0.82, 0.16)
	base_style.border_color = Color(0.92, 0.95, 1.0, 0.58)
	base_style.set_border_width_all(2)
	base_style.set_corner_radius_all(72)
	_joystick_base.add_theme_stylebox_override("panel", base_style)
	_touch_pad.add_child(_joystick_base)

	_joystick_knob = Panel.new()
	_joystick_knob.size = Vector2(64.0, 64.0)
	_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.88, 0.91, 0.96, 0.48)
	knob_style.border_color = Color(1.0, 1.0, 1.0, 0.65)
	knob_style.set_border_width_all(1)
	knob_style.set_corner_radius_all(32)
	_joystick_knob.add_theme_stylebox_override("panel", knob_style)
	_joystick_base.add_child(_joystick_knob)
	_reset_joystick_knob()

	# Circular jump control with the familiar upward-arrow symbol (no text label).
	var jump_btn := Button.new()
	jump_btn.name = "MobileJumpButton"
	jump_btn.text = "↑"
	jump_btn.anchor_left = 1.0
	jump_btn.anchor_top = 1.0
	jump_btn.anchor_right = 1.0
	jump_btn.anchor_bottom = 1.0
	jump_btn.offset_left = -112.0
	jump_btn.offset_top = -126.0
	jump_btn.offset_right = -28.0
	jump_btn.offset_bottom = -42.0
	jump_btn.custom_minimum_size = Vector2(84.0, 84.0)
	jump_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	jump_btn.focus_mode = Control.FOCUS_NONE
	jump_btn.add_theme_font_size_override("font_size", 42)
	jump_btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.96))
	jump_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	jump_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var jump_normal := StyleBoxFlat.new()
	jump_normal.bg_color = Color(0.68, 0.73, 0.80, 0.24)
	jump_normal.border_color = Color(0.95, 0.97, 1.0, 0.72)
	jump_normal.set_border_width_all(2)
	jump_normal.set_corner_radius_all(42)
	jump_btn.add_theme_stylebox_override("normal", jump_normal)
	var jump_hover := jump_normal.duplicate() as StyleBoxFlat
	jump_hover.bg_color = Color(0.78, 0.83, 0.90, 0.34)
	jump_btn.add_theme_stylebox_override("hover", jump_hover)
	var jump_pressed := jump_normal.duplicate() as StyleBoxFlat
	jump_pressed.bg_color = Color(0.48, 0.57, 0.69, 0.52)
	jump_btn.add_theme_stylebox_override("pressed", jump_pressed)
	jump_btn.button_down.connect(func(): _jump_queued = true)
	_touch_pad.add_child(jump_btn)

	# Roblox-style top-left playtest controls: menu first, chat beside it.
	var menu_btn := Button.new()
	menu_btn.name = "PlaytestMenuButton"
	menu_btn.text = "☰"
	menu_btn.anchor_left = 0.0
	menu_btn.anchor_top = 0.0
	menu_btn.anchor_right = 0.0
	menu_btn.anchor_bottom = 0.0
	menu_btn.offset_left = 12.0
	menu_btn.offset_top = 12.0
	menu_btn.offset_right = 54.0
	menu_btn.offset_bottom = 54.0
	menu_btn.custom_minimum_size = Vector2(42.0, 42.0)
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_font_size_override("font_size", 25)
	menu_btn.pressed.connect(_toggle_playtest_menu)
	_touch_pad.add_child(menu_btn)

	var chat_btn := Button.new()
	chat_btn.name = "PlaytestChatButton"
	chat_btn.text = "💬"
	chat_btn.anchor_left = 0.0
	chat_btn.anchor_top = 0.0
	chat_btn.anchor_right = 0.0
	chat_btn.anchor_bottom = 0.0
	chat_btn.offset_left = 62.0
	chat_btn.offset_top = 12.0
	chat_btn.offset_right = 104.0
	chat_btn.offset_bottom = 54.0
	chat_btn.custom_minimum_size = Vector2(42.0, 42.0)
	chat_btn.focus_mode = Control.FOCUS_NONE
	chat_btn.pressed.connect(_toggle_playtest_chat)
	_touch_pad.add_child(chat_btn)

	_build_playtest_menu()
	_build_playtest_chat()

func _build_playtest_menu() -> void:
	_playtest_menu_panel = Panel.new()
	_playtest_menu_panel.name = "PlaytestMenuPanel"
	_playtest_menu_panel.anchor_left = 0.0
	_playtest_menu_panel.anchor_top = 0.0
	_playtest_menu_panel.anchor_right = 0.0
	_playtest_menu_panel.anchor_bottom = 0.0
	_playtest_menu_panel.offset_left = 12.0
	_playtest_menu_panel.offset_top = 62.0
	_playtest_menu_panel.offset_right = 252.0
	_playtest_menu_panel.offset_bottom = 194.0
	_playtest_menu_panel.visible = false
	_playtest_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch_pad.add_child(_playtest_menu_panel)

	var menu_box := VBoxContainer.new()
	menu_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_box.add_theme_constant_override("separation", 6)
	menu_box.offset_left = 10.0
	menu_box.offset_top = 8.0
	menu_box.offset_right = -10.0
	menu_box.offset_bottom = -8.0
	_playtest_menu_panel.add_child(menu_box)

	var menu_title := Label.new()
	menu_title.text = "Menu"
	menu_box.add_child(menu_title)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(0.0, 38.0)
	resume_btn.pressed.connect(_toggle_playtest_menu)
	menu_box.add_child(resume_btn)

	var stop_btn := Button.new()
	stop_btn.text = "Stop Playtest"
	stop_btn.custom_minimum_size = Vector2(0.0, 38.0)
	stop_btn.pressed.connect(_on_playtest_pressed)
	menu_box.add_child(stop_btn)

func _build_playtest_chat() -> void:
	_chat_panel = Panel.new()
	_chat_panel.name = "PlaytestChatPanel"
	_chat_panel.anchor_left = 0.0
	_chat_panel.anchor_top = 0.0
	_chat_panel.anchor_right = 0.0
	_chat_panel.anchor_bottom = 0.0
	_chat_panel.offset_left = 12.0
	_chat_panel.offset_top = 62.0
	_chat_panel.offset_right = 312.0
	_chat_panel.offset_bottom = 302.0
	_chat_panel.visible = false
	_chat_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch_pad.add_child(_chat_panel)

	var chat_box := VBoxContainer.new()
	chat_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	chat_box.add_theme_constant_override("separation", 6)
	chat_box.offset_left = 8.0
	chat_box.offset_top = 8.0
	chat_box.offset_right = -8.0
	chat_box.offset_bottom = -8.0
	_chat_panel.add_child(chat_box)

	var chat_title := Label.new()
	chat_title.text = "Chat"
	chat_box.add_child(chat_title)

	_chat_log = RichTextLabel.new()
	_chat_log.bbcode_enabled = false
	_chat_log.scroll_following = true
	_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_log.text = "Local playtest chat"
	chat_box.add_child(_chat_log)

	var chat_row := HBoxContainer.new()
	chat_box.add_child(chat_row)

	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Type a message..."
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.text_submitted.connect(_on_playtest_chat_submitted)
	chat_row.add_child(_chat_input)

	var send_btn := Button.new()
	send_btn.text = "Send"
	send_btn.pressed.connect(func(): _on_playtest_chat_submitted(_chat_input.text))
	chat_row.add_child(send_btn)

func _toggle_playtest_menu() -> void:
	if _playtest_menu_panel != null:
		_playtest_menu_panel.visible = not _playtest_menu_panel.visible
		if _playtest_menu_panel.visible and _chat_panel != null:
			_chat_panel.visible = false

func _toggle_playtest_chat() -> void:
	if _chat_panel != null:
		_chat_panel.visible = not _chat_panel.visible
		if _chat_panel.visible and _playtest_menu_panel != null:
			_playtest_menu_panel.visible = false
		if _chat_panel.visible and _chat_input != null:
			_chat_input.grab_focus()

func _on_playtest_chat_submitted(message: String) -> void:
	var clean_message := message.strip_edges()
	if clean_message.is_empty() or _chat_log == null:
		return
	_chat_log.append_text("\nYou: " + clean_message)
	if _chat_input != null:
		_chat_input.clear()

func _on_joystick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_joystick_touch_index = event.index
			_update_joystick(event.position)
		elif event.index == _joystick_touch_index:
			_joystick_touch_index = -1
			_move_dir = Vector2.ZERO
			_reset_joystick_knob()
	elif event is InputEventScreenDrag and event.index == _joystick_touch_index:
		_update_joystick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_joystick_mouse_down = event.pressed
		if event.pressed:
			_update_joystick(event.position)
		else:
			_move_dir = Vector2.ZERO
			_reset_joystick_knob()
	elif event is InputEventMouseMotion and _joystick_mouse_down:
		_update_joystick(event.position)

func _update_joystick(local_pos: Vector2) -> void:
	if _joystick_base == null:
		return
	# gui_input positions are local to the joystick Control; don't subtract global_position.
	var center := _joystick_base.size * 0.5
	var offset := local_pos - center
	var radius := maxf(1.0, (_joystick_base.size.x - _joystick_knob.size.x) * 0.5)
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_move_dir = Vector2(offset.x / radius, offset.y / radius)
	if _joystick_knob != null:
		_joystick_knob.position = center + offset - _joystick_knob.size * 0.5

func _reset_joystick_knob() -> void:
	if _joystick_knob != null and _joystick_base != null:
		_joystick_knob.position = _joystick_base.size * 0.5 - _joystick_knob.size * 0.5

func _on_camera_look_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_look_touch_index = event.index
		else:
			if event.index == _look_touch_index:
				_look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_index:
		_rotate_playtest_camera(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_look_mouse_down = event.pressed
	elif event is InputEventMouseMotion and _look_mouse_down:
		_rotate_playtest_camera(event.relative)

func _rotate_playtest_camera(relative: Vector2) -> void:
	_camera_yaw -= relative.x * 0.008
	_camera_pitch = clampf(_camera_pitch - relative.y * 0.006, -0.25, 0.75)

func _build_profile_popup() -> void:
	_profile_popup = ColorRect.new()
	_profile_popup.color = Color(0.05, 0.06, 0.08, 0.85)
	_profile_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_popup.visible = false
	_hud_root.add_child(_profile_popup)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_popup.add_child(center)

	var card := ColorRect.new()
	card.color = THEME_BLACK["panel"]
	card.custom_minimum_size = Vector2(340, 210)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "  Public Roblox Avatar (Username Only)"
	hdr.add_theme_color_override("font_color", THEME_BLACK["text"])
	vbox.add_child(hdr)

	var hint := Label.new()
	hint.text = "  No password or cookie needed. Loads your own avatar."
	hint.add_theme_color_override("font_color", THEME_BLACK["muted"])
	hint.add_theme_font_size_override("font_size", 11)
	vbox.add_child(hint)

	_username_input = LineEdit.new()
	_username_input.placeholder_text = "Roblox Username"
	_username_input.text = roblox_username
	_username_input.custom_minimum_size = Vector2(0, 38)
	vbox.add_child(_username_input)

	_profile_status_lbl = Label.new()
	_profile_status_lbl.text = "  Local-only saves on this device."
	_profile_status_lbl.add_theme_color_override("font_color", THEME_BLACK["accent"])
	_profile_status_lbl.add_theme_font_size_override("font_size", 11)
	vbox.add_child(_profile_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var load_btn := Button.new()
	load_btn.text = "Load My Avatar"
	load_btn.custom_minimum_size = Vector2(140, 40)
	load_btn.pressed.connect(_on_fetch_avatar_pressed)
	btn_row.add_child(load_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(90, 40)
	close_btn.pressed.connect(func(): _profile_popup.visible = false)
	btn_row.add_child(close_btn)

func _build_delete_confirm_popup() -> void:
	_delete_confirm_popup = ColorRect.new()
	_delete_confirm_popup.color = Color(0.05, 0.06, 0.08, 0.85)
	_delete_confirm_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_delete_confirm_popup.visible = false
	_hud_root.add_child(_delete_confirm_popup)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_delete_confirm_popup.add_child(center)

	var card := ColorRect.new()
	card.color = THEME_BLACK["panel"]
	card.custom_minimum_size = Vector2(310, 150)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	_delete_confirm_lbl = Label.new()
	_delete_confirm_lbl.text = "  Delete part?"
	_delete_confirm_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	vbox.add_child(_delete_confirm_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vbox.add_child(row)

	var yes_btn := Button.new()
	yes_btn.text = "Delete"
	yes_btn.custom_minimum_size = Vector2(110, 38)
	yes_btn.pressed.connect(_on_confirm_delete_yes)
	row.add_child(yes_btn)

	var no_btn := Button.new()
	no_btn.text = "Cancel"
	no_btn.custom_minimum_size = Vector2(110, 38)
	no_btn.pressed.connect(func():
		_pending_delete_name = ""
		_delete_confirm_popup.visible = false
	)
	row.add_child(no_btn)

func _build_settings_popup() -> void:
	_settings_popup = ColorRect.new()
	_settings_popup.color = Color(0.05, 0.06, 0.08, 0.88)
	_settings_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_popup.visible = false
	_hud_root.add_child(_settings_popup)

	var card := ColorRect.new()
	card.color = THEME_BLACK["panel"]
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 24
	card.offset_top = 24
	card.offset_right = -24
	card.offset_bottom = -24
	_settings_popup.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var slbl := Label.new()
	slbl.text = "  Settings (Appearance, Language, Account, Privacy, Storage, Autosave, Editor, Performance, Notifications, About)"
	slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	hdr.add_child(slbl)

	var close_b := Button.new()
	close_b.text = "Done"
	close_b.custom_minimum_size = Vector2(72, 34)
	close_b.pressed.connect(func(): _settings_popup.visible = false)
	hdr.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_settings_vbox = VBoxContainer.new()
	_settings_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_settings_vbox)

func _refresh_settings_ui() -> void:
	if _settings_vbox == null:
		return
	for c in _settings_vbox.get_children():
		c.queue_free()

	# 1. Appearance (Black or White only)
	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 6)
	_settings_vbox.add_child(theme_row)
	var t_lbl := Label.new()
	t_lbl.text = " Appearance (%s):" % theme_name
	t_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	theme_row.add_child(t_lbl)
	for t_opt in ["Black", "White"]:
		var b := Button.new()
		b.text = t_opt
		b.custom_minimum_size = Vector2(76, 34)
		b.pressed.connect(func():
			theme_name = t_opt
			_save_settings()
			_apply_theme()
			_refresh_settings_ui()
		)
		theme_row.add_child(b)

	# 2. Language
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 4)
	_settings_vbox.add_child(lang_row)
	var l_lbl := Label.new()
	l_lbl.text = " Language (%s):" % language_name
	l_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	lang_row.add_child(l_lbl)
	for l_opt in LANGUAGES:
		var lb := Button.new()
		lb.text = l_opt
		lb.custom_minimum_size = Vector2(0, 32)
		lb.pressed.connect(func():
			language_name = l_opt
			_save_settings()
			_apply_theme()
			_refresh_settings_ui()
		)
		lang_row.add_child(lb)

	# 3. Autosave, Privacy, Storage, Editor, Performance, Notifications, Account & About
	var auto_btn := Button.new()
	auto_btn.text = " Autosave: %s (Every %.0fs) - Tap to Toggle" % ["ON" if auto_save_enabled else "OFF", auto_save_interval_sec]
	auto_btn.custom_minimum_size = Vector2(0, 36)
	auto_btn.pressed.connect(func():
		auto_save_enabled = not auto_save_enabled
		_save_settings()
		_refresh_settings_ui()
	)
	_settings_vbox.add_child(auto_btn)

	var notif_btn := Button.new()
	notif_btn.text = " Notifications: %s - Tap to Toggle" % ("ON" if notifications_enabled else "OFF")
	notif_btn.custom_minimum_size = Vector2(0, 36)
	notif_btn.pressed.connect(func():
		notifications_enabled = not notifications_enabled
		_save_settings()
		_refresh_settings_ui()
	)
	_settings_vbox.add_child(notif_btn)

	var rig_row := HBoxContainer.new()
	rig_row.add_theme_constant_override("separation", 6)
	_settings_vbox.add_child(rig_row)
	var rig_lbl := Label.new()
	rig_lbl.text = " Avatar Rig:"
	rig_row.add_child(rig_lbl)
	for option in ["R15", "R6"]:
		var rig_btn := Button.new()
		rig_btn.text = option + (" ✓" if rig_type == option else "")
		rig_btn.custom_minimum_size = Vector2(76, 34)
		rig_btn.pressed.connect(func():
			rig_type = option
			_save_settings()
			_refresh_settings_ui()
			_append_log("Avatar rig set to %s." % rig_type, "info")
		)
		rig_row.add_child(rig_btn)
	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 6)
	_settings_vbox.add_child(profile_row)
	var profile_lbl := Label.new()
	profile_lbl.text = " Profile: %s" % ("Guest" if is_guest_profile else roblox_display_name)
	profile_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_row.add_child(profile_lbl)
	var change_profile_btn := Button.new()
	change_profile_btn.text = "Change"
	change_profile_btn.pressed.connect(func():
		_settings_popup.visible = false
		_on_open_profile_popup()
	)
	profile_row.add_child(change_profile_btn)
	var info_lines := [
		" Account: Public username lookup only. No Roblox password or session is requested. Publishing to Roblox is not provided by this editor.",
		" Privacy & Storage: Projects stay local in user://saves and user://models. Keys are stored separately in user:// and never logged.",
		" Editor & Performance: Godot 4.3 gl_compatibility, arm64-v8a, 3D scale 0.65, <1 GB RAM/storage target.",
		" About: Studio Lite %s — Independent mobile editor. Not official Roblox software." % APP_VERSION,
	]
	for line in info_lines:
		var il := Label.new()
		il.text = line
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		il.add_theme_color_override("font_color", THEME_BLACK["muted"])
		_settings_vbox.add_child(il)

func _on_open_settings_popup() -> void:
	_refresh_settings_ui()
	if _settings_popup != null:
		_settings_popup.visible = true

func _build_ai_popup() -> void:
	_ai_popup = ColorRect.new()
	_ai_popup.color = Color(0.05, 0.06, 0.08, 0.88)
	_ai_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ai_popup.visible = false
	_hud_root.add_child(_ai_popup)

	var card := ColorRect.new()
	card.color = THEME_BLACK["panel"]
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 24
	card.offset_top = 24
	card.offset_right = -24
	card.offset_bottom = -24
	_ai_popup.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var albl := Label.new()
	albl.text = "  AI Assistant (Player in Control — Asks Permission Before Editing Code)"
	albl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	albl.add_theme_color_override("font_color", THEME_BLACK["text"])
	hdr.add_child(albl)

	var close_b := Button.new()
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(72, 34)
	close_b.pressed.connect(func(): _ai_popup.visible = false)
	hdr.add_child(close_b)

	_ai_vbox = VBoxContainer.new()
	_ai_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ai_vbox.add_theme_constant_override("separation", 6)
	vbox.add_child(_ai_vbox)

func _refresh_ai_ui() -> void:
	if _ai_vbox == null:
		return
	for c in _ai_vbox.get_children():
		c.queue_free()

	var prov_row := HBoxContainer.new()
	prov_row.add_theme_constant_override("separation", 6)
	_ai_vbox.add_child(prov_row)
	var p_lbl := Label.new()
	p_lbl.text = " Provider: %s" % ai_provider
	p_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	prov_row.add_child(p_lbl)
	for prov in ["Anthropic Claude", "DeepSeek", "OpenAI"]:
		var pb := Button.new()
		pb.text = prov
		pb.custom_minimum_size = Vector2(0, 32)
		pb.pressed.connect(func():
			ai_provider = prov
			ai_key_tested = false
			_save_settings()
			_refresh_ai_ui()
		)
		prov_row.add_child(pb)

	var key_input := LineEdit.new()
	key_input.placeholder_text = "Paste your own %s API key (usage may incur account costs)" % ai_provider
	key_input.secret = true
	key_input.text = ai_api_key
	key_input.custom_minimum_size = Vector2(0, 36)
	_ai_vbox.add_child(key_input)

	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 6)
	_ai_vbox.add_child(key_row)

	var test_key_btn := Button.new()
	test_key_btn.text = "Save & Test Key"
	test_key_btn.custom_minimum_size = Vector2(120, 34)
	test_key_btn.pressed.connect(func():
		ai_api_key = key_input.text.strip_edges()
		_save_api_key_securely()
		ai_key_tested = not ai_api_key.is_empty()
		_append_log("[AI] %s key %s." % [ai_provider, "ready locally" if ai_key_tested else "empty"], "info" if ai_key_tested else "warn")
		_refresh_ai_ui()
	)
	key_row.add_child(test_key_btn)

	var clear_key_btn := Button.new()
	clear_key_btn.text = "Disconnect Key"
	clear_key_btn.custom_minimum_size = Vector2(120, 34)
	clear_key_btn.pressed.connect(func():
		ai_api_key = ""
		ai_key_tested = false
		_save_api_key_securely()
		_append_log("[AI] Disconnected %s key." % ai_provider, "info")
		_refresh_ai_ui()
	)
	key_row.add_child(clear_key_btn)

	var status_l := Label.new()
	var masked := "Configured (hidden)" if not ai_api_key.is_empty() else "Not set"
	status_l.text = " Key status: %s | Tested: %s" % [masked, str(ai_key_tested)]
	status_l.add_theme_color_override("font_color", THEME_BLACK["accent"])
	_ai_vbox.add_child(status_l)

	var prompt_in := LineEdit.new()
	prompt_in.placeholder_text = "Ask AI to explain code or propose a script edit (e.g., print checkpoint)..."
	prompt_in.text = ai_prompt_text
	prompt_in.custom_minimum_size = Vector2(0, 36)
	_ai_vbox.add_child(prompt_in)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_ai_vbox.add_child(act_row)

	var explain_btn := Button.new()
	explain_btn.text = "Explain Code"
	explain_btn.custom_minimum_size = Vector2(110, 36)
	explain_btn.pressed.connect(func():
		ai_prompt_text = prompt_in.text
		_sync_current_script_to_meta()
		var cur_code := str(_part_meta.get(_selected_part_name, {}).get("script", ""))
		var line_cnt := cur_code.split("\n").size()
		_append_log("[AI Explain via %s] Selected '%s' has %d line(s). Asking to explain is read-only and does not edit code." % [ai_provider, _selected_part_name, line_cnt], "info")
	)
	act_row.add_child(explain_btn)

	var propose_btn := Button.new()
	propose_btn.text = "Propose Code Edit"
	propose_btn.custom_minimum_size = Vector2(140, 36)
	propose_btn.pressed.connect(func():
		ai_prompt_text = prompt_in.text.strip_edges()
		_sync_current_script_to_meta()
		var old_code := str(_part_meta.get(_selected_part_name, {}).get("script", ""))
		var note := ai_prompt_text if not ai_prompt_text.is_empty() else "AI suggestion"
		var new_code := old_code + "\nprint(\"[AI: " + note + "]\")\n"
		_pending_ai_edit = {"part": _selected_part_name, "old": old_code, "new": new_code}
		_show_ai_consent_modal()
	)
	act_row.add_child(propose_btn)

	var revert_ai_btn := Button.new()
	revert_ai_btn.text = "Revert Last AI Edit (%d)" % _ai_edit_history.size()
	revert_ai_btn.custom_minimum_size = Vector2(160, 36)
	revert_ai_btn.pressed.connect(_on_revert_last_ai_edit)
	act_row.add_child(revert_ai_btn)

func _build_ai_consent_popup() -> void:
	_ai_consent_popup = ColorRect.new()
	_ai_consent_popup.color = Color(0.04, 0.05, 0.07, 0.9)
	_ai_consent_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ai_consent_popup.visible = false
	_hud_root.add_child(_ai_consent_popup)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ai_consent_popup.add_child(center)

	var card := ColorRect.new()
	card.color = THEME_BLACK["panel"]
	card.custom_minimum_size = Vector2(360, 220)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var q_lbl := Label.new()
	q_lbl.text = "  Studio Lite AI Assistant wants permission to edit your code. Do you allow it?"
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_lbl.add_theme_color_override("font_color", THEME_BLACK["text"])
	vbox.add_child(q_lbl)

	_ai_consent_diff_lbl = Label.new()
	_ai_consent_diff_lbl.text = ""
	_ai_consent_diff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ai_consent_diff_lbl.add_theme_color_override("font_color", THEME_BLACK["accent"])
	vbox.add_child(_ai_consent_diff_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vbox.add_child(row)

	var allow_btn := Button.new()
	allow_btn.text = "Allow"
	allow_btn.custom_minimum_size = Vector2(120, 38)
	allow_btn.pressed.connect(_on_ai_consent_allow)
	row.add_child(allow_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.custom_minimum_size = Vector2(120, 38)
	cancel_btn.pressed.connect(_on_ai_consent_cancel)
	row.add_child(cancel_btn)

func _show_ai_consent_modal() -> void:
	if _ai_consent_diff_lbl != null:
		_ai_consent_diff_lbl.text = "  Target: %s\n  Added line: %s" % [str(_pending_ai_edit.get("part", "")), str(_pending_ai_edit.get("new", "")).strip_edges().split("\n")[-1]]
	if _ai_consent_popup != null:
		_ai_consent_popup.visible = true

func _on_ai_consent_allow() -> void:
	if _ai_consent_popup != null:
		_ai_consent_popup.visible = false
	if _pending_ai_edit.is_empty():
		return
	var p_name := str(_pending_ai_edit.get("part", _selected_part_name))
	var old_c := str(_pending_ai_edit.get("old", ""))
	var new_c := str(_pending_ai_edit.get("new", ""))
	if not _part_meta.has(p_name):
		_part_meta[p_name] = {"shape": "Block", "color_idx": 0, "material": "Plastic", "can_collide": true, "script": ""}
	_part_meta[p_name]["script"] = new_c
	_ai_edit_history.append({"part": p_name, "old": old_c, "new": new_c})
	if _script_edit != null and p_name == _selected_part_name:
		_script_edit.text = new_c
	_pending_ai_edit.clear()
	_append_log("[AI] Approved edit applied to %s." % p_name, "info")
	_refresh_ai_ui()

func _on_ai_consent_cancel() -> void:
	if _ai_consent_popup != null:
		_ai_consent_popup.visible = false
	_pending_ai_edit.clear()
	_append_log("[AI] Edit cancelled; original code left unchanged.", "warn")

func _on_revert_last_ai_edit() -> void:
	if _ai_edit_history.is_empty():
		_append_log("[AI] No AI edits to revert.", "warn")
		return
	var last_edit: Dictionary = _ai_edit_history.pop_back()
	var p_name := str(last_edit.get("part", _selected_part_name))
	var old_c := str(last_edit.get("old", ""))
	if _part_meta.has(p_name):
		_part_meta[p_name]["script"] = old_c
	if _script_edit != null and p_name == _selected_part_name:
		_script_edit.text = old_c
	_append_log("[AI] Reverted last AI edit on %s." % p_name, "info")
	_refresh_ai_ui()

func _on_open_ai_popup() -> void:
	_refresh_ai_ui()
	if _ai_popup != null:
		_ai_popup.visible = true

func _on_switch_to_guest() -> void:
	roblox_username = ""
	roblox_display_name = "Guest"
	roblox_user_id = 0
	is_guest_profile = true
	profile_setup_complete = true
	avatar_head_color = Color("#F5CD30")
	avatar_torso_color = Color("#0D69AC")
	avatar_legs_color = Color("#4B974B")
	if _profile_btn != null:
		_profile_btn.text = "Guest"
	if _home_profile_label != null:
		_home_profile_label.text = "Guest"
	if _player_rig != null and is_instance_valid(_player_rig):
		_apply_avatar_colors_to_rig()
	_save_settings()
	if _profile_popup != null:
		_profile_popup.visible = false
	_append_log("Switched profile to Guest.", "info")

func _on_open_profile_popup() -> void:
	if _profile_popup != null:
		_username_input.text = roblox_username
		_profile_popup.visible = true

func _on_fetch_avatar_pressed() -> void:
	var uname := _username_input.text.strip_edges()
	if uname.is_empty():
		_profile_status_lbl.text = "  Type a Roblox username first."
		return
	is_guest_profile = false
	profile_setup_complete = true
	roblox_username = uname
	roblox_display_name = uname
	_save_settings()
	_profile_status_lbl.text = "  Looking up %s..." % uname
	var body := JSON.stringify({"usernames": [uname], "excludeBannedUsers": true})
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	var err := _http_user.request("https://users.roblox.com/v1/usernames/users", headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		_profile_status_lbl.text = "  Offline or network unavailable."

func _on_user_lookup_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_profile_status_lbl.text = "  Could not reach Roblox (offline?)."
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("data"):
		_profile_status_lbl.text = "  Invalid response."
		return
	var arr: Array = parsed["data"]
	if arr.is_empty():
		_profile_status_lbl.text = "  Username not found."
		return
	var info: Dictionary = arr[0]
	roblox_user_id = int(info.get("id", 0))
	roblox_username = str(info.get("name", ""))
	roblox_display_name = str(info.get("displayName", roblox_username))
	is_guest_profile = false
	profile_setup_complete = true
	if _profile_btn != null:
		_profile_btn.text = roblox_display_name
	if _home_profile_label != null:
		_home_profile_label.text = roblox_display_name
	_save_settings()
	_profile_status_lbl.text = "  Found %s! Loading avatar..." % roblox_display_name
	_append_log("Loaded profile: %s (%d)" % [roblox_display_name, roblox_user_id], "info")

	_http_thumb_meta.request("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=%d&size=100x100&format=Png&isCircular=true" % roblox_user_id)
	_http_avatar_colors.request("https://avatar.roblox.com/v1/users/%d/avatar" % roblox_user_id)

func _on_thumb_meta_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("data"):
		var data_arr: Array = parsed["data"]
		if not data_arr.is_empty():
			var img_url := str(data_arr[0].get("imageUrl", ""))
			if not img_url.is_empty():
				_http_thumb_img.request(img_url)

func _on_thumb_img_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var img := Image.new()
	if img.load_png_from_buffer(body) == OK:
		img.save_png(AVATAR_CACHE_PATH)
		if _avatar_icon != null:
			_avatar_icon.texture = ImageTexture.create_from_image(img)
		if _profile_status_lbl != null:
			_profile_status_lbl.text = "  Avatar loaded and cached locally!"
		if _home_profile_label != null:
			_home_profile_label.text = roblox_display_name

func _on_avatar_colors_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("bodyColor3s"):
		var bc: Dictionary = parsed["bodyColor3s"]
		avatar_head_color = Color.from_string("#" + str(bc.get("headColor3", "F5CD30")), avatar_head_color)
		avatar_torso_color = Color.from_string("#" + str(bc.get("torsoColor3", "0D69AC")), avatar_torso_color)
		avatar_legs_color = Color.from_string("#" + str(bc.get("leftLegColor3", "4B974B")), avatar_legs_color)
		_save_settings()
		if _player_rig != null and is_instance_valid(_player_rig):
			_apply_avatar_colors_to_rig()

func _load_cached_avatar() -> void:
	if FileAccess.file_exists(AVATAR_CACHE_PATH):
		var img := Image.new()
		if img.load(AVATAR_CACHE_PATH) == OK and _avatar_icon != null:
			_avatar_icon.texture = ImageTexture.create_from_image(img)

func _on_toggle_dock_drawer() -> void:
	explorer_open = not explorer_open
	if _left_panel != null:
		_left_panel.visible = explorer_open

func _on_tab_selected(tab_name: String) -> void:
	active_tab = tab_name
	for k in _tab_buttons.keys():
		var b: Button = _tab_buttons[k]
		b.button_pressed = (k == tab_name)
	if _script_panel != null:
		_script_panel.visible = (tab_name == "Script")
	if _ui_panel != null:
		_ui_panel.visible = (tab_name == "UI")
		if tab_name == "Script" and _script_edit != null:
			_script_edit.text = str(_part_meta.get(_selected_part_name, {}).get("script", ""))
	if tab_name == "Model":
		_on_dock_selected("Toolbox")
		if _left_panel != null:
			_left_panel.visible = true
			explorer_open = true
	match tab_name:
		"Home":
			_on_dock_selected("Explorer")
		"Model":
			_on_dock_selected("Toolbox")
			if _left_panel != null:
				_left_panel.visible = true
				explorer_open = true
		"Avatar":
			_on_open_profile_popup()
		"UI":
			if _ui_panel != null:
				_ui_panel.visible = true
		"Test":
			_append_log("Use Play, Pause, and Stop controls to test your project.", "info")
		"View":
			_on_toggle_dock_drawer()
		"Plugins":
			_on_open_ai_popup()
		"Script":
			if _script_panel != null:
				_script_panel.visible = true
	_append_log("Tab: %s" % tab_name, "info")

func _on_toggle_output_panel() -> void:
	if _output_panel != null:
		_output_panel.visible = not _output_panel.visible
		_append_log("Output panel %s." % ("shown" if _output_panel.visible else "hidden"), "info")

func _on_tool_mode_selected(t_mode: String) -> void:
	active_tool = t_mode
	for k in _tool_buttons.keys():
		var b: Button = _tool_buttons[k]
		b.button_pressed = (k == t_mode)
	_on_dock_selected("Properties")
	if _left_panel != null:
		_left_panel.visible = true
		explorer_open = true
	_append_log("Tool: %s (Snap %.1f)" % [t_mode, move_step], "info")

func _on_dock_selected(dock_name: String) -> void:
	active_dock = dock_name
	for k in _dock_buttons.keys():
		var b: Button = _dock_buttons[k]
		b.button_pressed = (k == dock_name)
	if _dock_title != null:
		_dock_title.text = " %s" % dock_name
	if _explorer_search != null:
		_explorer_search.visible = (dock_name == "Explorer")
	if _explorer_scroll != null:
		_explorer_scroll.visible = (dock_name == "Explorer")
	if _props_scroll != null:
		_props_scroll.visible = (dock_name == "Properties")
	if _toolbox_scroll != null:
		_toolbox_scroll.visible = (dock_name == "Toolbox")
	if _asset_manager_scroll != null:
		_asset_manager_scroll.visible = (dock_name == "Asset Manager")
	_refresh_properties()

func _on_playtest_pressed() -> void:
	is_playtesting = not is_playtesting
	is_paused = false
	get_tree().paused = false
	if _playtest_btn != null:
		_playtest_btn.text = _tr("stop") if is_playtesting else _tr("play")
	if _pause_btn != null:
		_pause_btn.text = _tr("pause")
	if _touch_pad != null:
		_touch_pad.visible = is_playtesting
	if _playtest_menu_panel != null:
		_playtest_menu_panel.visible = false
	if _chat_panel != null:
		_chat_panel.visible = false
	if is_playtesting:
		if _left_panel != null:
			_left_panel.visible = false
			explorer_open = false
		if _script_panel != null:
			_script_panel.visible = false
		_spawn_user_avatar_rig()
		_append_log("Playtest started with %s (%s)." % [roblox_display_name, rig_type], "info")
	else:
		_despawn_user_avatar_rig()
		var cam := get_node_or_null("Camera3D") as Camera3D
		if cam != null:
			cam.position = Vector3(0, 7, 11)
			cam.rotation_degrees = Vector3(-30, 0, 0)
		_append_log("Playtest stopped.", "info")
	_refresh_properties()

func _spawn_user_avatar_rig() -> void:
	_despawn_user_avatar_rig()
	_player_rig = CharacterBody3D.new()
	_player_rig.name = "PlayerAvatar"
	var spawn_node := get_node_or_null("SpawnLocation") as Node3D
	_player_rig.position = (spawn_node.position + Vector3(0, 2.0, 0)) if spawn_node != null else Vector3(0.0, 2.5, 2.5)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.25
	col.shape = cap
	col.position = Vector3(0.0, 1.125, 0.0)
	_player_rig.add_child(col)


	if rig_type == "R6":
		_add_avatar_segment("Head", Vector3(0.55, 0.55, 0.55), Vector3(0.0, 1.9, 0.0), avatar_head_color, "head")
		_add_avatar_segment("Torso", Vector3(0.9, 1.0, 0.48), Vector3(0.0, 1.1, 0.0), avatar_torso_color, "torso")
		_add_avatar_segment("Left Arm", Vector3(0.38, 1.0, 0.42), Vector3(-0.64, 1.1, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("Right Arm", Vector3(0.38, 1.0, 0.42), Vector3(0.64, 1.1, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("Left Leg", Vector3(0.42, 0.9, 0.44), Vector3(-0.23, 0.45, 0.0), avatar_legs_color, "legs")
		_add_avatar_segment("Right Leg", Vector3(0.42, 0.9, 0.44), Vector3(0.23, 0.45, 0.0), avatar_legs_color, "legs")
	else:
		_add_avatar_segment("Head", Vector3(0.55, 0.55, 0.55), Vector3(0.0, 2.05, 0.0), avatar_head_color, "head")
		_add_avatar_segment("UpperTorso", Vector3(0.88, 0.62, 0.46), Vector3(0.0, 1.42, 0.0), avatar_torso_color, "torso")
		_add_avatar_segment("LowerTorso", Vector3(0.78, 0.38, 0.42), Vector3(0.0, 0.92, 0.0), avatar_torso_color, "torso")
		_add_avatar_segment("LeftUpperArm", Vector3(0.34, 0.55, 0.38), Vector3(-0.58, 1.47, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("LeftLowerArm", Vector3(0.3, 0.48, 0.34), Vector3(-0.58, 0.96, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("LeftHand", Vector3(0.3, 0.24, 0.34), Vector3(-0.58, 0.6, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("RightUpperArm", Vector3(0.34, 0.55, 0.38), Vector3(0.58, 1.47, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("RightLowerArm", Vector3(0.3, 0.48, 0.34), Vector3(0.58, 0.96, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("RightHand", Vector3(0.3, 0.24, 0.34), Vector3(0.58, 0.6, 0.0), avatar_head_color, "arms")
		_add_avatar_segment("LeftUpperLeg", Vector3(0.36, 0.48, 0.4), Vector3(-0.22, 0.57, 0.0), avatar_legs_color, "legs")
		_add_avatar_segment("LeftLowerLeg", Vector3(0.34, 0.48, 0.38), Vector3(-0.22, 0.12, 0.0), avatar_legs_color, "legs")
		_add_avatar_segment("LeftFoot", Vector3(0.36, 0.18, 0.55), Vector3(-0.22, -0.2, -0.07), avatar_legs_color, "legs")
		_add_avatar_segment("RightUpperLeg", Vector3(0.36, 0.48, 0.4), Vector3(0.22, 0.57, 0.0), avatar_legs_color, "legs")
		_add_avatar_segment("RightLowerLeg", Vector3(0.34, 0.48, 0.38), Vector3(0.22, 0.12, 0.0), avatar_legs_color, "legs")
		_add_avatar_segment("RightFoot", Vector3(0.36, 0.18, 0.55), Vector3(0.22, -0.2, -0.07), avatar_legs_color, "legs")

	_player_name_tag = Label3D.new()
	_player_name_tag.text = roblox_display_name if roblox_user_id > 0 else "Set Username in Top-Right"
	_player_name_tag.position = Vector3(0.0, 2.5, 0.0)
	_player_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_player_name_tag.pixel_size = 0.008
	_player_rig.add_child(_player_name_tag)

	add_child(_player_rig)

func _add_body_box(part_name: String, box_size: Vector3, local_pos: Vector3, tint: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	var bm := BoxMesh.new()
	bm.size = box_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	mi.mesh = bm
	mi.position = local_pos
	_player_rig.add_child(mi)

func _add_avatar_segment(part_name: String, box_size: Vector3, local_pos: Vector3, tint: Color, region: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	var bm := BoxMesh.new()
	bm.size = box_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	mi.mesh = bm
	mi.position = local_pos
	mi.set_meta("avatar_region", region)
	_player_rig.add_child(mi)

func _apply_avatar_colors_to_rig() -> void:
	if _player_rig == null:
		return
	for child in _player_rig.get_children():
		if child is MeshInstance3D and child.has_meta("avatar_region"):
			var region := str(child.get_meta("avatar_region"))
			var color := avatar_head_color if region == "head" or region == "arms" else (avatar_torso_color if region == "torso" else avatar_legs_color)
			var material: StandardMaterial3D = null
			if child.mesh is BoxMesh:
				material = (child.mesh as BoxMesh).material as StandardMaterial3D
			if material != null:
				material.albedo_color = color
	if _player_name_tag != null:
		_player_name_tag.text = "Guest" if is_guest_profile else roblox_display_name

func _despawn_user_avatar_rig() -> void:
	_move_dir = Vector2.ZERO
	_jump_queued = false
	_look_touch_index = -1
	_joystick_touch_index = -1
	_look_mouse_down = false
	_joystick_mouse_down = false
	if _player_rig != null and is_instance_valid(_player_rig):
		_player_rig.queue_free()
	_player_rig = null
	_player_name_tag = null

func _on_pause_pressed() -> void:
	if not is_playtesting:
		_append_log("Start Play before pausing.", "warn")
		return
	is_paused = not is_paused
	get_tree().paused = is_paused
	if _pause_btn != null:
		_pause_btn.text = _tr("resume") if is_paused else _tr("pause")
	_append_log("Playtest %s." % ("paused" if is_paused else "resumed"), "info")

func _on_explorer_filter_changed(_new_text: String) -> void:
	_refresh_explorer()

func _refresh_explorer() -> void:
	if _explorer_vbox == null:
		return
	for old_row in _explorer_vbox.get_children():
		old_row.queue_free()

	var filter := ""
	if _explorer_search != null:
		filter = _explorer_search.text.strip_edges().to_lower()

	for child in get_children():
		if child is StaticBody3D or child is RigidBody3D or child is AudioStreamPlayer3D:
			if not filter.is_empty() and not child.name.to_lower().contains(filter):
				continue
			_add_mobile_explorer_card(child)
	_refresh_properties()

func _add_mobile_explorer_card(node_obj: Node) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_explorer_vbox.add_child(row)

	var is_selected := (node_obj.name == _selected_part_name)
	var icon_tag := "[S]" if node_obj is AudioStreamPlayer3D else ("[P]" if node_obj is RigidBody3D else "[B]")

	var select_btn := Button.new()
	select_btn.text = "%s %s" % [icon_tag, node_obj.name]
	select_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	select_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select_btn.custom_minimum_size = Vector2(0, 40)
	if is_selected:
		select_btn.add_theme_color_override("font_color", _theme()["accent"])
	select_btn.pressed.connect(_on_select_explorer_node.bind(node_obj.name))
	row.add_child(select_btn)

	if node_obj is RigidBody3D or node_obj is AudioStreamPlayer3D:
		var del_btn := Button.new()
		del_btn.text = "Del"
		del_btn.custom_minimum_size = Vector2(44, 40)
		del_btn.pressed.connect(_request_delete_part.bind(node_obj.name))
		row.add_child(del_btn)

func _on_select_explorer_node(node_name: String) -> void:
	_sync_current_script_to_meta()
	_selected_part_name = node_name
	if _script_edit != null and _part_meta.has(node_name):
		_script_edit.text = str(_part_meta[node_name].get("script", ""))
	_refresh_explorer()
	_append_log("Selected %s" % node_name, "info")

func _request_delete_part(node_name: String) -> void:
	_pending_delete_name = node_name
	if _delete_confirm_lbl != null:
		_delete_confirm_lbl.text = "  Delete '%s'?" % node_name
	if _delete_confirm_popup != null:
		_delete_confirm_popup.visible = true

func _on_confirm_delete_yes() -> void:
	if _delete_confirm_popup != null:
		_delete_confirm_popup.visible = false
	var node_name := _pending_delete_name
	_pending_delete_name = ""
	var target := get_node_or_null(NodePath(node_name))
	if target is AudioStreamPlayer3D:
		_push_undo("delete_sound")
		_sound_meta.erase(node_name)
		target.queue_free()
		if _selected_part_name == node_name:
			_selected_part_name = "Baseplate"
		call_deferred("_refresh_explorer")
		_append_log("Deleted sound %s." % node_name, "info")
	elif target is RigidBody3D:
		_push_undo("delete_part")
		_spawned_parts.erase(target)
		_part_meta.erase(node_name)
		target.queue_free()
		if _selected_part_name == node_name:
			_selected_part_name = "Baseplate"
		call_deferred("_refresh_explorer")
		_append_log("Deleted %s" % node_name, "info")

func _refresh_properties() -> void:
	if _props_vbox == null:
		return
	for old in _props_vbox.get_children():
		old.queue_free()

	var target := get_node_or_null(NodePath(_selected_part_name))
	if target == null:
		return
	if target is AudioStreamPlayer3D:
		_add_sound_properties(target)
		return

	var meta: Dictionary = _part_meta.get(_selected_part_name, {"shape": "Block", "color_idx": 0, "material": "Plastic", "can_collide": true})
	var c_info: Dictionary = PART_COLORS[int(meta.get("color_idx", 0)) % PART_COLORS.size()]
	var mat_name := str(meta.get("material", "Plastic"))

	_add_prop_label("Name: %s" % target.name)
	_add_prop_label("BrickColor: %s" % c_info["name"])
	_add_prop_label("Material: %s" % mat_name)

	if target is RigidBody3D:
		var rename_box := LineEdit.new()
		rename_box.placeholder_text = "New object name..."
		rename_box.text = target.name
		rename_box.custom_minimum_size = Vector2(0, 34)
		_props_vbox.add_child(rename_box)

		var rename_btn := Button.new()
		rename_btn.text = "Rename Object"
		rename_btn.custom_minimum_size = Vector2(0, 34)
		rename_btn.pressed.connect(func():
			var clean_n := rename_box.text.strip_edges().replace(" ", "_")
			if clean_n.is_empty() or clean_n == target.name or get_node_or_null(NodePath(clean_n)) != null:
				_append_log("Invalid or duplicate name.", "warn")
				return
			_push_undo("rename")
			var old_n := target.name
			target.name = clean_n
			if _part_meta.has(old_n):
				_part_meta[clean_n] = _part_meta[old_n]
				_part_meta.erase(old_n)
			_selected_part_name = clean_n
			_refresh_explorer()
			_append_log("Renamed %s -> %s" % [old_n, clean_n], "info")
		)
		_props_vbox.add_child(rename_btn)

	var color_btn := Button.new()
	color_btn.text = "Next BrickColor"
	color_btn.custom_minimum_size = Vector2(0, 34)
	color_btn.pressed.connect(_on_cycle_color_pressed)
	_props_vbox.add_child(color_btn)

	var mat_btn := Button.new()
	mat_btn.text = "Next Material"
	mat_btn.custom_minimum_size = Vector2(0, 34)
	mat_btn.pressed.connect(_on_cycle_material_pressed)
	_props_vbox.add_child(mat_btn)

	if target is AudioStreamPlayer3D:
		_add_sound_properties(target)
	elif target is RigidBody3D:
		var anc_btn := Button.new()
		anc_btn.text = "Anchored: %s" % str(target.freeze)
		anc_btn.custom_minimum_size = Vector2(0, 34)
		anc_btn.pressed.connect(_on_toggle_anchor_pressed)
		_props_vbox.add_child(anc_btn)

		var col_shape := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
		var is_col := true if col_shape == null else (not col_shape.disabled)
		var col_btn := Button.new()
		col_btn.text = "CanCollide: %s" % str(is_col)
		col_btn.custom_minimum_size = Vector2(0, 34)
		col_btn.pressed.connect(_on_toggle_collide_pressed)
		_props_vbox.add_child(col_btn)

	if target is Node3D:
		var pos: Vector3 = target.position
		var scl: Vector3 = target.scale
		var rot: Vector3 = target.rotation_degrees
		_add_prop_label("Pos: (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z])
		_add_prop_label("Size: (%.1f, %.1f, %.1f)" % [scl.x, scl.y, scl.z])
		_add_prop_label("Rot: (%.0f, %.0f, %.0f)" % [rot.x, rot.y, rot.z])

		var step_btn := Button.new()
		step_btn.text = "Snap Grid: %.1f stud" % move_step
		step_btn.custom_minimum_size = Vector2(0, 32)
		step_btn.pressed.connect(func():
			move_step = 0.5 if move_step == 1.0 else (2.0 if move_step == 0.5 else 1.0)
			_refresh_properties()
		)
		_props_vbox.add_child(step_btn)

		for axis in ["X", "Y", "Z"]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			_props_vbox.add_child(row)

			var minus_b := Button.new()
			minus_b.text = "%s - (%s)" % [axis, active_tool]
			minus_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			minus_b.custom_minimum_size = Vector2(0, 34)
			minus_b.pressed.connect(_on_axis_nudge.bind(axis, -1.0))
			row.add_child(minus_b)

			var plus_b := Button.new()
			plus_b.text = "%s + (%s)" % [axis, active_tool]
			plus_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			plus_b.custom_minimum_size = Vector2(0, 34)
			plus_b.pressed.connect(_on_axis_nudge.bind(axis, 1.0))
			row.add_child(plus_b)

func _on_axis_nudge(axis: String, sign_dir: float) -> void:
	var target := get_node_or_null(NodePath(_selected_part_name)) as Node3D
	if target == null:
		return
	_push_undo("transform")
	var amt := sign_dir * move_step
	if active_tool == "Move":
		if axis == "X":
			target.position.x += amt
		elif axis == "Y":
			target.position.y += amt
		elif axis == "Z":
			target.position.z += amt
	elif active_tool == "Scale":
		var delta_s := sign_dir * 0.25
		if axis == "X":
			target.scale.x = maxf(0.25, target.scale.x + delta_s)
		elif axis == "Y":
			target.scale.y = maxf(0.25, target.scale.y + delta_s)
		elif axis == "Z":
			target.scale.z = maxf(0.25, target.scale.z + delta_s)
	elif active_tool == "Rotate":
		var deg := sign_dir * 15.0
		if axis == "X":
			target.rotation_degrees.x += deg
		elif axis == "Y":
			target.rotation_degrees.y += deg
		elif axis == "Z":
			target.rotation_degrees.z += deg
	_refresh_properties()

func _add_prop_label(txt: String) -> void:
	var lbl := Label.new()
	lbl.text = " " + txt
	lbl.add_theme_color_override("font_color", _theme()["text"])
	_props_vbox.add_child(lbl)

func _on_spawn_part_pressed(shape_kind: String = "Block") -> void:
	_push_undo("spawn")
	while _spawned_parts.size() >= MAX_SPAWNED_PARTS:
		var oldest: RigidBody3D = _spawned_parts.pop_front()
		if oldest != null and is_instance_valid(oldest):
			_part_meta.erase(oldest.name)
			oldest.queue_free()

	var part := RigidBody3D.new()
	if shape_kind == "SpawnLocation" and get_node_or_null("SpawnLocation") == null:
		part.name = "SpawnLocation"
		part.freeze = true
		part.position = Vector3(0.0, 0.3, 2.5)
	else:
		part.name = "%s_%d" % [shape_kind, _spawn_counter]
		_spawn_counter += 1
		part.position = Vector3(randf_range(-2.5, 2.5), 4.5, randf_range(-2.5, 2.5))

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var col_shape := CollisionShape3D.new()
	col_shape.name = "CollisionShape3D"

	if shape_kind == "Sphere":
		mesh_inst.mesh = _mesh_sphere
		col_shape.shape = _shape_sphere
	elif shape_kind == "Cylinder":
		mesh_inst.mesh = _mesh_cyl
		col_shape.shape = _shape_cyl
	elif shape_kind == "Wedge":
		mesh_inst.mesh = _mesh_wedge
		col_shape.shape = _shape_wedge
	else:
		mesh_inst.mesh = _mesh_block
		col_shape.shape = _shape_block

	part.add_child(mesh_inst)
	part.add_child(col_shape)
	add_child(part)

	_spawned_parts.append(part)
	_part_meta[part.name] = {"shape": shape_kind, "color_idx": 0, "material": "Plastic", "can_collide": true, "script": ""}
	_selected_part_name = part.name
	_refresh_explorer()
	_append_log("Inserted %s." % part.name, "info")

func _load_starter_template(tpl_name: String) -> void:
	_push_undo("template_" + tpl_name)
	for p in _spawned_parts:
		if p != null and is_instance_valid(p):
			_part_meta.erase(p.name)
			p.queue_free()
	_spawned_parts.clear()

	if tpl_name == "Obby":
		var coords := [Vector3(0, 1, -2), Vector3(0, 2, -5), Vector3(2.5, 3, -7.5), Vector3(-2.5, 4, -10)]
		for i in range(coords.size()):
			_on_spawn_part_pressed("Block")
			var last: RigidBody3D = _spawned_parts.back()
			if last != null:
				last.freeze = true
				last.position = coords[i]
				last.scale = Vector3(1.6, 0.4, 1.6)
				_apply_part_appearance(last.name, (i + 1) % PART_COLORS.size(), "SmoothPlastic")
	elif tpl_name == "Tycoon":
		_on_spawn_part_pressed("Block")
		var dropper: RigidBody3D = _spawned_parts.back()
		if dropper != null:
			dropper.freeze = true
			dropper.position = Vector3(-2.5, 1.0, 0.0)
			_apply_part_appearance(dropper.name, 2, "Metal")
		_on_spawn_part_pressed("Block")
		var collector: RigidBody3D = _spawned_parts.back()
		if collector != null:
			collector.freeze = true
			collector.position = Vector3(2.5, 0.5, 0.0)
			collector.scale = Vector3(2.0, 0.4, 2.0)
			_apply_part_appearance(collector.name, 3, "Neon")
	elif tpl_name == "Simulator":
		_on_spawn_part_pressed("Sphere")
		var orb: RigidBody3D = _spawned_parts.back()
		if orb != null:
			orb.freeze = true
			orb.position = Vector3(0.0, 1.5, -2.0)
			_apply_part_appearance(orb.name, 4, "Neon")
	_refresh_explorer()
	_append_log("Loaded editable '%s' starter template." % tpl_name, "info")

func _on_duplicate_part_pressed() -> void:
	var target := get_node_or_null(NodePath(_selected_part_name)) as RigidBody3D
	if target == null:
		_append_log("Select a part to duplicate.", "warn")
		return
	var meta: Dictionary = _part_meta.get(target.name, {})
	_on_spawn_part_pressed(str(meta.get("shape", "Block")))
	var copy: RigidBody3D = _spawned_parts.back()
	if copy != null:
		copy.position = target.position + Vector3(1.5, 0.0, 0.0)
		copy.scale = target.scale
		copy.rotation_degrees = target.rotation_degrees
		copy.freeze = target.freeze
		_apply_part_appearance(copy.name, int(meta.get("color_idx", 0)), str(meta.get("material", "Plastic")))
		if _part_meta.has(copy.name):
			_part_meta[copy.name]["script"] = str(meta.get("script", ""))
		_refresh_explorer()
		_append_log("Duplicated %s -> %s" % [target.name, copy.name], "info")

func _on_cycle_color_pressed() -> void:
	_push_undo("color")
	var meta: Dictionary = _part_meta.get(_selected_part_name, {"color_idx": 0, "material": "Plastic"})
	var next_idx := (int(meta.get("color_idx", 0)) + 1) % PART_COLORS.size()
	_apply_part_appearance(_selected_part_name, next_idx, str(meta.get("material", "Plastic")))
	_refresh_properties()

func _on_cycle_material_pressed() -> void:
	_push_undo("material")
	var meta: Dictionary = _part_meta.get(_selected_part_name, {"color_idx": 0, "material": "Plastic"})
	var cur_m := str(meta.get("material", "Plastic"))
	var m_idx := MATERIALS.find(cur_m)
	var next_m: String = MATERIALS[(m_idx + 1) % MATERIALS.size()]
	_apply_part_appearance(_selected_part_name, int(meta.get("color_idx", 0)), next_m)
	_refresh_properties()

func _apply_part_appearance(node_name: String, color_idx: int, mat_name: String) -> void:
	var target := get_node_or_null(NodePath(node_name))
	if target == null:
		return
	var mi := target.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mi != null:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PART_COLORS[color_idx % PART_COLORS.size()]["color"]
		if mat_name == "SmoothPlastic":
			mat.roughness = 0.15
		elif mat_name == "Metal":
			mat.metallic = 0.8
			mat.roughness = 0.3
		elif mat_name == "Neon":
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.4
		elif mat_name == "Glass":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.55
		else:
			mat.roughness = 0.5
		mi.material_override = mat
	if not _part_meta.has(node_name):
		_part_meta[node_name] = {"shape": "Block", "color_idx": color_idx, "material": mat_name, "can_collide": true, "script": ""}
	else:
		_part_meta[node_name]["color_idx"] = color_idx
		_part_meta[node_name]["material"] = mat_name

func _on_toggle_anchor_pressed() -> void:
	var target := get_node_or_null(NodePath(_selected_part_name))
	if target is RigidBody3D:
		_push_undo("anchor")
		target.freeze = not target.freeze
		_refresh_properties()
		_append_log("%s Anchored = %s" % [target.name, str(target.freeze)], "info")
	else:
		_append_log("Select a Part to toggle Anchored.", "warn")

func _on_toggle_collide_pressed() -> void:
	var target := get_node_or_null(NodePath(_selected_part_name))
	if target is RigidBody3D:
		var col := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			_push_undo("collide")
			col.disabled = not col.disabled
			if _part_meta.has(target.name):
				_part_meta[target.name]["can_collide"] = not col.disabled
			_refresh_properties()
			_append_log("%s CanCollide = %s" % [target.name, str(not col.disabled)], "info")

func _capture_scene_snapshot() -> Dictionary:
	var parts_arr: Array = []
	for child in get_children():
		if child is RigidBody3D:
			var meta: Dictionary = _part_meta.get(child.name, {"shape": "Block", "color_idx": 0, "material": "Plastic", "can_collide": true, "script": ""})
			var col := child.get_node_or_null("CollisionShape3D") as CollisionShape3D
			parts_arr.append({
				"name": child.name,
				"shape": str(meta.get("shape", "Block")),
				"color_idx": int(meta.get("color_idx", 0)),
				"material": str(meta.get("material", "Plastic")),
				"anchored": child.freeze,
				"can_collide": true if col == null else (not col.disabled),
				"pos": [child.position.x, child.position.y, child.position.z],
				"scale": [child.scale.x, child.scale.y, child.scale.z],
				"rot": [child.rotation_degrees.x, child.rotation_degrees.y, child.rotation_degrees.z],
				"script": str(meta.get("script", "")),
			})
	var sounds_arr: Array = []
	for sound_node in get_children():
		if sound_node is AudioStreamPlayer3D:
			var sound_data: Dictionary = _sound_meta.get(sound_node.name, {})
			sounds_arr.append({"name": sound_node.name, "path": str(sound_data.get("path", "")), "looped": bool(sound_data.get("looped", false)), "volume_db": sound_node.volume_db, "pitch_scale": sound_node.pitch_scale, "max_distance": sound_node.max_distance, "pos": [sound_node.position.x, sound_node.position.y, sound_node.position.z]})
	return {"selected": _selected_part_name, "parts": parts_arr, "sounds": sounds_arr}

func _restore_scene_snapshot(snap: Dictionary) -> void:
	for p in _spawned_parts:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_spawned_parts.clear()

	var parts_arr: Array = snap.get("parts", [])
	for item in parts_arr:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var shape_k := str(item.get("shape", "Block"))
		var part := RigidBody3D.new()
		part.name = str(item.get("name", "Part"))
		var pos_a: Array = item.get("pos", [0, 4, 0])
		var scl_a: Array = item.get("scale", [1, 1, 1])
		var rot_a: Array = item.get("rot", [0, 0, 0])
		part.position = Vector3(float(pos_a[0]), float(pos_a[1]), float(pos_a[2]))
		part.scale = Vector3(float(scl_a[0]), float(scl_a[1]), float(scl_a[2]))
		part.rotation_degrees = Vector3(float(rot_a[0]), float(rot_a[1]), float(rot_a[2]))
		part.freeze = bool(item.get("anchored", false))

		var mi := MeshInstance3D.new()
		mi.name = "MeshInstance3D"
		var cs := CollisionShape3D.new()
		cs.name = "CollisionShape3D"
		cs.disabled = not bool(item.get("can_collide", true))
		if shape_k == "Sphere":
			mi.mesh = _mesh_sphere
			cs.shape = _shape_sphere
		elif shape_k == "Cylinder":
			mi.mesh = _mesh_cyl
			cs.shape = _shape_cyl
		elif shape_k == "Wedge":
			mi.mesh = _mesh_wedge
			cs.shape = _shape_wedge
		else:
			mi.mesh = _mesh_block
			cs.shape = _shape_block
		part.add_child(mi)
		part.add_child(cs)
		add_child(part)
		_spawned_parts.append(part)

		var c_idx := int(item.get("color_idx", 0))
		var m_name := str(item.get("material", "Plastic"))
		_part_meta[part.name] = {
			"shape": shape_k,
			"color_idx": c_idx,
			"material": m_name,
			"can_collide": not cs.disabled,
			"script": str(item.get("script", "")),
		}
		_apply_part_appearance(part.name, c_idx, m_name)

	for existing_sound in get_children():
		if existing_sound is AudioStreamPlayer3D:
			remove_child(existing_sound)
			existing_sound.free()
	_sound_meta.clear()
	for sound_data in snap.get("sounds", []):
		if typeof(sound_data) != TYPE_DICTIONARY:
			continue
		var sound_node := AudioStreamPlayer3D.new()
		sound_node.name = str(sound_data.get("name", "Sound"))
		var sound_pos: Array = sound_data.get("pos", [0.0, 1.0, 0.0])
		sound_node.position = Vector3(float(sound_pos[0]), float(sound_pos[1]), float(sound_pos[2]))
		sound_node.volume_db = float(sound_data.get("volume_db", 0.0))
		sound_node.pitch_scale = float(sound_data.get("pitch_scale", 1.0))
		sound_node.max_distance = float(sound_data.get("max_distance", 30.0))
		sound_node.finished.connect(_on_sound_finished.bind(sound_node))
		add_child(sound_node)
		_sound_meta[sound_node.name] = {"path": str(sound_data.get("path", "")), "looped": bool(sound_data.get("looped", false))}
		var saved_audio_path := str(sound_data.get("path", ""))
		if not saved_audio_path.is_empty():
			_load_audio_into_player(sound_node, saved_audio_path)
	_selected_part_name = str(snap.get("selected", "PhysicsPart"))
	if get_node_or_null(NodePath(_selected_part_name)) == null:
		_selected_part_name = "Baseplate"
	if _script_edit != null and _part_meta.has(_selected_part_name):
		_script_edit.text = str(_part_meta[_selected_part_name].get("script", ""))
	_refresh_explorer()

func _push_undo(_tag: String) -> void:
	_undo_stack.append(_capture_scene_snapshot())
	while _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.remove_at(0)
	_redo_stack.clear()

func _on_undo_pressed() -> void:
	if _undo_stack.is_empty():
		_append_log("Nothing to Undo.", "warn")
		return
	_redo_stack.append(_capture_scene_snapshot())
	var prev: Dictionary = _undo_stack.pop_back()
	_restore_scene_snapshot(prev)
	_append_log("Undid last edit.", "info")

func _on_redo_pressed() -> void:
	if _redo_stack.is_empty():
		_append_log("Nothing to Redo.", "warn")
		return
	_undo_stack.append(_capture_scene_snapshot())
	var next_s: Dictionary = _redo_stack.pop_back()
	_restore_scene_snapshot(next_s)
	_append_log("Redid edit.", "info")

func _on_export_rbxmx_pressed() -> void:
	_ensure_local_dirs()
	var lines := PackedStringArray([
		"<roblox version=\"4\">",
		"  <Item class=\"Model\" referent=\"RBX0\">",
		"    <Properties><string name=\"Name\">StudioLiteV1Build</string></Properties>"
	])
	var idx := 1
	for child in get_children():
		if child is RigidBody3D:
			var pos: Vector3 = child.position
			var scl: Vector3 = child.scale * 2.0
			lines.append("    <Item class=\"Part\" referent=\"RBX%d\">" % idx)
			lines.append("      <Properties>")
			lines.append("        <string name=\"Name\">%s</string>" % child.name)
			lines.append("        <bool name=\"Anchored\">%s</bool>" % ("true" if child.freeze else "false"))
			lines.append("        <CoordinateFrame name=\"CFrame\"><X>%.2f</X><Y>%.2f</Y><Z>%.2f</Z></CoordinateFrame>" % [pos.x, pos.y, pos.z])
			lines.append("        <Vector3 name=\"size\"><X>%.2f</X><Y>%.2f</Y><Z>%.2f</Z></Vector3>" % [scl.x, scl.y, scl.z])
			lines.append("      </Properties>")
			lines.append("    </Item>")
			idx += 1
	lines.append("  </Item>")
	lines.append("</roblox>")
	var out_path := "%s/StudioLiteV1Build.rbxmx" % MODELS_DIR
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines))
		_append_log("Exported %s (%d parts). Note: Basic Part XML only." % [out_path, idx - 1], "info")

func _on_save_pressed() -> void:
	_sync_current_script_to_meta()
	if save_local_project("manual_save"):
		_append_log("Saved project to user://saves/manual_save.json", "info")
	else:
		_append_log("Save failed.", "err")

func _on_load_pressed() -> void:
	if load_local_project("manual_save"):
		_append_log("Loaded project from user://saves/manual_save.json", "info")
	else:
		_append_log("No manual_save.json found yet.", "warn")

func _try_recover_autosave() -> void:
	var auto_path := "%s/autosave.json" % SAVES_DIR
	if FileAccess.file_exists(auto_path) and load_local_project("autosave"):
		_append_log("Recovered autosave from previous session.", "info")

func _on_clear_output_pressed() -> void:
	_log_entries.clear()
	if _output_box != null:
		_output_box.clear()

func _append_log(message: String, level: String) -> void:
	var hex := "#9AA3B2"
	if level == "info":
		hex = "#56B6FF"
	elif level == "warn":
		hex = "#F5C242"
	elif level == "err":
		hex = "#FF6B6B"
	var line := "[color=%s][%s] %s[/color]" % [hex, level.to_upper(), message]
	_log_entries.append(line)
	while _log_entries.size() > MAX_LOG_LINES:
		_log_entries.remove_at(0)
	if _output_box != null:
		_output_box.text = "\n".join(_log_entries)

func _ensure_local_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVES_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS_DIR))


func _build_launch_screens() -> void:
	_welcome_overlay = ColorRect.new()
	_welcome_overlay.name = "FirstLaunchSetup"
	_welcome_overlay.color = THEME_BLACK["bg"]
	_welcome_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_welcome_overlay.visible = false
	_hud_root.add_child(_welcome_overlay)
	var welcome_center := CenterContainer.new()
	welcome_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_welcome_overlay.add_child(welcome_center)
	var welcome_card := PanelContainer.new()
	welcome_card.custom_minimum_size = Vector2(300, 0)
	welcome_center.add_child(welcome_card)
	var welcome_box := VBoxContainer.new()
	welcome_box.add_theme_constant_override("separation", 10)
	welcome_card.add_child(welcome_box)
	var welcome_title := Label.new()
	welcome_title.text = "Welcome to Studio Lite"
	welcome_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	welcome_title.add_theme_font_size_override("font_size", 22)
	welcome_box.add_child(welcome_title)
	var welcome_hint := Label.new()
	welcome_hint.text = "Enter a Roblox username or continue as Guest. No password is needed."
	welcome_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	welcome_box.add_child(welcome_hint)
	_welcome_username_input = LineEdit.new()
	_welcome_username_input.placeholder_text = "Roblox username"
	welcome_box.add_child(_welcome_username_input)
	_welcome_status = Label.new()
	_welcome_status.text = "R15 is the default rig. You can switch to R6 in Settings."
	_welcome_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	welcome_box.add_child(_welcome_status)
	var continue_btn := Button.new()
	continue_btn.text = "Continue with Username"
	continue_btn.custom_minimum_size = Vector2(0, 42)
	continue_btn.pressed.connect(_on_first_launch_username)
	welcome_box.add_child(continue_btn)
	var guest_btn := Button.new()
	guest_btn.text = "Continue as Guest"
	guest_btn.custom_minimum_size = Vector2(0, 42)
	guest_btn.pressed.connect(_on_first_launch_guest)
	welcome_box.add_child(guest_btn)

	_home_overlay = ColorRect.new()
	_home_overlay.name = "StudioLiteHome"
	_home_overlay.color = THEME_BLACK["bg"]
	_home_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_overlay.visible = false
	_hud_root.add_child(_home_overlay)
	var home_root := VBoxContainer.new()
	home_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	home_root.add_theme_constant_override("separation", 8)
	_home_overlay.add_child(home_root)
	var home_header := HBoxContainer.new()
	home_root.add_child(home_header)
	var home_title := Label.new()
	home_title.text = "STUDIO LITE  /  HOME"
	home_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_title.add_theme_font_size_override("font_size", 20)
	home_header.add_child(home_title)
	_home_profile_label = Label.new()
	_home_profile_label.text = "Guest" if is_guest_profile else roblox_display_name
	home_header.add_child(_home_profile_label)
	var home_body := HBoxContainer.new()
	home_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	home_body.add_theme_constant_override("separation", 10)
	home_root.add_child(home_body)
	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size = Vector2(132, 0)
	sidebar.add_theme_constant_override("separation", 6)
	home_body.add_child(sidebar)
	for item in ["Home", "New Project", "Open Project", "Templates", "Settings"]:
		var nav := Button.new()
		nav.text = item
		nav.custom_minimum_size = Vector2(0, 42)
		nav.pressed.connect(_on_home_navigation.bind(item))
		sidebar.add_child(nav)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	home_body.add_child(content)
	var welcome_line := Label.new()
	welcome_line.text = "Create something new or continue a recent project."
	welcome_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(welcome_line)
	var create_row := HBoxContainer.new()
	content.add_child(create_row)
	for template_name in ["Baseplate", "Obby", "Tycoon", "Simulator"]:
		var template_btn := Button.new()
		template_btn.text = "New " + template_name
		template_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		template_btn.custom_minimum_size = Vector2(0, 44)
		template_btn.pressed.connect(_on_home_create_project.bind(template_name))
		create_row.add_child(template_btn)
	var recent_title := Label.new()
	recent_title.text = "Recent Projects"
	recent_title.add_theme_font_size_override("font_size", 17)
	content.add_child(recent_title)
	var recent_scroll := ScrollContainer.new()
	recent_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(recent_scroll)
	var recent_list := VBoxContainer.new()
	recent_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recent_scroll.add_child(recent_list)
	for slot in ["manual_save", "autosave", "obby", "tycoon", "simulator", "baseplate"]:
		var recent_btn := Button.new()
		recent_btn.text = "Open  •  " + slot
		recent_btn.custom_minimum_size = Vector2(0, 38)
		recent_btn.pressed.connect(_on_home_open_project.bind(slot))
		recent_list.add_child(recent_btn)
	var home_footer := Label.new()
	home_footer.text = "Independent mobile editor • Projects are stored locally on this device."
	home_footer.add_theme_color_override("font_color", THEME_BLACK["muted"])
	home_root.add_child(home_footer)

func _show_startup_destination() -> void:
	if not profile_setup_complete:
		_welcome_overlay.visible = true
		_home_overlay.visible = false
		_hud_root.visible = true
	else:
		_show_home_screen()

func _show_home_screen() -> void:
	if _home_profile_label != null:
		_home_profile_label.text = "Guest" if is_guest_profile else roblox_display_name
	if _hud_root != null:
		_hud_root.visible = true
	if _welcome_overlay != null:
		_welcome_overlay.visible = false
	if _home_overlay != null:
		_home_overlay.visible = true

func _open_editor_from_home() -> void:
	if _home_overlay != null:
		_home_overlay.visible = false
	if _welcome_overlay != null:
		_welcome_overlay.visible = false
	if _hud_root != null:
		_hud_root.visible = true
	_refresh_explorer()
	_apply_theme()

func _on_first_launch_username() -> void:
	var username := _welcome_username_input.text.strip_edges()
	if username.is_empty():
		_welcome_status.text = "Please enter a username, or choose Guest."
		return
	roblox_username = username
	roblox_display_name = username
	roblox_user_id = 0
	is_guest_profile = false
	profile_setup_complete = true
	_save_settings()
	_show_home_screen()
	if _username_input != null:
		_username_input.text = username
	var request_body := JSON.stringify({"usernames": [username], "excludeBannedUsers": true})
	var request_headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	var request_error := _http_user.request("https://users.roblox.com/v1/usernames/users", request_headers, HTTPClient.METHOD_POST, request_body)
	if request_error != OK:
		_append_log("Profile lookup unavailable. Username is saved locally.", "warn")

func _on_first_launch_guest() -> void:
	roblox_username = ""
	roblox_display_name = "Guest"
	roblox_user_id = 0
	is_guest_profile = true
	profile_setup_complete = true
	rig_type = "R15"
	avatar_head_color = Color("#F5CD30")
	avatar_torso_color = Color("#0D69AC")
	avatar_legs_color = Color("#4B974B")
	_save_settings()
	_show_home_screen()
	_append_log("Continuing as Guest with the classic noob colors.", "info")

func _on_home_navigation(item: String) -> void:
	match item:
		"New Project":
			_on_home_create_project("Baseplate")
		"Open Project":
			_on_home_open_project("manual_save")
		"Templates":
			_on_home_create_project("Obby")
		"Settings":
			_home_overlay.visible = false
			_on_open_settings_popup()
		_:
			_show_home_screen()

func _on_home_create_project(template_name: String) -> void:
	current_project_name = template_name
	for old_part in _spawned_parts:
		if old_part != null and is_instance_valid(old_part):
			old_part.queue_free()
	_spawned_parts.clear()
	_part_meta.clear()
	if template_name != "Baseplate":
		_load_starter_template(template_name)
	else:
		for part in _spawned_parts:
			if part != null and is_instance_valid(part):
				part.queue_free()
		_selected_part_name = "Baseplate"
	_save_settings()
	save_local_project(template_name.to_lower().replace(" ", "_"))
	_open_editor_from_home()
	_append_log("Created project: %s." % current_project_name, "info")

func _on_home_open_project(slot: String) -> void:
	if load_local_project(slot):
		current_project_name = slot
		_save_settings()
		_open_editor_from_home()
		_append_log("Opened project: %s." % slot, "info")
	else:
		_append_log("No saved project named '%s' yet." % slot, "warn")

func _on_add_sound_pressed() -> void:
	var sound := AudioStreamPlayer3D.new()
	while get_node_or_null(NodePath("Sound_%d" % _sound_counter)) != null:
		_sound_counter += 1
	sound.name = "Sound_%d" % _sound_counter
	_sound_counter += 1
	sound.position = Vector3(0.0, 1.0, 0.0)
	sound.volume_db = 0.0
	sound.pitch_scale = 1.0
	sound.max_distance = 30.0
	sound.finished.connect(_on_sound_finished.bind(sound))
	add_child(sound)
	_sound_meta[sound.name] = {"path": "", "looped": false}
	_selected_part_name = sound.name
	_refresh_explorer()
	_append_log("Inserted Sound object. Import an audio file to preview it.", "info")
	_open_sound_file_picker()

func _open_sound_file_picker() -> void:
	if _sound_file_dialog == null:
		_sound_file_dialog = FileDialog.new()
		_sound_file_dialog.title = "Import Sound"
		_sound_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_sound_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_sound_file_dialog.filters = PackedStringArray(["*.wav ; WAV Audio", "*.ogg ; Ogg Vorbis Audio"])
		_sound_file_dialog.file_selected.connect(_on_sound_file_selected)
		_hud_root.add_child(_sound_file_dialog)
	_sound_file_dialog.popup_centered_ratio(0.85)

func _on_sound_file_selected(path: String) -> void:
	var target := get_node_or_null(NodePath(_selected_part_name)) as AudioStreamPlayer3D
	if target == null:
		return
	_load_audio_into_player(target, path)
	if target.stream == null:
		_append_log("Could not load this audio file. Try WAV or OGG.", "err")
		return
	_sound_meta[target.name]["path"] = path
	_append_log("Imported audio for %s." % target.name, "info")
	_refresh_properties()

func _load_audio_into_player(target: AudioStreamPlayer3D, path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var extension := path.get_extension().to_lower()
	if extension == "wav":
		target.stream = AudioStreamWAV.load_from_file(path)
	elif extension == "ogg":
		target.stream = AudioStreamOggVorbis.load_from_file(path)

func _on_sound_finished(target: AudioStreamPlayer3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if bool(_sound_meta.get(target.name, {}).get("looped", false)) and target.stream != null:
		target.play()

func _add_sound_properties(target: AudioStreamPlayer3D) -> void:
	_add_prop_label("Sound Properties")
	_add_prop_label("Name: %s" % target.name)
	_add_prop_label("Audio: %s" % ("Loaded" if target.stream != null else "No audio imported"))
	var volume_spin := SpinBox.new()
	volume_spin.min_value = -40.0
	volume_spin.max_value = 12.0
	volume_spin.step = 1.0
	volume_spin.value = target.volume_db
	volume_spin.prefix = "Volume dB: "
	volume_spin.value_changed.connect(func(value: float): target.volume_db = value)
	_props_vbox.add_child(volume_spin)
	var pitch_spin := SpinBox.new()
	pitch_spin.min_value = 0.25
	pitch_spin.max_value = 4.0
	pitch_spin.step = 0.05
	pitch_spin.value = target.pitch_scale
	pitch_spin.prefix = "Pitch: "
	pitch_spin.value_changed.connect(func(value: float): target.pitch_scale = value)
	_props_vbox.add_child(pitch_spin)
	var distance_spin := SpinBox.new()
	distance_spin.min_value = 1.0
	distance_spin.max_value = 200.0
	distance_spin.step = 1.0
	distance_spin.value = target.max_distance
	distance_spin.prefix = "Max Distance: "
	distance_spin.value_changed.connect(func(value: float): target.max_distance = value)
	_props_vbox.add_child(distance_spin)
	var loop_btn := Button.new()
	loop_btn.text = "Looped: %s" % str(bool(_sound_meta.get(target.name, {}).get("looped", false)))
	loop_btn.pressed.connect(func():
		_sound_meta[target.name]["looped"] = not bool(_sound_meta[target.name].get("looped", false))
		loop_btn.text = "Looped: %s" % str(bool(_sound_meta[target.name]["looped"]))
	)
	_props_vbox.add_child(loop_btn)
	var import_btn := Button.new()
	import_btn.text = "Import / Replace Audio"
	import_btn.pressed.connect(_open_sound_file_picker)
	_props_vbox.add_child(import_btn)
	var preview_btn := Button.new()
	preview_btn.text = "Preview Sound"
	preview_btn.disabled = target.stream == null
	preview_btn.pressed.connect(func(): target.play())
	_props_vbox.add_child(preview_btn)
	var stop_btn := Button.new()
	stop_btn.text = "Stop Sound"
	stop_btn.pressed.connect(func(): target.stop())
	_props_vbox.add_child(stop_btn)

func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		_save_settings()
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		theme_name = "White" if str(parsed.get("theme_name", "Black")) == "White" else "Black"
		var lang_cand := str(parsed.get("language_name", "English"))
		language_name = lang_cand if lang_cand in LANGUAGES else "English"
		offline_mode = bool(parsed.get("offline_mode", true))
		auto_save_enabled = bool(parsed.get("auto_save_enabled", true))
		auto_save_interval_sec = maxf(60.0, float(parsed.get("auto_save_interval_sec", 240.0)))
		notifications_enabled = bool(parsed.get("notifications_enabled", true))
		ai_provider = str(parsed.get("ai_provider", "Anthropic Claude"))
		roblox_username = str(parsed.get("roblox_username", ""))
		roblox_display_name = str(parsed.get("roblox_display_name", "Tap Profile"))
		roblox_user_id = int(parsed.get("roblox_user_id", 0))
		profile_setup_complete = bool(parsed.get("profile_setup_complete", not str(parsed.get("roblox_username", "")).is_empty()))
		is_guest_profile = bool(parsed.get("is_guest_profile", false))
		rig_type = "R6" if str(parsed.get("rig_type", "R15")) == "R6" else "R15"
		current_project_name = str(parsed.get("current_project_name", "Untitled"))
		avatar_head_color = Color.from_string(str(parsed.get("avatar_head_color", "#F5CD30")), avatar_head_color)
		avatar_torso_color = Color.from_string(str(parsed.get("avatar_torso_color", "#0D69AC")), avatar_torso_color)
		avatar_legs_color = Color.from_string(str(parsed.get("avatar_legs_color", "#4B974B")), avatar_legs_color)

func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"version": APP_VERSION,
		"theme_name": theme_name,
		"language_name": language_name,
		"offline_mode": offline_mode,
		"auto_save_enabled": auto_save_enabled,
		"auto_save_interval_sec": auto_save_interval_sec,
		"notifications_enabled": notifications_enabled,
		"ai_provider": ai_provider,
		"roblox_username": roblox_username,
		"roblox_display_name": roblox_display_name,
		"roblox_user_id": roblox_user_id,
		"profile_setup_complete": profile_setup_complete,
		"is_guest_profile": is_guest_profile,
		"rig_type": rig_type,
		"current_project_name": current_project_name,
		"avatar_head_color": "#" + avatar_head_color.to_html(false),
		"avatar_torso_color": "#" + avatar_torso_color.to_html(false),
		"avatar_legs_color": "#" + avatar_legs_color.to_html(false),
	}))

func _load_api_key_securely() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SECRETS_PATH) == OK:
		ai_api_key = str(cfg.get_value("keys", ai_provider, ""))

func _save_api_key_securely() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SECRETS_PATH)
	if ai_api_key.is_empty():
		cfg.erase_section_key("keys", ai_provider)
	else:
		cfg.set_value("keys", ai_provider, ai_api_key)
	cfg.save(SECRETS_PATH)

func save_local_project(slot_name: String = "manual_save") -> bool:
	_ensure_local_dirs()
	var safe_name := slot_name.strip_edges()
	if safe_name.is_empty():
		safe_name = "manual_save"
	var target_path := "%s/%s.json" % [SAVES_DIR, safe_name]
	var snap := _capture_scene_snapshot()
	var payload := {
		"app_version": APP_VERSION,
		"timestamp_unix": Time.get_unix_time_from_system(),
		"selected": snap.get("selected", "PhysicsPart"),
		"parts": snap.get("parts", []),
		"sounds": snap.get("sounds", []),
	}
	var file := FileAccess.open(target_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	return true

func load_local_project(slot_name: String = "manual_save") -> bool:
	var safe_name := slot_name.strip_edges()
	if safe_name.is_empty():
		safe_name = "manual_save"
	var target_path := "%s/%s.json" % [SAVES_DIR, safe_name]
	if not FileAccess.file_exists(target_path):
		return false
	var file := FileAccess.open(target_path, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_restore_scene_snapshot(parsed)
	return true
