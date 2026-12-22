class_name TriggerMode
extends RefCounted
## 発動方式の保存・通信の値。SIGNAL の番号は既存の仕掛けとセーブのために保持する。

enum Kind { NONE, SINGLE_SHOT, REPEAT, SIGNAL }


static func label(kind: Kind) -> String:
	match kind:
		Kind.SINGLE_SHOT:
			return "単発"
		Kind.REPEAT:
			return "繰り返し"
		Kind.SIGNAL:
			return "信号"
	return "-"


## プレイヤーが新しく貸すときに選べる方式。信号はレベルに最初から置かれた仕掛け用。
static func is_player_selectable(kind: Kind) -> bool:
	return kind == Kind.SINGLE_SHOT or kind == Kind.REPEAT


## 古いセーブや非付与の操作に含まれている選択は、単発に戻す。設置済みトークンの方式は変更しない。
static func player_selection(value: Variant) -> Kind:
	if typeof(value) == TYPE_INT and int(value) == Kind.REPEAT:
		return Kind.REPEAT
	return Kind.SINGLE_SHOT
