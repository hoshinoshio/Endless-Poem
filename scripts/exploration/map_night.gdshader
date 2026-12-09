shader_type canvas_item;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
varying vec2 sky_world;

void vertex() {
	sky_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float lightness = dot(source.rgb, vec3(0.2126,0.7152,0.0722));
	vec3 night = vec3(0.22,0.28,0.54)*lightness + vec3(0.022,0.018,0.065);
	// Keep authored texture details while the frozen dusk gives way to the first night.
	night += source.rgb*vec3(0.035,0.035,0.055);
	vec2 cell = sky_world / 56.0;
	vec2 tile = floor(cell);
	float seed = fract(sin(dot(tile, vec2(131.1, 63.7))) * 43758.5453);
	vec2 offset = vec2(seed, fract(seed * 17.37)) * 0.68 + 0.16;
	float light = 1.0 - smoothstep(0.009, 0.040, length(fract(cell) - offset));
	float high_sky = 1.0 - smoothstep(0.30, 0.57, UV.y);
	night += vec3(0.69, 0.77, 0.98) * light * high_sky * smoothstep(0.64, 0.99, seed);
	COLOR *= vec4(mix(source.rgb,night,night_amount),source.a);
}
