shader_type canvas_item;
// Shows one frame of a creature atlas: looks-only variants left to right, the
// movement loop top to bottom. Per MultiMesh instance, INSTANCE_CUSTOM is
// x the variant, y where in the loop it starts (0-1), z how fast it plays
// (0 = still, for sleepers). `clock` is game time, so the loop stops on pause.
uniform float variants = 1.0;
uniform float rows = 1.0;
uniform float fps = 8.0;
uniform float clock = 0.0;

void vertex() {
	float step_now = clock * fps * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.y * rows;
	float row = floor(mod(step_now, rows));
	UV = (UV + vec2(INSTANCE_CUSTOM.x, row)) / vec2(variants, rows);
}
