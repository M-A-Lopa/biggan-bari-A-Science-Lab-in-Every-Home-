shader_type canvas_item;
// Plants sway in the breeze: the top moves, the root stays. droop folds the leaves after a touch.
uniform float strength = 5.0;
uniform float speed = 1.5;
uniform float phase = 0.0;
uniform float droop : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float top = 1.0 - UV.y;
	VERTEX.x += sin(TIME * speed + phase) * strength * top * top / max(length(MODEL_MATRIX[0].xy), 0.001);
	VERTEX.y += droop * top * 0.42 / TEXTURE_PIXEL_SIZE.y;
	VERTEX.x *= 1.0 + droop * top * 0.18;
}
