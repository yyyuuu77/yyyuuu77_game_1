class_name NumberFormat
extends RefCounted
## 数値を表示用の文字列に変換する。
##
## 大きな数の表現はここに集約する。将来、桁あふれ対策（独自の大きな数クラス等）を
## 導入する際は、このクラスと GameState の数値型のみを変更すればよい。

const SCIENTIFIC_THRESHOLD: float = 1.0e9


## 例: 1234 -> "1,234" / 2.5e12 -> "2.50e+12"
static func format(value: float) -> String:
	if value >= SCIENTIFIC_THRESHOLD:
		return "%.2e" % value
	var text: String = str(int(value))
	var result: String = ""
	var count: int = 0
	for i in range(text.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = text[i] + result
		count += 1
	return result
