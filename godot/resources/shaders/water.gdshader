shader_type canvas_item;
// The Biodome's water (Draft 110): dark, with slow bands of light that move in
// whole pixels. `clock` is game time, so it stops on pause.
uniform vec3 deep : source_color = vec3(0.035, 0.11, 0.13);
uniform vec3 shallow : source_color = vec3(0.06, 0.2, 0.2);
uniform vec3 glint : source_color = vec3(0.3, 0.62, 0.55);
uniform float clock = 0.0;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 at = floor(world / 2.0) * 2.0;
	float wave = sin(at.x * 0.055 + clock * 0.7) + sin(at.y * 0.11 - clock * 0.5 + at.x * 0.03);
	wave += sin((at.x + at.y) * 0.035 + clock * 0.3);
	vec3 colour = mix(deep, shallow, step(0.6, wave));
	colour = mix(colour, glint, step(2.35, wave) * 0.55);
	COLOR = vec4(colour, 1.0);
}
