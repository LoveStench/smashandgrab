shader_type canvas_item;
// Biome colour fade (Draft 47): a tile from one biome's atlas mixed with the
// same tile in a neighbouring biome's atlas. Every biome atlas has the same
// layout (HulkTiles), so the UV is the same in both.
uniform sampler2D other_atlas : filter_nearest;
uniform float amount = 0.0;

// COLOR in fragment() already holds the tile's own colour, so the layer's
// tint is taken before that.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 other = texture(other_atlas, UV);
	COLOR = vec4(mix(base.rgb, other.rgb, amount), base.a) * tint;
}
