// Sharp-bilinear upscale for pixel art at fractional scales.
// Each source texel is drawn as a flat block; only the one-screen-pixel seam
// between texels is blended. At whole-number scales this equals nearest-neighbour.
// Needs the drawing node's texture_filter set to Linear.
shader_type canvas_item;

uniform vec2 source_size = vec2(960.0, 540.0);
uniform float scale = 1.0;

void fragment() {
	vec2 texel = UV * source_size;
	vec2 texel_floor = floor(texel);
	vec2 offset = fract(texel) - 0.5;
	float flat_half = 0.5 - 0.5 / max(scale, 1.0);
	vec2 blend = (offset - clamp(offset, -flat_half, flat_half)) * max(scale, 1.0) + 0.5;
	COLOR = texture(TEXTURE, (texel_floor + blend) / source_size);
}
