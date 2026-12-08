shader_type canvas_item;
// Settled gore canvas: every transparent pixel next to blood becomes the rim
// colour, so the whole pool (and any gibs) gets a one-pixel dark edge that
// reads on light and dark floors alike.
uniform vec4 rim_colour : source_color = vec4(0.03, 0.165, 0.14, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float n = max(
			max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		c = n >= 0.5 ? rim_colour : vec4(0.0);
	}
	COLOR = c;
}
