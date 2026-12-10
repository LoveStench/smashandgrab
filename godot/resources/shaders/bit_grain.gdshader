shader_type canvas_item;
// Bit pixels (BitGrainView): each instance is one pixel (or a 2x2 nugget)
// in a fixed hue of the prismatic wheel, INSTANCE_CUSTOM.x (0-1), at the
// pastel saturation of prismatic items. Once every twinkle_period seconds a
// pixel flashes white for twinkle_seconds, out of step with the others
// (INSTANCE_CUSTOM.y is its phase). Done here so the CPU never rewrites a
// resting pixel. Made in-house (art bible fx_bit_grains).
uniform float saturation = 0.55;
uniform float twinkle_period = 6.0;
uniform float twinkle_seconds = 0.1;

varying vec3 tint;

vec3 hsv_to_rgb(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

void vertex() {
	tint = hsv_to_rgb(INSTANCE_CUSTOM.x, saturation, 1.0);
	float cycle = fract(TIME / twinkle_period + INSTANCE_CUSTOM.y);
	if (cycle * twinkle_period < twinkle_seconds) {
		tint = vec3(1.0);
	}
}

void fragment() {
	COLOR = vec4(tint, COLOR.a);
}
