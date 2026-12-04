# game_1（インクリメントゲーム）

ダイヤをクリックしてコインを稼ぐ、2Dインクリメントゲーム。Godot 4 / GDScript。PC（Windows）のみ、配布予定なし。

## 開発環境
- Godot 4.7.2 stable（mono版。ただしコードはGDScriptのみ）
- レンダラー: Forward Plus / 基準解像度: 1920x1080
- プロジェクトの場所: `godot/game-01`（Godotで `project.godot` を開く）

## 実行方法
Godotで `godot/game-01/project.godot` を開き、F5で実行する。

## テスト
Godotの実行ファイルを使い、リポジトリ直下で次を実行する（失敗0件ならOK）。

```
Godot --headless --path godot/game-01 --script res://tests/test_game_state.gd
```

## ゲームのルール
- クリックは埋蔵量を1消費し、コイン（1 + 強化回数）と経験値1を得る。
- 次のレベルまでの経験値は `ceil(10 × 1.15^(Lv-1))`。
- 埋蔵量は最大 `50 + 10×(Lv-1)`、毎秒 `1 + 0.1×(Lv-1)` 回復。
- 採掘強化の価格は `ceil(10 × 1.5^回数)`。
- 自動採掘機の価格は `ceil(100 × 1.15^台数)`。毎秒埋蔵量1を掘り、最大値の50%を超える分だけを使う。経験値は増えない。
- セーブ機能は未実装。

## フォルダ構成（`godot/game-01` 内）
- `scripts/core/` ゲームのルール・状態。画面や音に依存しない。
  - `balance.gd` 調整値と成長曲線の式。バランス調整はここ。
  - `level_system.gd` レベルと経験値。
  - `mine_reserve.gd` 埋蔵量の消費と回復。
  - `game_state.gd` コイン、クリック、購入、自動採掘。変化はシグナルで通知する。
  - `number_format.gd` 数値の表示形式。大きな数の扱いはここに集約する。
- `scripts/ui/` 画面とルールをつなぐ処理。
  - `main.gd` メイン画面。クリックで効果音（通常 / 10回ごとに「たくさん」）を鳴らす。
  - `sfx_player.gd` 効果音を複数同時に再生するプール（最大8音）。
- `tests/` coreのルールのテスト。
- `scenes/` シーン（`main.tscn` が起動シーン）。
- `assets/` 画像・音声などの素材。
  - `images/` diamond.png、coin.png
  - `audio/se/` coin_few.mp3（通常クリック）、coin_many.mp3（10回ごと）
  - 素材の原本は、リポジトリ直下の `素材/` フォルダにある。

## 設計方針
- ルール（core）と表示（ui）を分離する。表示側はシグナルを購読して更新する。
- 機能追加の例: 施設購入はcoreにクラスを追加し、uiにボタンを追加する。
- アニメーション（Skeleton2D / AnimationPlayer）や音声は、素材ができ次第uiに追加する。
- GDScriptは型指定を付けて書き、コメントを残す（人間が引き継ぐ前提）。
