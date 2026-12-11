shader_type canvas_item;
// Low-health warning (Draft 29): greys the game under the HUD by `amount`
// and darkens the edges a touch. One full-screen pass, only while visible.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	vec2 d = SCREEN_UV - vec2(0.5);
	float edge = smoothstep(0.25, 0.75, length(d) * 1.4);
	vec3 col = mix(c, vec3(grey), amount) * (1.0 - edge * amount * 0.5);
	COLOR = vec4(col, 1.0);
}
