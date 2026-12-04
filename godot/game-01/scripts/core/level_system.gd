class_name LevelSystem
extends RefCounted
## レベルと経験値を管理する。必要経験値の式は Balance にある。

## 経験値かレベルが変化したときに発行される。
signal changed

var level: int = 1
var xp: int = 0


func xp_required() -> int:
	return Balance.xp_required(level)


## 経験値を加える。余った分は次のレベルに持ち越し、一度に複数レベル上がることもある。
func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	while xp >= xp_required():
		xp -= xp_required()
		level += 1
	changed.emit()
