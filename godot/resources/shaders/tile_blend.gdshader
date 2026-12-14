shader_type canvas_item;
// Biome colour fade (Draft 47): a tile from one biome's atlas mixed with the
// same tile in a neighbouring biome's atlas. Every biome atlas has the same
// layout (HulkTiles), so the UV is the same in both.
uniform sampler2D other_atlas : filter_nearest;
uniform float amount = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 other = texture(other_atlas, UV);
	COLOR = vec4(mix(base.rgb, other.rgb, amount), base.a) * vec4(COLOR.rgb, 1.0);
}
