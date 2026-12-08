shader_type canvas_item;
// Flying gore droplet: the instance colour inside, a dark rim at the edge.
uniform vec4 rim_colour : source_color = vec4(0.03, 0.165, 0.14, 1.0);
uniform float rim_width = 0.16;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	if (distance(UV, vec2(0.5)) > 0.5 - rim_width) {
		base.rgb = rim_colour.rgb;
	}
	COLOR = base;
}
