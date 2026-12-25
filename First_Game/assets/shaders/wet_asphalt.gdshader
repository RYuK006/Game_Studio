shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Procedural wet-asphalt shader for Vespera Port (zero external texture files required).
uniform vec3 base_color : source_color = vec3(0.055, 0.062, 0.078);
uniform vec3 puddle_color : source_color = vec3(0.032, 0.038, 0.052);
uniform float puddle_scale : hint_range(0.02, 0.5) = 0.085;
uniform float wetness : hint_range(0.0, 1.0) = 0.72;
uniform float rain_speed : hint_range(0.0, 4.0) = 1.8;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_p = world_pos.xz * puddle_scale;
	float n = noise2(uv_p) * 0.65 + noise2(uv_p * 2.3 + vec2(3.7, 1.9)) * 0.35;
	float puddle = smoothstep(0.52 - wetness * 0.22, 0.68 - wetness * 0.18, n);
	float grain = noise2(world_pos.xz * 2.8) * 0.06;

	// Subtle lane grid shimmer
	ALBEDO = mix(base_color + vec3(grain), puddle_color, puddle);
	METALLIC = mix(0.04, 0.22, puddle);
	ROUGHNESS = mix(0.56 - wetness * 0.18, 0.07, puddle);
	SPECULAR = mix(0.35, 0.90, puddle);

	// Subtle animated rain ripple sparkle inside puddles
	float rip = sin(length(fract(world_pos.xz * 0.55) - 0.5) * 32.0 - TIME * rain_speed * 4.0) * 0.5 + 0.5;
	float ripple_mask = puddle * smoothstep(0.65, 1.0, rip) * 0.04;
	EMISSION = vec3(0.14, 0.22, 0.28) * ripple_mask;
}
