extends Control
## メイン画面。GameState（ルール）と画面部品・効果音をつなぐ役割のみを持つ。

## 何回クリックするごとに「たくさん」の効果音を鳴らすか（演出上の仮ルール）。
const BIG_SOUND_INTERVAL: int = 10

## 通常クリック時の効果音。シーン（main.tscn）のインスペクタで差し替えられる。
@export var sfx_click: AudioStream
## BIG_SOUND_INTERVAL回ごとのクリック時の効果音。
@export var sfx_click_big: AudioStream

@onready var _coin_label: Label = $CoinDisplay/CoinLabel
@onready var _level_label: Label = $LevelPanel/LevelLabel
@onready var _xp_bar: ProgressBar = $LevelPanel/XpBar
@onready var _xp_label: Label = $LevelPanel/XpLabel
@onready var _diamond_button: TextureButton = $DiamondButton
@onready var _reserve_bar: ProgressBar = $ReservePanel/ReserveBar
@onready var _reserve_label: Label = $ReservePanel/ReserveLabel
@onready var _upgrade_button: Button = $Shop/UpgradeButton
@onready var _miner_button: Button = $Shop/MinerButton
@onready var _regen_button: Button = $Shop/RegenButton
@onready var _capacity_button: Button = $Shop/CapacityButton
@onready var _xp_button: Button = $Shop/XpButton
@onready var _miner_label: Label = $MinerLabel
@onready var _sfx: SfxPlayer = $SfxPlayer

var _state: GameState = GameState.new()
var _click_count: int = 0


func _ready() -> void:
	_state.coins_changed.connect(_on_coins_changed)
	_state.purchases_changed.connect(_refresh_shop)
	_state.miner_activity_changed.connect(_on_miner_activity_changed)
	_state.levels.changed.connect(_refresh_level)
	_state.reserve.changed.connect(_refresh_reserve)
	_diamond_button.pressed.connect(_on_diamond_pressed)
	_upgrade_button.pressed.connect(_state.try_buy_upgrade)
	_miner_button.pressed.connect(_state.try_buy_miner)
	_regen_button.pressed.connect(_state.try_buy_regen_upgrade)
	_capacity_button.pressed.connect(_state.try_buy_capacity_upgrade)
	_xp_button.pressed.connect(_state.try_buy_xp_upgrade)

	_on_coins_changed(_state.get_coins())
	_refresh_level()
	_refresh_reserve()
	_refresh_shop()


func _process(delta: float) -> void:
	_state.tick(delta)


func _on_diamond_pressed() -> void:
	if not _state.try_click_diamond():
		return
	_click_count += 1
	if _click_count % BIG_SOUND_INTERVAL == 0:
		_sfx.play(sfx_click_big)
	else:
		_sfx.play(sfx_click)


func _on_coins_changed(new_coins: float) -> void:
	_coin_label.text = NumberFormat.format(new_coins)
	_refresh_shop_availability()


func _on_miner_activity_changed(_active_miners: float) -> void:
	_refresh_miner_label()


func _refresh_level() -> void:
	_level_label.text = "Lv %d" % _state.levels.level
	_xp_bar.max_value = _state.levels.xp_required()
	_xp_bar.value = _state.levels.xp
	_xp_label.text = "経験値 %d / %d" % [floori(_state.levels.xp), _state.levels.xp_required()]


func _refresh_reserve() -> void:
	var reserve: MineReserve = _state.reserve
	_reserve_bar.max_value = reserve.max_amount
	_reserve_bar.value = reserve.amount
	_reserve_label.text = "埋蔵量 %d / %d（毎秒 +%.1f）" % [
		floori(reserve.amount), roundi(reserve.max_amount), reserve.regen_per_second
	]


func _refresh_shop() -> void:
	_upgrade_button.text = "採掘強化（%d回）\n1回の獲得 %d → %d\n価格 %s" % [
		_state.upgrade_count,
		_state.coins_per_mine(),
		_state.coins_per_mine() + 1,
		NumberFormat.format(_state.upgrade_cost()),
	]
	_miner_button.text = "自動採掘機（%d台）\n毎秒 埋蔵量%.1fを採掘\n価格 %s" % [
		_state.miner_count,
		Balance.MINER_RESERVE_PER_SECOND,
		NumberFormat.format(_state.miner_cost()),
	]
	_regen_button.text = "回復量アップ（%d回）\n毎秒の回復 +%.1f\n価格 %s" % [
		_state.regen_upgrade_count,
		Balance.REGEN_UPGRADE_BONUS,
		NumberFormat.format(_state.regen_upgrade_cost()),
	]
	_capacity_button.text = "貯蔵量アップ（%d回）\n最大埋蔵量 +%d\n価格 %s" % [
		_state.capacity_upgrade_count,
		roundi(Balance.CAPACITY_UPGRADE_BONUS),
		NumberFormat.format(_state.capacity_upgrade_cost()),
	]
	_xp_button.text = "経験値アップ（%d回）\n獲得経験値 %.2f → %.2f\n価格 %s" % [
		_state.xp_upgrade_count,
		_state.xp_per_mine(),
		Balance.xp_per_reserve(_state.xp_upgrade_count + 1),
		NumberFormat.format(_state.xp_upgrade_cost()),
	]
	_refresh_shop_availability()
	_refresh_miner_label()


## コインが足りない購入ボタンは押せなくする。
func _refresh_shop_availability() -> void:
	_upgrade_button.disabled = _state.get_coins() < _state.upgrade_cost()
	_miner_button.disabled = _state.get_coins() < _state.miner_cost()
	_regen_button.disabled = _state.get_coins() < _state.regen_upgrade_cost()
	_capacity_button.disabled = _state.get_coins() < _state.capacity_upgrade_cost()
	_xp_button.disabled = _state.get_coins() < _state.xp_upgrade_cost()


func _refresh_miner_label() -> void:
	_miner_label.visible = _state.miner_count > 0
	_miner_label.text = "稼働中の採掘機 %.1f / %d台" % [_state.active_miners, _state.miner_count]
