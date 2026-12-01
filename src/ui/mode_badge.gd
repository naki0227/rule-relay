class_name ModeBadge
extends Control
## ホットバーの右に置く、いまの発動方式と届き方の小さな印（記号と、切り替えるキー。切り替えた直後だけ名前を出す）。
## キーを出すのは、方式の切り替えが円形メニュー（中ボタン）でしか見つからず、トラックパッドでは変えられなかったため。

const KEY_SIZE := 17

var mode: TriggerMode.Kind = TriggerMode.Kind.SINGLE_SHOT
var throw_mode: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(124, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(new_mode: TriggerMode.Kind, new_throw: bool) -> void:
	mode = new_mode
	throw_mode = new_throw
	queue_redraw()


func _draw() -> void:
	var box := UiTheme.pill_box(Color(UiTheme.CREAM, 0.92), UiTheme.EDGE)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var left := Vector2(size.x * 0.28, size.y * 0.42)
	var right := Vector2(size.x * 0.72, size.y * 0.42)
	UiGlyphs.draw_mode(self, left, 26.0, mode, UiTheme.INK)
	UiGlyphs.draw_reach(self, right, 26.0, throw_mode, UiTheme.INK)
	_draw_key(Vector2(size.x * 0.28, size.y - 6), InputMode.key(&"cycle_mode"))
	_draw_key(Vector2(size.x * 0.72, size.y - 6), InputMode.key(&"toggle_reach"))
	draw_line(
		Vector2(size.x * 0.5, 16), Vector2(size.x * 0.5, size.y - 16), UiTheme.EDGE, UiTheme.LINE
	)


## 記号の下に、切り替えるキーの名前を小さく出す（割り当てを変えたら、その名前）。
func _draw_key(bottom_center: Vector2, text: String) -> void:
	if text == "":
		return
	var font := UiTheme.font(600)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_SIZE).x
	draw_string(
		font,
		Vector2(bottom_center.x - width * 0.5, bottom_center.y),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		KEY_SIZE,
		UiTheme.INK
	)
