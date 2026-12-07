extends RefCounted
## The pattern tables of lint.gd (WP-06-08: split out so lint.gd stays under its 600 lines). Constants only; lint.gd reads
## them as Tables.FENCE and so on. No global class name (the supervisor runs before the class cache exists: manifest.gd).

const NODE_PATH_CALLS: String = "(?<![\\w])(get_node|get_node_or_null|has_node|get_node_and_resource|NodePath)\\s*\\(\\s*|\\$\\s*"

## [regex, label, hint]. The first block is the contract's list (PACK.md); the block marked "kernel extension" closes
## obvious holes in the same spirit (other doors to the global random generator) and is listed in API.md.
const FENCE: Array = [
	["(?m)^[ \\t]*class_name\\b", "class_name", "pack scripts never declare a global class"],
	["@tool\\b", "@tool", ""],
	["(?<![\\w.])OS\\b", "OS.", ""],                       # N4: the bare name too (`var o = OS`)
	["\\bFileAccess\\b", "FileAccess", "read data/ with ctx.read_json()"],
	["\\bDirAccess\\b", "DirAccess", ""],
	["\\bResourceSaver\\b", "ResourceSaver", ""],
	["\\bProjectSettings\\b", "ProjectSettings.", ""],    # N4: the bare name too
	["\\bEngine\\s*\\.\\s*get_singleton\\b", "Engine.get_singleton", ""],
	["\\bClassDB\\b", "ClassDB.", ""],                    # N4: the bare name too
	["\\bHTTPRequest\\b", "HTTPRequest", ""],
	["\\bHTTPClient\\b", "HTTPClient", ""],
	["\\bStreamPeer\\w*", "StreamPeer", ""],
	["\\bTCPServer\\b", "TCPServer", ""],
	["\\bUDPServer\\b", "UDPServer", ""],
	["\\bPacketPeer\\w*", "PacketPeer", ""],
	["\\bWebSocketPeer\\b", "WebSocketPeer", ""],
	["\\bENetConnection\\b", "ENetConnection", ""],
	["\\bThread\\b", "Thread", ""],
	["\\bMutex\\b", "Mutex", ""],
	["\\bSemaphore\\b", "Semaphore", ""],
	["\\bJavaScriptBridge\\b", "JavaScriptBridge", ""],
	["\\bExpression\\b", "Expression", ""],
	["\\bGDScript\\s*\\.\\s*new\\b", "GDScript.new", ""],
	["\\bstr_to_var\\b", "str_to_var", ""],
	["\\bbytes_to_var\\w*", "bytes_to_var", ""],
	["get_tree\\s*\\(\\s*\\)\\s*\\.\\s*root\\b", "get_tree().root", "build under ctx.root"],
	["\\bchange_scene\\w*", "change_scene", ""],
	["get_tree\\s*\\(\\s*\\)\\s*\\.\\s*quit\\b", "get_tree().quit", ""],
	["\\bTime\\s*\\.\\s*get_ticks\\w*", "Time.get_ticks", "time is ctx.frame (60 per second)"],
	["\\bTime\\s*\\.\\s*get_unix\\w*", "Time.get_unix", "time is ctx.frame (60 per second)"],
	["(?<![\\w.])randf\\s*\\(", "randf(", "use ctx.rng"],
	["(?<![\\w.])randi\\s*\\(", "randi(", "use ctx.rng"],
	["(?<![\\w.])randomize\\s*\\(", "randomize(", "use ctx.rng"],
	# kernel extension
	["(?<![\\w.])randf_range\\s*\\(", "randf_range(", "use ctx.rng (kernel extension of the fence)"],
	["(?<![\\w.])randi_range\\s*\\(", "randi_range(", "use ctx.rng (kernel extension of the fence)"],
	["(?<![\\w.])randfn\\s*\\(", "randfn(", "use ctx.rng (kernel extension of the fence)"],
	["\\.\\s*shuffle\\s*\\(", ".shuffle(", "uses the global generator; use ctx.shuffle() (kernel extension of the fence)"],
	["\\.\\s*pick_random\\s*\\(", ".pick_random(", "uses the global generator; use ctx.pick() (kernel extension of the fence)"],
	["\\.\\s*randomize\\s*\\(", ".randomize(", "a generator seeded from the clock: set its seed from ctx.seed, or use ctx.rng (kernel extension of the fence)"],
	["\\bWorkerThreadPool\\b", "WorkerThreadPool", "kernel extension of the fence"],
	# ---- N4 (2026-11-11): the holes a scout found. No seed, kernel example or promoted pack needs any of these.
	# reflection: a name in a string is invisible to a text check
	["(?<![\\w])call\\b", "call(", "reflection: call the method by its name (N4)"],
	["(?<![\\w])callv\\b", "callv(", "reflection: call the method by its name (N4)"],
	["(?<![\\w])call_deferred\\b", "call_deferred(", "reflection: call the method by its name (N4)"],
	["(?<![\\w])(call_group|call_group_flags|propagate_call|propagate_notification)\\b", "call_group(", "reflection (N4)"],
	["(?<![\\w])Callable\\s*(\\(|\\.\\s*create\\b)", "Callable(", "reflection: write the method itself, obj.method (N4)"],
	["\\.\\s*set\\b", ".set(", "reflection: assign the property, obj.name = value; d[key] = value for a Dictionary (N4)"],
	["(?<![\\w])(set_deferred|set_indexed)\\b", "set_deferred(", "reflection: assign the property (N4)"],
	["\\bset_script\\b", "set_script", "make the node from its script: ctx.load_script(path).new() (N4)"],
	["\\.\\s*script\\s*=(?!=)", ".script =", "make the node from its script: ctx.load_script(path).new() (N4)"],
	["\\.\\s*source_code\\b", ".source_code", "a script is a file of the pack, never text built at run time (N4)"],
	["\\.\\s*reload\\b", ".reload(", "a script is a file of the pack, never text built at run time (N4)"],
	["\\b(instance_from_id|dict_to_inst)\\b", "instance_from_id", "N4"],
	# engine classes that read or write files, open the network, or reach past the kernel
	["\\bResourceLoader\\b", "ResourceLoader", "use ctx.load_script() and ctx.read_json() (N4)"],
	["\\bConfigFile\\b", "ConfigFile", "N4"],
	["\\bZIP(Reader|Packer)\\b", "ZIPReader/ZIPPacker", "N4"],
	["\\bPCKPacker\\b", "PCKPacker", "N4"],
	["\\bXMLParser\\b", "XMLParser", "N4"],
	["\\bload_from_file\\b", "load_from_file", "pictures are built in memory (Image.create) or come from the kit (N4)"],
	["\\.\\s*(save_(png|jpg|exr|webp)\\w*|save_to_wav)\\b", "Image.save_*", "a pack writes no files (N4)"],
	["\\bPackedScene\\b", "PackedScene", "a scene file can carry scripts lint cannot read (N4)"],
	["\\bMarshalls\\b", "Marshalls", "N4"],
	["\\bMultiplayer\\w+", "Multiplayer*", "N4"],
	["\\bENetMultiplayerPeer\\b", "ENetMultiplayerPeer", "N4"],
	["\\bWebRTC\\w*", "WebRTC*", "N4"],
	["\\bget_multiplayer\\b|(?<![\\w])multiplayer\\s*\\.|(?<![\\w])rpc(_id)?\\s*\\(|@rpc\\b", "multiplayer", "N4"],
	["\\b(Crypto\\w*|HashingContext|AESContext|HMACContext|X509Certificate|TLSOptions)\\b", "Crypto", "N4"],
	["\\bDisplayServer\\b", "DisplayServer", "N4"],
	["\\bRenderingServer\\b", "RenderingServer", "N4"],
	["\\bRenderingDevice\\b", "RenderingDevice", "N4"],
	["\\bPhysicsServer[23]D\\w*", "PhysicsServer", "bodies come from TLBodies (N4)"],
	["\\bAudioServer\\b", "AudioServer", "sound goes through TLAudio (N4)"],
	["\\bPerformance\\b", "Performance", "N4"],
	["(?<![\\w.])Input\\b", "Input.", "input goes through ctx.input, the door a bot uses too (N4)"],
	["(?<![\\w.])InputMap\\b", "InputMap", "input goes through ctx.input (N4)"],
	["\\bEngine\\b(?!\\s*\\.\\s*get_singleton\\b)", "Engine.", "N4"],
	["\\bTime\\s*\\.\\s*get_(datetime|date|time)\\w*", "Time.get_datetime", "time is ctx.frame (60 per second) (N4)"],
	# the scene tree above the pack
	["\\bget_tree\\b(?!\\s*\\(\\s*\\)\\s*\\.\\s*(root\\b|quit\\b|change_scene))", "get_tree()", "the pack lives under ctx.root (N4)"],
	["\\bget_root\\b", "get_root(", "build under ctx.root (N4)"],
	["\\b(get_parent|find_parent)\\b", "get_parent(", "a parent chain leaves ctx.root (N4)"],
	["\\bget_(window|viewport)\\b", "get_window()/get_viewport()", "the window is the tree's root (N4)"],
	# the same doors by another name: a singleton or a class kept in a variable, a method taken without calling it
	["(?<![\\w.])Time\\b(?!\\s*\\.)", "Time (as a value)", "time is ctx.frame (N4)"],
	["(=|\\(|,|\\[|\\breturn)\\s*GDScript\\b(?!\\s*\\.\\s*new\\b)", "GDScript (as a value)", "N4"],
	# more engine classes that read files, record, or resolve names on the network
	["(?<![\\w.])IP\\b", "IP", "N4"],
	["\\bCamera(Server|Feed)\\b", "CameraServer", "N4"],
	["\\bAudioStreamMicrophone\\b|\\bAudioEffect(Capture|Record)\\b", "microphone", "N4"],
	["\\bGDExtension\\w*", "GDExtension", "N4"],
	["\\b(GLTF|FBX)\\w+", "GLTF/FBX", "N4"],
	["\\bload_(dynamic|bitmap)_font\\b", "load_dynamic_font", "N4"],
	["(?<![\\w.])(load|preload)\\b(?!\\s*\\()", "load (as a value)", "N4"],
	["\\bWebSocket(?!Peer\\b)\\w+", "WebSocket*", "N4"],
	["\\bENet(?!Connection\\b|MultiplayerPeer\\b)\\w+", "ENet*", "N4"],
	["\\b(UPNP\\w*|DTLSServer|SceneMultiplayer)\\b", "UPNP/DTLSServer/SceneMultiplayer", "N4"],
	["\\b(Java(?!ScriptBridge\\b)\\w+|JNISingleton|EngineDebugger)\\b", "JavaClassWrapper/EngineDebugger", "N4"],
	["\\b(FileDialog|LinkButton)\\b", "FileDialog/LinkButton", "a pack opens no file chooser and no web address (N4)"],
	# ---- P7 (2026-11-11): the fence follows the seam: no device read past ctx.input, no clock but the tick count, no other pack's nodes
	["\\bInputEvent\\w*", "InputEvent*", "a device event read past ctx.input is not in the input record (P7)"],
	["(?m)^[ \\t]*func\\s+_(unhandled_)?input\\s*\\(", "_input handler", "input goes through ctx.input (P7; an error since P11)"],
	["(?m)^[ \\t]*func\\s+_(unhandled_key_input|shortcut_input|gui_input)\\s*\\(", "_gui_input handler", "input goes through ctx.input (P7)"],
	["\\bset_process_(unhandled_key_|unhandled_|shortcut_)?input\\b", "set_process_input", "the kernel switches a pack's event handlers off; input goes through ctx.input (P7)"],
	["\\b(get_(global|local)_mouse_position|warp_mouse|get_mouse_position)\\b", "mouse position", "the pointer is ctx.input (TLInput.LOOK_X, LOOK_Y, ZOOM) (P7)"],
	["\\b(Button|CheckBox|CheckButton|OptionButton|MenuButton|TextureButton|LineEdit|TextEdit|CodeEdit|SpinBox|HSlider|VSlider|ItemList|TabBar|PopupMenu|ColorPicker\\w*)\\s*\\.\\s*new\\b", "a control that takes clicks or keys", "it reads a device past ctx.input; text and bars on screen are TLHud (P7)"],
	["\\baccept_devices\\b", "accept_devices", "the kernel decides when devices are read (P7)"],
	["(?m)^[ \\t]*func\\s+_process\\s*\\(", "_process", "it runs once per drawn picture, not once per tick: the game's code runs in _pack_tick (or _physics_process), 60 times a second (P7)"],
	["\\bget_(physics_)?process_delta_time\\b", "get_process_delta_time", "time is ctx.frame (60 per second) (P7)"],
	["\\b(create_tween|Tween|Tweener|AnimationPlayer|AnimationTree|SceneTreeTimer)\\b", "Tween/AnimationPlayer", "it runs on the engine's clock, not on the tick count; move things in _pack_tick (P7)"],
	["\\bTimer\\b", "Timer", "it runs on the engine's clock; count frames, or use the clock of TLRules (P7)"],
	["\\bget_world_3d\\b", "get_world_3d()", "the world belongs to every pack in it; ask TLLaws.surface_under or a TLTrigger (P7)"],
	["\\.\\s*holder\\b(?!\\s*\\()", ".holder", "the node above the pack is the kernel's; the pack lives under ctx.root (P7)"],
	["ctx\\s*\\.\\s*_\\w+|\\.\\s*(input|cameras)\\s*\\.\\s*_\\w+", "a private member of the kernel", "names that start with _ are the kernel's side of ctx (P7)"],
	["\\bTLContext\\s*\\.\\s*(current|enter|leave)\\b", "TLContext.current", "the pack being called is the kernel's business; a pack keeps the ctx it was given (P7)"],
	["\\b(get_nodes_in_group|get_first_node_in_group|get_node_count_in_group)\\b", "get_nodes_in_group", "a group spans every pack of the world; keep your own list (P7)"],
]

## [regex, primitive that exists for it, pattern label]
const BYPASS: Array = [
	["\\bRigidBody3D\\s*\\.\\s*new\\s*\\(", "TLBodies.make / TLBall", "RigidBody3D.new()"],
	["\\bCharacterBody3D\\s*\\.\\s*new\\s*\\(", "TLBiped", "CharacterBody3D.new()"],
	["\\bVehicleBody3D\\s*\\.\\s*new\\s*\\(", "TLVehicle", "VehicleBody3D.new()"],
	["\\bArea3D\\s*\\.\\s*new\\s*\\(", "TLBodies.trigger", "Area3D.new()"],
	["\\bCamera3D\\s*\\.\\s*new\\s*\\(", "TLCameras", "Camera3D.new()"],
	["\\bAudioStreamPlayer\\w*\\s*\\.\\s*new\\s*\\(", "TLAudio", "AudioStreamPlayer*.new()"],
	["\\bTimer\\s*\\.\\s*new\\s*\\(", "TLRules (clock in frames)", "Timer.new()"],
	["\\b[GC]PUParticles3D\\s*\\.\\s*new\\s*\\(", "TLVfx", "Particles3D.new()"],
	["\\.\\s*apply_(central_|torque_)?impulse\\s*\\(", "TLBodies.push / TLBall.shoot", "apply_impulse"],
	["\\.\\s*apply_(central_)?force\\s*\\(", "TLBodies.push / TLVehicle", "apply_force"],
	["\\bmove_and_slide\\s*\\(", "TLBiped", "move_and_slide"],
]
## WP5b (Director's decision of 2026-11-10): look and geometry made by hand. The kernel and the style give materials,
## light and environment (primitive `style`, counted in scripts/, gen/ and tests/); geometry comes from the kit or from
## TLBodies.make (primitive `kit`, counted in scripts/ and tests/ only: a generator under gen/ that builds geometry is
## counted once by `kit_parts_added`, never twice). A row with "match" as its fourth entry labels the hit by its own text.
const BYPASS_STYLE: Array = [
	["\\b(StandardMaterial3D|ShaderMaterial|ORMMaterial3D)\\s*\\.\\s*new\\s*\\(", "style", "", "match"],
	["\\b(DirectionalLight3D|OmniLight3D|SpotLight3D|WorldEnvironment|Environment)\\s*\\.\\s*new\\s*\\(", "style", "", "match"],
]
const BYPASS_GEOMETRY: Array = [
	["\\b(Box|Sphere|Cylinder|Capsule|Plane|Prism|Quad|Torus|Text|Point|Array|Immediate)Mesh\\s*\\.\\s*new\\s*\\(", "kit", "", "match"],
	["\\bMeshInstance3D\\s*\\.\\s*new\\s*\\(", "kit", "", "match"],
]
const BYPASS_RULES: Array = [
	["(?m)^[ \\t]*var\\s+_?(score|scores|clock|timer|time_left|period|periods|lap|laps)\\w*\\b", "TLRules",
		"hand-rolled score or clock"],
]

## capability -> regex of kernel names that need it
const CAPABILITY_USE: Dictionary = {
	"physics": "\\bTL(Bodies|Trigger|Laws|Contact|Damage)\\b",
	"input": "\\bTLInput\\b|\\.\\s*input\\b",
	"ui": "\\bTLHud\\b",
	"audio": "\\bTLAudio\\b",
	"vfx": "\\bTLVfx(Node)?\\b",
	"camera": "\\bTL(Cameras|ChaseCam|OrbitCam)\\b|\\.\\s*cameras\\b",
	"rules": "\\bTLRules\\b",
	"ai": "\\bTLSteer\\b",
	"spawn": "\\bTLSpawner\\b",
	"fracture": "\\bTLFracture\\b",
	"vehicle": "\\bTLVehicle\\b",
	"biped": "\\bTLBiped\\b",
	"ball": "\\bTLBall\\b",
	"kit": "\\bTLKit\\b|\\bTLRigs\\b",
	"style": "\\bTLStyle\\b",
}
const GEOMETRY_RE: String = "\\b(ArrayMesh|SurfaceTool|ImmediateMesh|MeshDataTool|\\w+Mesh\\s*\\.\\s*new|CSG\\w+|MeshInstance3D\\s*\\.\\s*new)\\b"

## PACK.md amendment of 2026-12-07: a game (id `game.*`) calls TLHud.set_controls and ctx.offer_levels. The games that
## existed before that date and miss a call somewhere (house packs, promoted job games under site/, the proof and spike
## games under .tl/proof-games and the lanes' trees, the juice-day packs in docs/shifts; census of 7 Dec over every pack.json
## on the machine) are reported, not failed. The house games that make both calls (half_court, biplane_duel,
## bumper_kart_football, shield_wall, and hokej from the rink-game base since R2) are held to the rule. This list only shrinks.
const GAME_PREFIX: String = "game."
const GAME_GRANDFATHER: Array = [
	"game.against_3_hockey", "game.arsenal_hockey", "game.arsenal_j2b", "game.arsenal_j2b2", "game.arsenal_jb1",
	"game.arsenal_jb2", "game.arsenal_jb3", "game.arsenal_jb4", "game.arsenal_meteor_bots_core",
	"game.arsenal_meteor_hand", "game.arsenal_n", "game.arsenal_spike4b", "game.arsenal_t_nocarry",
	"game.biplane_duel_j2nd", "game.biplane_duel_j2nd2", "game.biplane_duel_n", "game.biplane_duel_spike3a",
	"game.biplane_duel_spike3a_hand", "game.biplane_duel_t2", "game.biplane_duel_two_biplanes",
	"game.bumper_kart_football_3", "game.bumper_kart_j2nd", "game.bumper_kart_j2nd2", "game.bumper_kart_n",
	"game.bumper_kart_spike1a", "game.bumper_kart_spike1a_off", "game.bumper_kart_spike1b", "game.bumper_kart_spike3a",
	"game.bumper_kart_t_cleanup", "game.duel", "game.fight_colosseum", "game.half_court_3_v", "game.half_court_hand",
	"game.half_court_j2nd", "game.half_court_j2nd2", "game.half_court_j2nd_cue", "game.half_court_n",
	"game.half_court_spike1a", "game.half_court_spike1a2", "game.half_court_spike1b", "game.half_court_spike1b2",
	"game.hockey_where_ice_has", "game.ice_hockey_three_against", "game.marble_run_three_marbles",
	"game.paddle_court", "game.parkour", "game.pirate_hockey_sharks_against", "game.robot_soccer",
	"game.robot_soccer_3_v", "game.robot_soccer_hand", "game.robot_soccer_j2b", "game.robot_soccer_jb1",
	"game.robot_soccer_jb2", "game.robot_soccer_jb3", "game.robot_soccer_n", "game.robot_soccer_spike2a",
	"game.robot_soccer_spike2a2", "game.robot_soccer_spike2b2", "game.robot_soccer_spike2b3",
	"game.robot_soccer_spike2b_juicy", "game.robot_soccer_spike2b_plain", "game.shield_wall_3_v",
	"game.shield_wall_hand", "game.shield_wall_j2b", "game.shield_wall_jb1", "game.shield_wall_jb2",
	"game.shield_wall_jb3", "game.shield_wall_jb4", "game.shield_wall_jb5", "game.shield_wall_n",
	"game.shield_wall_n2", "game.shield_wall_spike1a", "game.shield_wall_spike1a2", "game.shield_wall_spike1b",
	"game.shield_wall_spike1b2", "game.shield_wall_spike2a", "game.shield_wall_spike2b_juicy",
	"game.shield_wall_spike2b_plain", "game.shield_wall_spike5a", "game.shield_wall_spike5b",
	"game.shield_wall_spike5b_hand", "game.three_against_three_hockey", "game.topple_tower_crates_three"
]
