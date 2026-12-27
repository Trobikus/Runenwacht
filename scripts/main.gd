extends Node
## Einstiegspunkt: Menü, Verbindungsaufbau und Wechsel in die Welt.

const PORT := 24565
const MAX_CLIENTS := 1
const JOIN_TIMEOUT := 8.0
const WORLD_SCENE := preload("res://scenes/world.tscn")

var world: World
var menu: MainMenu
var discovery: LanDiscovery
var _join_attempt := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			SaveGame.profile = arg.trim_prefix("--profile=")
	# Rest eines früheren Updates.
	if OS.has_feature("template"):
		DirAccess.remove_absolute(OS.get_executable_path() + ".old")
	ThemeDB.get_default_theme().merge_with(Style.theme())
	discovery = LanDiscovery.new()
	add_child(discovery)
	menu = MainMenu.new()
	add_child(menu)
	if Updater.wanted():
		add_child(Updater.new())
	menu.solo_pressed.connect(start_solo)
	menu.host_pressed.connect(start_host)
	menu.join_pressed.connect(start_join)
	menu.cancel_pressed.connect(leave.bind(""))
	discovery.game_found.connect(menu.show_game)
	discovery.start_searching()
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(leave.bind("Verbindung fehlgeschlagen."))
	multiplayer.server_disconnected.connect(leave.bind("Der Host hat die Partie beendet."))


func start_solo() -> void:
	discovery.stop()
	_enter_world(true, "")


func start_host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_CLIENTS) != OK:
		menu.show_status("Port %d ist belegt. Läuft schon eine Partie auf diesem PC?" % PORT)
		return
	multiplayer.multiplayer_peer = peer
	discovery.start_hosting(menu.player_name())
	var ips := LanDiscovery.local_ips()
	_enter_world(true, "Koop offen, deine IP: %s" % (", ".join(ips) if ips.size() > 0 else "kein LAN gefunden"))


func start_join(address: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	if address.is_empty() or peer.create_client(address, PORT) != OK:
		menu.show_status("Diese Adresse ist ungültig.")
		return
	discovery.stop()
	# Die Welt muss stehen, bevor der Host seine Objekte schickt.
	_enter_world(false, "")
	menu.show_connecting(address)
	multiplayer.multiplayer_peer = peer
	_join_attempt += 1
	var attempt := _join_attempt
	await get_tree().create_timer(JOIN_TIMEOUT).timeout
	if attempt == _join_attempt and world != null and menu.visible:
		leave("Keine Antwort von %s. Ist die Partie offen und die Firewall beim Host freigegeben?" % address)


func leave(message: String) -> void:
	_join_attempt += 1
	get_tree().paused = false
	if world != null:
		world.save_character()
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		remove_child(world)
		world.queue_free()
		world = null
	menu.show_menu(message)
	discovery.start_searching()


func _enter_world(hosting: bool, info: String) -> void:
	world = WORLD_SCENE.instantiate()
	world.hosting = hosting
	world.player_name = menu.player_name()
	world.player_klass = menu.player_klass()
	world.session_info = info
	world.leave_requested.connect(leave.bind(""))
	add_child(world)
	menu.visible = not hosting


func _on_connected() -> void:
	menu.visible = false
	world.join()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and world != null:
		world.save_character()
