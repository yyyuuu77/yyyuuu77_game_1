class_name SfxPlayer
extends Node
## 効果音を複数同時に再生するための再生プール。
##
## 使い方: `play(stream)` を呼ぶだけでよい。連打しても前の音を切らずに重ねて再生する。
## 同時再生数は POOL_SIZE。上限を超えた場合は最も古い再生を止めて再利用する。

const POOL_SIZE: int = 8

var _players: Array[AudioStreamPlayer] = []
var _next_steal_index: int = 0


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## 効果音を1回再生する。streamがnullなら何もしない。
func play(stream: AudioStream) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _find_free_player()
	player.stream = stream
	player.play()


func _find_free_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	# 空きがなければ、古い順に奪う。
	var stolen: AudioStreamPlayer = _players[_next_steal_index]
	_next_steal_index = (_next_steal_index + 1) % POOL_SIZE
	return stolen
