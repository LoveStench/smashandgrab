shader_type canvas_item;
// A line round the one person in the mess hall that the mouse is on (Draft 94).
// The texture is mess_who.png: a flat shade for each person, 0 for nobody.

uniform float who = 0.0;
uniform vec4 line : source_color = vec4(1.0, 0.84, 0.04, 1.0);

bool is_them(sampler2D tex, vec2 uv) {
	return abs(texture(tex, uv).r - who) < 0.04;
}

void fragment() {
	bool near = false;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			near = near || is_them(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE);
		}
	}
	COLOR = (who > 0.0 && near && !is_them(TEXTURE, UV)) ? line : vec4(0.0);
}
