shader_type canvas_item;
// Picks one looks-only variant frame from a horizontal creature atlas.
// INSTANCE_CUSTOM.x is the frame index (set per MultiMesh instance).
uniform float frames = 1.0;

void vertex() {
	UV.x = (UV.x + INSTANCE_CUSTOM.x) / frames;
}
