shader_type canvas_item;
// Splat stamps on the gore canvas: blood lands on floors and on the front of
// walls, never on the tops of walls or out in space. One texel of the mask is
// one tile; the canvas is exactly the size of the level.
uniform sampler2D floor_mask : filter_nearest, repeat_disable;

void fragment() {
	if (texture(floor_mask, SCREEN_UV).r < 0.5) {
		discard;
	}
}
