shader_type canvas_item;
// What is behind this, smeared away from `centre` (the launch, Draft 91): the
// view of something you rush at. `amount` is how far, as a share of the way in.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre = vec2(0.5, 0.5);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

const int STEPS = 20;

void fragment() {
	vec2 way = SCREEN_UV - centre;
	// Each pixel starts a little further in than its neighbours, or the steps show.
	float start = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		sum += texture(screen, centre + way * (1.0 - amount * (float(i) + start) / float(STEPS))).rgb;
	}
	COLOR = vec4(sum / float(STEPS), 1.0);
}
