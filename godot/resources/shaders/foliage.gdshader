shader_type canvas_item;
// The Biodome's tall plants (Draft 110). One MultiMesh instance a tile;
// INSTANCE_CUSTOM is x the cell on the sheet (below 0: cut, not drawn), y where
// in its sway it starts (0-1), z how hard it shakes (0-1). `parted` is
// FoliageMask: bright round whatever is awake, where the plants open; where it
// fades they lean away.
uniform sampler2D parted : filter_linear, repeat_disable;
uniform vec2 mask_corner;
uniform vec2 mask_area;
uniform vec2 sheet = vec2(288.0, 96.0);
uniform vec2 cell = vec2(48.0, 64.0);
uniform float clock = 0.0;
uniform float push = 6.0;

const float PARTS_AT = 0.45;
const float RIM = 0.09;
// Darker than they are painted, so creatures and shots stand out on them.
const vec3 DIM = vec3(0.74, 0.78, 0.8);

varying vec2 world;
varying vec2 in_cell;
varying flat float column;

void vertex() {
	in_cell = UV * cell;
	column = INSTANCE_CUSTOM.x;
	float top = 1.0 - UV.y;
	float sway = sin((clock * 0.35 + INSTANCE_CUSTOM.y) * TAU) * 1.2;
	float shake = sin(clock * 46.0) * 3.0 * INSTANCE_CUSTOM.z;
	VERTEX.x += (sway + shake) * top;
	if (column < 0.0) {
		VERTEX = vec2(0.0);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float bright(vec2 at) {
	return texture(parted, (at - mask_corner) / mask_area).r;
}

void fragment() {
	vec2 here = floor(world) + 0.5;
	float lit = bright(here);
	vec2 uphill = vec2(
		bright(here + vec2(4.0, 0.0)) - bright(here - vec2(4.0, 0.0)),
		bright(here + vec2(0.0, 4.0)) - bright(here - vec2(0.0, 4.0))
	);
	vec2 lean = length(uphill) > 0.001 ? normalize(uphill) : vec2(0.0);
	vec2 from = in_cell + lean * push * smoothstep(0.05, PARTS_AT, lit);
	vec2 inside = step(vec2(0.0), from) * step(from, cell - 0.01);
	vec4 leaf = texture(TEXTURE, (from + vec2(column * cell.x, 0.0)) / sheet);
	float shade = lit > PARTS_AT - RIM ? 0.55 : 1.0;
	float open = lit > PARTS_AT ? 0.0 : 1.0;
	COLOR = vec4(leaf.rgb * DIM * shade, leaf.a * inside.x * inside.y * open);
}
