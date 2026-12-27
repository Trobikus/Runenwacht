class_name LanDiscovery
extends Node
## Findet Partien im LAN: Der Suchende ruft per Broadcast, der Host antwortet direkt.

signal game_found(id: String, address: String, host_name: String, version: String)

const PORT := 24566
const MAGIC := "RUNENWACHT"

var _udp := PacketPeerUDP.new()
var _hosting := false
var _searching := false
var _timer := 0.0
var _reply := PackedByteArray()


func start_hosting(host_name: String) -> void:
	stop()
	var id := str(randi())
	_reply = JSON.stringify([MAGIC, id, host_name, version()]).to_utf8_buffer()
	if _udp.bind(PORT) != OK:
		push_warning("LAN-Suche nicht verfügbar, Beitritt nur per IP möglich.")
		return
	_hosting = true


func start_searching() -> void:
	stop()
	_udp.set_broadcast_enabled(true)
	_searching = _udp.bind(0) == OK
	_timer = 0.0


func stop() -> void:
	_udp.close()
	_hosting = false
	_searching = false


func _process(delta: float) -> void:
	if _hosting:
		while _udp.get_available_packet_count() > 0:
			var text := _udp.get_packet().get_string_from_utf8()
			if text == MAGIC:
				_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
				_udp.put_packet(_reply)
	elif _searching:
		_timer -= delta
		if _timer <= 0.0:
			_timer = 1.0
			for target in _targets():
				_udp.set_dest_address(target, PORT)
				_udp.put_packet(MAGIC.to_utf8_buffer())
		while _udp.get_available_packet_count() > 0:
			var data: Variant = JSON.parse_string(_udp.get_packet().get_string_from_utf8())
			if data is Array and data.size() == 4 and str(data[0]) == MAGIC:
				game_found.emit(str(data[1]), _udp.get_packet_ip(), str(data[2]).left(16), str(data[3]))


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


static func local_ips() -> PackedStringArray:
	var result := PackedStringArray()
	for ip in IP.get_local_addresses():
		var p := ip.split(".")
		if p.size() == 4 and (p[0] == "10" or (p[0] == "192" and p[1] == "168") \
				or (p[0] == "172" and p[1].to_int() >= 16 and p[1].to_int() <= 31)):
			result.append(ip)
	return result


## Windows schickt 255.255.255.255 nur über einen Adapter, daher zusätzlich jedes Subnetz.
func _targets() -> PackedStringArray:
	var result := PackedStringArray(["127.0.0.1", "255.255.255.255"])
	for ip in local_ips():
		result.append(ip.rsplit(".", true, 1)[0] + ".255")
	return result
