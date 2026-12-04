extends Control
## メイン画面。GameState（ルール）と画面部品・効果音をつなぐ役割のみを持つ。
## 購入ボタンは _create_shop_buttons の一覧から作る。

## 何回クリックするごとに「たくさん」の効果音を鳴らすか（演出上の仮ルール）。
const BIG_SOUND_INTERVAL: int = 10
## フィーバー中にダイヤとひび割れゲージにかける色。
const FEVER_COLOR: Color = Color(1.0, 0.6, 0.85)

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
@onready var _crack_bar: ProgressBar = $ReservePanel/CrackBar
@onready var _crack_label: Label = $ReservePanel/CrackLabel
@onready var _player_xp_label: Label = $PlayerShop/PlayerXpLabel
@onready var _player_shop: VBoxContainer = $PlayerShop
@onready var _coin_shop: HBoxContainer = $CoinShop
@onready var _miner_label: Label = $MinerLabel
@onready var _sfx: SfxPlayer = $SfxPlayer

var _state: GameState = GameState.new()
var _click_count: int = 0
## 購入ボタンの一覧。要素は {"button": Button, "item": ShopItem, "text": Callable}。
var _shop_entries: Array[Dictionary] = []


func _ready() -> void:
	_create_shop_buttons()
	_state.coins_changed.connect(_on_coins_changed)
	_state.player_xp_changed.connect(_on_player_xp_changed)
	_state.purchases_changed.connect(_refresh_shop)
	_state.miner_activity_changed.connect(_on_miner_activity_changed)
	_state.levels.changed.connect(_refresh_level)
	_state.reserve.changed.connect(_refresh_reserve)
	_state.fever.changed.connect(_refresh_fever)
	_diamond_button.pressed.connect(_on_diamond_pressed)

	_on_coins_changed(_state.get_coins())
	_on_player_xp_changed(_state.get_player_xp())
	_refresh_level()
	_refresh_reserve()
	_refresh_fever()
	_refresh_shop()


func _process(delta: float) -> void:
	_state.tick(delta)


func _create_shop_buttons() -> void:
	_add_shop_button(_player_shop, _state.amount_upgrade, func() -> String:
		return "採掘量アップ（%d回）\n1クリックの採掘量 +%d" % [
			_state.amount_upgrade.count, roundi(Balance.AMOUNT_BONUS)])
	_add_shop_button(_player_shop, _state.efficiency_upgrade, func() -> String:
		return "効率アップ（%d回）\n埋蔵量1で %.2f コイン" % [
			_state.efficiency_upgrade.count, _state.coins_per_reserve()])
	_add_shop_button(_coin_shop, _state.xp_pack, func() -> String:
		return "経験値購入（%d回）\n必要量の%d%%を獲得" % [
			_state.xp_pack.count, roundi(Balance.XP_PACK_RATIO * 100.0)])
	_add_shop_button(_coin_shop, _state.xp_multiplier_upgrade, func() -> String:
		return "経験値倍率（%d回）\nダイヤ経験値 ×%.2f" % [
			_state.xp_multiplier_upgrade.count, _state.diamond_xp_per_reserve()])
	_add_shop_button(_coin_shop, _state.capacity_upgrade, func() -> String:
		return "貯蔵量アップ（%d回）\n最大埋蔵量 +%d" % [
			_state.capacity_upgrade.count, roundi(Balance.CAPACITY_BONUS)])
	_add_shop_button(_coin_shop, _state.regen_upgrade, func() -> String:
		return "回復量アップ（%d回）\n毎秒の回復 +%.1f" % [
			_state.regen_upgrade.count, Balance.REGEN_BONUS])
	_add_shop_button(_coin_shop, _state.auto_miner, func() -> String:
		return "自動採掘機（%d台）\n毎秒 埋蔵量%.1fを採掘" % [
			_state.auto_miner.count, Balance.MINER_RESERVE_PER_SECOND])


func _add_shop_button(parent: Container, item: ShopItem, text: Callable) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(350, 140)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(_state.try_buy.bind(item))
	parent.add_child(button)
	_shop_entries.append({"button": button, "item": item, "text": text})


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


func _on_player_xp_changed(new_player_xp: float) -> void:
	_player_xp_label.text = "マイナー経験値 %s" % NumberFormat.format(new_player_xp)
	_refresh_shop_availability()


func _on_miner_activity_changed(_active_miners: float) -> void:
	_refresh_miner_label()


func _refresh_level() -> void:
	_level_label.text = "Lv %d" % _state.levels.level
	_xp_bar.max_value = _state.levels.xp_required()
	_xp_bar.value = _state.levels.xp
	_xp_label.text = "ダイヤ経験値 %d / %d" % [
		floori(_state.levels.xp), roundi(_state.levels.xp_required())]


func _refresh_reserve() -> void:
	var reserve: MineReserve = _state.reserve
	_reserve_bar.max_value = reserve.max_amount
	_reserve_bar.value = reserve.amount
	_reserve_label.text = "埋蔵量 %d / %d（毎秒 +%.1f）" % [
		floori(reserve.amount), roundi(reserve.max_amount), reserve.regen_per_second
	]


## 通常時はひび割れの量、フィーバー中は残り時間をゲージで表示する。
func _refresh_fever() -> void:
	var fever: FeverGauge = _state.fever
	var color: Color = FEVER_COLOR if fever.is_active() else Color.WHITE
	_diamond_button.self_modulate = color
	_crack_bar.modulate = color
	if fever.is_active():
		_crack_bar.max_value = Balance.FEVER_DURATION
		_crack_bar.value = fever.time_left
		_crack_label.text = "フィーバー！ 採掘%d倍（残り %.1f秒）" % [
			roundi(Balance.FEVER_MINING_MULTIPLIER), fever.time_left]
	else:
		_crack_bar.max_value = Balance.CRACK_MAX
		_crack_bar.value = fever.crack
		_crack_label.text = "ひび割れ %d / %d" % [floori(fever.crack), roundi(Balance.CRACK_MAX)]


func _refresh_shop() -> void:
	for entry in _shop_entries:
		var item: ShopItem = entry["item"]
		var unit: String = "コイン" if item.currency == ShopItem.Currency.COINS else "経験値"
		var description: String = (entry["text"] as Callable).call()
		(entry["button"] as Button).text = "%s\n価格 %s %s" % [
			description, NumberFormat.format(item.cost()), unit]
	_refresh_shop_availability()
	_refresh_miner_label()


## 代金が足りない購入ボタンは押せなくする。
func _refresh_shop_availability() -> void:
	for entry in _shop_entries:
		(entry["button"] as Button).disabled = not _state.can_buy(entry["item"])


func _refresh_miner_label() -> void:
	var owned: int = _state.auto_miner.count
	_miner_label.visible = owned > 0
	_miner_label.text = "稼働中の採掘機 %.1f / %d台" % [_state.active_miners, owned]
