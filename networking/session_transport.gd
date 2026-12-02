extends RefCounted

var peer: MultiplayerPeer
var registration_scope: String = ""

func start_server(port: int, bind_address: String, tls_certificate: String, tls_key: String, limit: int) -> Error:
	var result: Error
	if not tls_certificate.is_empty() or not tls_key.is_empty():
		if tls_certificate.is_empty() or tls_key.is_empty() or not bind_address.is_valid_ip_address():
			return ERR_INVALID_PARAMETER
		var certificate := X509Certificate.new()
		var secret := CryptoKey.new()
		if certificate.load(tls_certificate) != OK or secret.load(tls_key) != OK:
			return ERR_CANT_OPEN
		var websocket := WebSocketMultiplayerPeer.new()
		result = websocket.create_server(port, bind_address, TLSOptions.server(secret, certificate))
		peer = websocket
	else:
		if bind_address != "127.0.0.1":
			return ERR_INVALID_PARAMETER
		var enet := ENetMultiplayerPeer.new()
		enet.set_bind_ip(bind_address)
		result = enet.create_server(port, limit)
		peer = enet
	return result

func start_client(port: int, remote_url: String, tls_ca: String) -> Error:
	var result: Error
	if remote_url.is_empty():
		registration_scope = "enet:127.0.0.1:%d" % port
		var enet := ENetMultiplayerPeer.new()
		result = enet.create_client("127.0.0.1", port)
		peer = enet
	else:
		if not remote_url.begins_with("wss://"):
			return ERR_INVALID_PARAMETER
		var ca: X509Certificate
		if not tls_ca.is_empty():
			ca = X509Certificate.new()
			if ca.load(tls_ca) != OK:
				return ERR_CANT_OPEN
		registration_scope = remote_url.trim_suffix("/")
		var websocket := WebSocketMultiplayerPeer.new()
		result = websocket.create_client(remote_url, TLSOptions.client(ca))
		peer = websocket
	return result

static func connected_peer(transport: MultiplayerPeer, id: int) -> bool:
	if transport is ENetMultiplayerPeer:
		var connection: ENetPacketPeer = transport.get_peer(id)
		return connection != null and connection.get_state() == ENetPacketPeer.STATE_CONNECTED
	if transport is WebSocketMultiplayerPeer:
		var socket: WebSocketPeer = transport.get_peer(id)
		return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN
	return false
