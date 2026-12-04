class_name FeverGauge
extends RefCounted
## ひび割れゲージとフィーバータイム。
##
## 掘った量だけゲージがたまり、満タンになるとゲージを空にしてフィーバーが始まる。
## フィーバー中はたまらない。

## ゲージ量かフィーバーの残り時間が変化したときに発行される。
signal changed

var crack: float = 0.0
var time_left: float = 0.0  # フィーバーの残り秒数。0なら通常状態。


func is_active() -> bool:
	return time_left > 0.0


## 掘る量にかける倍率。
func mining_multiplier() -> float:
	return Balance.FEVER_MINING_MULTIPLIER if is_active() else 1.0


## 掘った埋蔵量をゲージに加える。
func add_crack(mined: float) -> void:
	if mined <= 0.0 or is_active():
		return
	crack += mined
	if crack >= Balance.CRACK_MAX - Balance.EPSILON:
		crack = 0.0
		time_left = Balance.FEVER_DURATION
	changed.emit()


## delta秒ぶんフィーバーの時間を進める。
func tick(delta: float) -> void:
	if not is_active():
		return
	time_left = maxf(time_left - delta, 0.0)
	changed.emit()
