shader_type canvas_item;
// Ground loot icons: one frame of the horizontal icon atlas per instance
// (INSTANCE_CUSTOM.x), bobbing gently when INSTANCE_CUSTOM.y is 1 (items at
// rest; bits and pulled pieces do not bob). INSTANCE_CUSTOM.z is the phase.
uniform float frames = 1.0;
uniform float bob_pixels = 1.0;
uniform float bob_hz = 1.2;

void vertex() {
	UV.x = (UV.x + INSTANCE_CUSTOM.x) / frames;
	VERTEX.y += round(sin((TIME + INSTANCE_CUSTOM.z) * 6.2831853 * bob_hz) * bob_pixels) * INSTANCE_CUSTOM.y;
}
