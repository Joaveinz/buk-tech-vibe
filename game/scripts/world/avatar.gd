extends Node2D
## One player as seen on screen: body, hat, name, chat bubble, emote and the raised hand.
## For other players the position glides towards the latest server snapshot.

var peer := 0
var display_name := ""
var color := 0
var hat := ""
var finished := false
var hand := false
var mentor := false
var is_me := false
var target := Vector2.ZERO
var effect := ""          # the obstacle this player is crossing with the skill ("" = none)
var moving := false
var facing := 1
var _t := 0.0
var _say := ""
var _say_left := 0.0
var _emote := -1
var _emote_left := 0.0
var _since_draw := 0.0


func _ready() -> void:
	_t = randf() * 10.0


func say(text: String) -> void:
	_say = text
	_say_left = 5.0


func do_emote(index: int) -> void:
	_emote = index
	_emote_left = 2.5


func _process(delta: float) -> void:
	_t += delta
	if not is_me:
		var d := target - position
		moving = d.length() > 2.0
		position += d * minf(1.0, delta * 12.0)
		if absf(d.x) > 1.0:
			facing = 1 if d.x > 0 else -1
	_say_left = maxf(0.0, _say_left - delta)
	_emote_left = maxf(0.0, _emote_left - delta)
	# Moving a node is cheap, rebuilding its shapes is not: others animate at 12 frames a second.
	_since_draw += delta
	if (is_me or _since_draw >= 1.0 / 12.0) and Art.in_view(self, Rect2(-180, -340, 360, 400)):
		_since_draw = 0.0
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if effect != "":
		Art.skill_effect(self, effect, _t, "under")
	Art.player(self, color, "crown" if (finished and hat == "") else hat, _t, moving, facing)
	if effect != "":
		Art.skill_effect(self, effect, _t, "over")
	if finished:
		Art.star(self, Vector2(-26, -52), 7, Color("ffe14d"))
	# Name tag with a dark outline so it reads on any ground.
	var shown := display_name + (" (mentor)" if mentor else "")
	var w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x
	var col := Color("ffe14d") if is_me else Color.WHITE
	draw_string_outline(font, Vector2(-w / 2.0, 16), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Art.OUTLINE)
	draw_string(font, Vector2(-w / 2.0, 16), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
	var top := -82.0
	if hand:
		# raised hand: a mitten on a stick above the head
		draw_line(Vector2(18, -40), Vector2(18, -66), Art.OUTLINE, 6.0)
		draw_line(Vector2(18, -40), Vector2(18, -66), Art.SKIN, 3.0)
		Art.blob(self, Vector2(18, -72), 8, 9, Art.SKIN, 2.5)
		top = -96.0
	if _emote_left > 0.0:
		Art.emote(self, _emote, Vector2(0, top - 4.0 + sin(_t * 6.0)))
		top -= 34.0
	if _say_left > 0.0:
		_bubble(font, Vector2(0, top - 4.0))


func _bubble(font: Font, at: Vector2) -> void:
	var max_w := 230.0
	var size := font.get_multiline_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, max_w, 16)
	var rect := Rect2(at.x - size.x / 2.0 - 8, at.y - size.y - 14, size.x + 16, size.y + 12)
	draw_rect(rect.grow(2), Art.OUTLINE)
	draw_rect(rect, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(at.x - 6, rect.end.y), Vector2(at.x + 6, rect.end.y), Vector2(at.x, rect.end.y + 8)]), Color.WHITE)
	draw_multiline_string(font, rect.position + Vector2(8, 20), _say, HORIZONTAL_ALIGNMENT_LEFT, max_w, 16, -1, Art.OUTLINE)
