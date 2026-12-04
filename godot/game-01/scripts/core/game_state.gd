class_name GameState
extends RefCounted
## ゲームのルールと状態を持つクラス（画面・音・アニメーションには依存しない）。
##
## 設計方針:
## - 表示側（scripts/ui）はこのクラスのシグナルを購読して画面を更新する。
## - ルールの追加（施設購入、自動生産など）はこのクラスか、新しいcoreクラスで行う。
## - 画面に関する処理（Label、Node等）をここに書かない。

## コイン残高が変化したときに発行される。
signal coins_changed(new_coins: float)

## ダイヤ1回クリックで得られるコイン数。強化要素を作る際はここを変更する。
var coins_per_click: float = 1.0

var _coins: float = 0.0


## 現在のコイン残高を返す。
func get_coins() -> float:
	return _coins


## コインを加算する。負の値は受け付けない（消費は別メソッドで追加すること）。
func add_coins(amount: float) -> void:
	if amount <= 0.0:
		return
	_coins += amount
	coins_changed.emit(_coins)


## ダイヤがクリックされたときの処理。
func on_diamond_clicked() -> void:
	add_coins(coins_per_click)
