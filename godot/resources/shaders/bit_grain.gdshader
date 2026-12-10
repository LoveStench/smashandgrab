shader_type canvas_item;
// Bit pixels (BitGrainView): each instance is one bit (or a nugget), at the
// pastel saturation of prismatic items. With cycle_seconds above 0 every bit
// starts at its own random point of the wheel (its hue INSTANCE_CUSTOM.x plus
// its random phase INSTANCE_CUSTOM.y, both seeded) and cycles the wheel once
// every cycle_seconds, out of step with the others; with 0 it keeps its hue. If twinkle_seconds
// is above 0, once every twinkle_period seconds a pixel flashes white
// (INSTANCE_CUSTOM.y is its phase). Done here so the CPU never rewrites a
// resting pixel. Made in-house (art bible fx_bit_grains).
uniform float saturation = 0.55;
uniform float cycle_seconds = 3.0;
uniform float twinkle_period = 6.0;
uniform float twinkle_seconds = 0.1;

varying vec3 tint;

vec3 hsv_to_rgb(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

void vertex() {
	float hue = INSTANCE_CUSTOM.x;
	if (cycle_seconds > 0.0) {
		hue = fract(hue + INSTANCE_CUSTOM.y + TIME / cycle_seconds);
	}
	tint = hsv_to_rgb(hue, saturation, 1.0);
	float cycle = fract(TIME / twinkle_period + INSTANCE_CUSTOM.y);
	if (cycle * twinkle_period < twinkle_seconds) {
		tint = vec3(1.0);
	}
}

void fragment() {
	COLOR = vec4(tint, COLOR.a);
}
