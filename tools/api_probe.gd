# このプロジェクトで使う Godot の API 名が、この版の ClassDB に実在するかを確かめて印字する(仕様書 §0「推測で書かない」)。
# 実行: python tools/gd.py run res://tools/api_probe.gd   全部あれば API_OK、無ければ MISSING の行と終了コード 1。
# 写し元: knock-chain の tools/api_probe.gd(コミット 242bcba)。調べる名前はこのゲームの物。
extends SceneTree

const METHODS := {
	"SpriteFrames": ["add_animation", "remove_animation", "has_animation", "set_animation_speed", "set_animation_loop",
		"get_animation_loop", "add_frame", "get_frame_count", "get_frame_texture", "get_animation_speed"],
	"AnimatedSprite2D": ["play", "pause"],
	"FileAccess": ["get_file_as_string", "file_exists", "open", "store_string", "close"],
	"JSON": ["parse_string", "stringify", "parse"],
	"RegEx": ["create_from_string", "search_all", "search"],
	"SceneTree": ["create_timer", "quit"],
	"OS": ["get_cmdline_user_args", "get_cmdline_args", "has_environment", "get_environment", "get_keycode_string"],
	"CanvasItem": ["draw_rect", "draw_texture_rect", "queue_redraw", "draw_circle", "draw_colored_polygon", "draw_line",
		"draw_set_transform", "draw_texture", "draw_string", "draw_string_outline", "draw_multiline_string", "draw_polyline"],
	"DirAccess": ["get_files_at", "rename_absolute", "remove_absolute", "make_dir_recursive_absolute"],
	"InputMap": ["add_action", "has_action", "action_add_event", "action_has_event", "action_get_events", "action_erase_event"],
	"Input": ["is_action_pressed", "parse_input_event", "action_press", "action_release"],
	"InputEvent": ["is_action_pressed", "is_action"],
	"Viewport": ["set_input_as_handled", "push_input"],
	"Time": ["get_ticks_msec", "get_ticks_usec", "get_unix_time_from_system", "get_date_dict_from_system", "get_unix_time_from_datetime_string", "get_datetime_dict_from_unix_time"],
	"DisplayServer": ["clipboard_set"],
	"Theme": ["set_stylebox", "set_color"],
	"StyleBoxFlat": ["set_border_width_all", "set_corner_radius_all"],
	"FontFile": ["has_char"],
	"TextServer": ["name_to_tag"],
	"TextServerManager": ["get_primary_interface"],
	"Node": ["queue_free", "move_child", "get_viewport", "remove_child"],
	"RegExMatch": ["get_string"],
	"Engine": ["get_process_frames"],
	"ResourceLoader": ["exists"],
	"AudioStreamPlayer": ["play"],
	"Texture2D": ["get_size", "get_width", "get_height"],
	"Image": ["load_from_file", "create", "convert", "resize", "get_pixel", "set_pixel", "get_region", "get_size",
		"fill", "fill_rect", "blend_rect", "blit_rect", "save_png"],
	"ProjectSettings": ["globalize_path"],
	"Control": ["add_theme_font_size_override", "add_theme_font_override", "add_theme_color_override", "add_theme_constant_override",
		"grab_focus", "has_focus", "accept_event", "set_anchors_preset"],
}
const PROPS := {
	"AnimatedSprite2D": ["sprite_frames", "centered", "offset", "flip_h", "frame", "animation", "speed_scale"],
	"InputEventJoypadButton": ["button_index"],
	"InputEventJoypadMotion": ["axis", "axis_value"],
	"AudioStreamPlayer": ["stream", "pitch_scale", "volume_db"],
	"AtlasTexture": ["atlas", "region"],
	"Label": ["text", "horizontal_alignment", "autowrap_mode"],
	"JSON": ["data"],
	"InputEventAction": ["action", "pressed"],
	"InputEventKey": ["physical_keycode", "pressed", "echo"],
	"FontVariation": ["base_font", "variation_opentype"],
	"Theme": ["default_font", "default_font_size"],
	"StyleBoxFlat": ["bg_color", "border_color", "content_margin_left"],
	"Control": ["theme", "focus_mode", "custom_minimum_size", "size_flags_horizontal", "mouse_filter", "size"],
	"Button": ["text", "alignment", "disabled"],
	"BoxContainer": ["alignment"],
	"ColorRect": ["color"],
	"CanvasItem": ["modulate", "visible"],
}
const SIGNALS := {
	"AnimatedSprite2D": ["frame_changed", "animation_finished"],
	"BaseButton": ["pressed"],
	"Control": ["focus_entered", "gui_input"],
	"Input": ["joy_connection_changed"],
}
const CONSTS := {
	"Image": ["INTERPOLATE_LANCZOS", "FORMAT_RGBA8"],
	"TextServer": ["AUTOWRAP_WORD_SMART"],
	"Node": ["NOTIFICATION_APPLICATION_FOCUS_OUT"],
	"Control": ["PRESET_FULL_RECT", "FOCUS_ALL", "SIZE_SHRINK_CENTER", "MOUSE_FILTER_IGNORE"],
	"BoxContainer": ["ALIGNMENT_CENTER"],
}


func _initialize() -> void:
	var missing := 0
	for cls: String in METHODS:
		for m: String in METHODS[cls]:
			if not ClassDB.class_has_method(cls, m):
				print("MISSING method %s.%s" % [cls, m])
				missing += 1
	for cls: String in PROPS:
		var names := ClassDB.class_get_property_list(cls).map(func(p: Dictionary) -> String: return p["name"])
		for p: String in PROPS[cls]:
			if not p in names:
				print("MISSING property %s.%s" % [cls, p])
				missing += 1
	for cls: String in SIGNALS:
		for s: String in SIGNALS[cls]:
			if not ClassDB.class_has_signal(cls, s):
				print("MISSING signal %s.%s" % [cls, s])
				missing += 1
	for cls: String in CONSTS:
		for c: String in CONSTS[cls]:
			if not ClassDB.class_has_integer_constant(cls, c):
				print("MISSING constant %s.%s" % [cls, c])
				missing += 1
	print("Godot %s" % Engine.get_version_info()["string"])
	if missing == 0:
		print("API_OK")
	quit(1 if missing else 0)
