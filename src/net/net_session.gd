class_name NetSession
extends Node
## オンライン協力の部屋（ホスト権威。docs/adr/0006）。
## - ホスト: 依頼を PartyCommand で検証して台帳へ適用し、世代番号つきで台帳の状態を全員へ配る
## - 参加者: 依頼を送るだけ。台帳はホストから届いた状態で置き換える（自分では変えない）
## 通信の下回り（MultiplayerPeer）は外から渡す。開発・CI・提出版は ENet、Steam 版は Steam の P2P。
## 同じ依頼の再送（同じ seq）は一度しか適用しない。古い世代の状態は捨てる。

signal joined(player_id: int)
## ホスト: 参加者が入った（再接続も含む）。
signal player_joined(player_id: int)
## ホスト: 参加者の通信が切れた（明示的な退出とは別）。
signal player_disconnected(player_id: int)
signal join_refused
signal state_changed(generation: int)
signal result_received(seq: int, result: Dictionary)

## 新旧で別の地形・entity順を同じ部屋に持ち込まない。旧版は引数なし（0）で拒否。
const PROTOCOL := 8  # 7 = 体の使い方（登る・泳ぐなど）を配る版、8 = 立体迷路と採石場の協力配置、水に浮く高さを変えた版

var ledger: RuleLedger
## 自分のプレイヤー ID（参加前は -1）。
var player_id: int = -1
## 最後に確定した（受け取った）状態の世代。
var generation: int = 0

var _roster: PartyRoster
var _next_seq: int = 1
## ホストが覚えておく「プレイヤーごとに最後に処理した seq とその結果」（再送対策）。
var _last_seq: Dictionary[int, int] = {}
var _last_result: Dictionary[int, Dictionary] = {}
var _session_key: String = ""


func is_host() -> bool:
	return _roster != null


## 部屋を作る。台帳はホストが正本として持つ。
## ホスト移譲で引き継ぐときは、自分のプレイヤー ID・前のホストの対応表（鍵のハッシュ）・世代を渡す。
func host(
	peer: MultiplayerPeer,
	host_ledger: RuleLedger,
	session_key: String,
	host_player_id: int = RuleLedger.PLAYER_ID,
	hashes: Dictionary = {},
	from_generation: int = 0
) -> void:
	ledger = host_ledger
	_roster = PartyRoster.new()
	_roster.add_host(session_key, 1, host_player_id)
	_roster.seed(hashes)
	player_id = host_player_id
	generation = maxi(generation, from_generation)
	_last_seq.clear()
	_last_result.clear()
	multiplayer.multiplayer_peer = peer
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	joined.emit(player_id)


## 部屋に入る。接続できたら session_key を名乗って参加を頼む。
## into_ledger を渡すと、ホストから届いた状態をその台帳に入れる（画面と同じ台帳を使うため）。
func join(peer: MultiplayerPeer, session_key: String, into_ledger: RuleLedger = null) -> void:
	ledger = into_ledger if into_ledger != null else RuleLedger.new()
	_session_key = session_key
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	_roster = null


## 依頼を出す。ホストならその場で適用する。seq を返す（結果は result_received で届く）。
func send(command: Dictionary) -> int:
	var seq := _next_seq
	_next_seq += 1
	if is_host():
		_handle(player_id, seq, command)
	else:
		_request.rpc_id(1, seq, command)
	return seq


## 同じ seq で送り直す（通信の再送をまねる。テスト・再接続用）。
func resend(seq: int, command: Dictionary) -> void:
	if is_host():
		_handle(player_id, seq, command)
	else:
		_request.rpc_id(1, seq, command)


## ホストが台帳を直接変えたあと（ステージの初期配置など）に、全員へ配る。
func publish() -> void:
	assert(is_host(), "only the host publishes")
	generation += 1
	_broadcast()


## ホスト: 新しいホストへ渡す対応表（鍵のハッシュ → プレイヤー ID）。
func public_roster() -> Dictionary:
	return _roster.public_hashes() if is_host() else {}


## ホスト: 参加者ごとの IP アドレス（ホスト移譲で新しいホストへつなぎ直すため）。ENet のときだけ分かる。
func peer_addresses() -> Dictionary:
	var result := {}
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if not is_host() or enet == null:
		return result
	for peer in multiplayer.get_peers():
		var packet_peer := enet.get_peer(peer)
		if packet_peer != null and _roster.player_of_peer(peer) != -1:
			result[_roster.player_of_peer(peer)] = packet_peer.get_remote_address()
	return result


## ホスト: peer に対応するプレイヤー ID（知らなければ -1）。
func player_of_peer(peer: int) -> int:
	return _roster.player_of_peer(peer) if is_host() else -1


## ホスト: プレイヤーに対応する peer（つながっていなければ -1）。
func peer_of_player(target: int) -> int:
	if not is_host():
		return -1
	for peer in multiplayer.get_peers():
		if _roster.player_of_peer(peer) == target:
			return peer
	return -1


func close() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null


# --- 通信 --------------------------------------------------------------------


func _on_connected() -> void:
	_request_join.rpc_id(1, _session_key, PROTOCOL)


@rpc("any_peer", "call_remote", "reliable")
func _request_join(session_key: String, protocol: int = 0) -> void:
	if not is_host():
		return
	var peer := multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL:
		_refuse.rpc_id(peer)
		return
	var id := _roster.join(ledger, session_key, peer)
	if id == -1:
		_refuse.rpc_id(peer)
		return
	player_joined.emit(id)
	generation += 1
	_welcome.rpc_id(peer, id, PROTOCOL)
	_broadcast()


@rpc("authority", "call_remote", "reliable")
func _welcome(assigned_id: int, protocol: int = 0) -> void:
	if protocol != PROTOCOL:
		join_refused.emit()
		return
	player_id = assigned_id
	joined.emit(player_id)


@rpc("authority", "call_remote", "reliable")
func _refuse() -> void:
	join_refused.emit()


@rpc("any_peer", "call_remote", "reliable")
func _request(seq: int, command: Dictionary) -> void:
	if not is_host():
		return
	var peer := multiplayer.get_remote_sender_id()
	var sender := _roster.player_of_peer(peer)
	if sender == -1:
		return
	_handle(sender, seq, command)


@rpc("authority", "call_remote", "reliable")
func _result(seq: int, result: Dictionary) -> void:
	result_received.emit(seq, result)


@rpc("authority", "call_remote", "reliable")
func _state(state_generation: int, snapshot: Dictionary) -> void:
	if state_generation <= generation:
		return
	generation = state_generation
	ledger.restore(snapshot)
	state_changed.emit(generation)


func _handle(sender: int, seq: int, command: Dictionary) -> void:
	var result: Dictionary
	if seq <= int(_last_seq.get(sender, 0)):
		# 再送: 二度は適用しない。同じ seq なら前の結果を返し直す
		result = _last_result.get(sender, {}) if seq == _last_seq.get(sender, 0) else {}
		if result.is_empty():
			return
	else:
		result = PartyCommand.apply(ledger, sender, command)
		_last_seq[sender] = seq
		_last_result[sender] = result
		if result["result"] == PartyCommand.Result.OK:
			generation += 1
			_broadcast()
	_reply(sender, seq, result)


func _reply(sender: int, seq: int, result: Dictionary) -> void:
	if sender == player_id:
		result_received.emit(seq, result)
		return
	for peer in multiplayer.get_peers():
		if _roster.player_of_peer(peer) == sender:
			_result.rpc_id(peer, seq, result)


func _broadcast() -> void:
	state_changed.emit(generation)
	var peer := multiplayer.multiplayer_peer
	if peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_state.rpc(generation, ledger.snapshot())


func _on_peer_disconnected(peer: int) -> void:
	if is_host():
		var gone := _roster.player_of_peer(peer)
		_roster.disconnect_peer(peer)
		if gone != -1:
			player_disconnected.emit(gone)
