extends Control
## メイン画面。GameState（ルール）と画面部品・効果音をつなぐ役割のみを持つ。

## 何回クリックするごとに「たくさん」の効果音を鳴らすか（演出上の仮ルール）。
const BIG_SOUND_INTERVAL: int = 10

## 通常クリック時の効果音。シーン（main.tscn）のインスペクタで差し替えられる。
@export var sfx_click: AudioStream
## BIG_SOUND_INTERVAL回ごとのクリック時の効果音。
@export var sfx_click_big: AudioStream

@onready var _coin_label: Label = $CoinDisplay/CoinLabel
@onready var _diamond_button: TextureButton = $DiamondButton
@onready var _sfx: SfxPlayer = $SfxPlayer

var _state: GameState = GameState.new()
var _click_count: int = 0


func _ready() -> void:
	_state.coins_changed.connect(_on_coins_changed)
	_diamond_button.pressed.connect(_on_diamond_pressed)
	_on_coins_changed(_state.get_coins())


func _on_diamond_pressed() -> void:
	_state.on_diamond_clicked()
	_click_count += 1
	if _click_count % BIG_SOUND_INTERVAL == 0:
		_sfx.play(sfx_click_big)
	else:
		_sfx.play(sfx_click)


func _on_coins_changed(new_coins: float) -> void:
	_coin_label.text = NumberFormat.format(new_coins)
