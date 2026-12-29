shader_type canvas_item;

// Shadows of the clouds sliding over the ground, in 2 px steps so they look
// drawn with the same pixels as the rest

uniform vec4 shade : source_color = vec4(0.80, 0.76, 0.86, 1.0);
uniform float wind = 14.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world / 2.0) * 2.0;
	p.x -= TIME * wind;
	// Slanted, like the light
	p.x += p.y * 0.6;
	float cloud = sin(p.x * 0.011) + 0.6 * sin(p.x * 0.027 + 1.7);
	// A checkered edge instead of a soft one, as the console would do it
	vec2 cell = floor(world / 2.0);
	float dither = mod(cell.x + cell.y, 2.0) * 0.08;
	if (cloud > 0.75 + dither) {
		COLOR.rgb *= shade.rgb;
	}
}
