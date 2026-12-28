shader_type canvas_item;
render_mode unshaded;

uniform sampler2D cloud_art : filter_nearest, repeat_enable;
uniform sampler2D hill_art : filter_nearest, repeat_enable;
uniform sampler2D wood_art : filter_nearest, repeat_enable;
uniform float ironwork = 0.75;
uniform float night : hint_range(0.0, 1.0);
uniform float opening_ratio = 0.5;
uniform float drift;
uniform float view_shift = 0.0;
uniform int view_kind = 0;
uniform bool show_moon = false;

vec3 exterior_layer(vec3 under, vec4 art, vec3 day_tint, float alpha) {
	vec3 lit = mix(art.rgb * day_tint, art.rgb * vec3(0.27, 0.36, 0.64), night);
	return mix(under, lit, art.a * alpha);
}

void fragment() {
	vec2 p = UV;
	vec3 sky_top = mix(vec3(0.44, 0.64, 0.66), vec3(0.08, 0.13, 0.25), night);
	vec3 sky_low = mix(vec3(0.82, 0.80, 0.66), vec3(0.22, 0.29, 0.41), night);
	vec3 out_color = mix(sky_top, sky_low, p.y);
	vec2 pixels = floor(p * vec2(75.0, 130.0)) / vec2(75.0, 130.0);

	vec2 cloud_uv = vec2(p.x * 0.77 + view_shift + drift * 0.85, p.y * 0.70 + 0.09);
	vec4 cloud = texture(cloud_art, cloud_uv);
	// Keep the tops of the existing clouds visible while letting the horizon breathe.
	cloud.a *= 1.0 - smoothstep(0.50, 0.81, cloud_uv.y);
	out_color = exterior_layer(out_color, cloud, vec3(1.02, 1.23, 1.37), 0.92);
	if (show_moon) {
		vec2 m = (pixels - vec2(0.58, 0.48)) * vec2(1.0, 1.0 / opening_ratio);
		float radius = length(m);
		float disk = 1.0 - step(0.132, radius);
		float halo = max(0.0, 1.0 - radius * 3.3) * 0.28;
		out_color = mix(out_color, vec3(0.86, 0.89, 0.94), max(disk, halo) * night * (1.0 - cloud.a * 0.54));
	}

	float world_x = p.x + view_shift * 0.4 + drift * 0.45;
	if (view_kind == 0) { // The wall and battlements across the courtyard.
		float parapet = 0.62 + 0.07 * step(0.53, fract(world_x * 5.0));
		float brick = step(0.09, fract(p.y * 24.0)) * step(0.08, fract(world_x * 8.0 + floor(p.y * 24.0) * 0.5));
		vec3 stone = mix(vec3(0.32, 0.37, 0.42), vec3(0.12, 0.15, 0.23), night) * (0.81 + brick * 0.19);
		out_color = mix(out_color, stone, step(parapet, p.y));
		out_color = mix(out_color, mix(vec3(0.31, 0.43, 0.35), vec3(0.10, 0.15, 0.20), night), step(0.89, p.y));
	} else if (view_kind == 1) { // Mountain skyline and tree tops above the castle wall.
		vec4 hill = texture(hill_art, vec2(p.x * 0.79 + view_shift + drift * 0.68, p.y));
		out_color = exterior_layer(out_color, hill, vec3(0.76, 0.88, 1.13), 0.92);
		vec4 wood = texture(wood_art, vec2(p.x * 0.91 + view_shift + drift * 0.39, max(0.0, p.y - 0.08)));
		out_color = exterior_layer(out_color, wood, vec3(1.41, 1.63, 1.41), 1.0);
		float wall = 0.91 + 0.034 * step(0.50, fract(world_x * 8.0));
		out_color = mix(out_color, mix(vec3(0.36, 0.39, 0.43), vec3(0.10, 0.14, 0.22), night), step(wall, p.y));
	} else if (view_kind == 2) { // The roofs and pointed spires below the tower.
		float far_roof = 0.53 + abs(fract(world_x * 2.3 + 0.64) - 0.5) * 0.57;
		float near_roof = 0.66 + abs(fract(world_x * 1.9 + 0.1) - 0.5) * 0.52;
		float spire = 0.31 + abs(fract(world_x * 2.0) - 0.5) * 4.6;
		out_color = mix(out_color, mix(vec3(0.39, 0.34, 0.44), vec3(0.15, 0.16, 0.29), night), step(min(spire, far_roof), p.y));
		out_color = mix(out_color, mix(vec3(0.26, 0.27, 0.35), vec3(0.08, 0.12, 0.21), night), step(near_roof, p.y));
	}
	// Warm glass at dusk turns lapis as the sun drops.
	vec3 tint = mix(vec3(1.11, 0.81, 0.84), vec3(0.84, 0.87, 1.10), night);
	COLOR = vec4(out_color * tint * (1.0 - ironwork * 0.18), 1.0);
}
