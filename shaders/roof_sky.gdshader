shader_type canvas_item;
render_mode unshaded;

uniform sampler2D bastion : filter_nearest, repeat_enable;
uniform bool storm = false;
uniform bool parallax = true;
uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform sampler2D mountains : filter_nearest, repeat_enable;
uniform sampler2D treeline : filter_nearest, repeat_enable;
uniform sampler2D forest : filter_nearest, repeat_enable;
uniform vec2 world_size = vec2(2760.0, 810.0);
uniform vec2 world_origin;
uniform vec2 camera_offset;
uniform float wind;
uniform float night : hint_range(0.0, 1.0);

vec4 landscape(sampler2D art, vec2 p, vec2 tile_size) {
	vec2 sample_uv = p / tile_size;
	return texture(art, vec2(sample_uv.x, clamp(sample_uv.y, 0.0, 0.999)));
}

vec3 layer(vec3 background, vec4 art, vec3 day_tint, vec3 night_tint, float strength) {
	return mix(background, art.rgb * mix(day_tint, night_tint, night), art.a * strength);
}

void fragment() {
	// Quantize within each depth plane, after removing camera motion. Quantizing
	// world pixels first made distant silhouettes vibrate every second frame.
	vec2 p = floor(world_origin + UV * world_size - camera_offset);
	vec2 scroll = parallax ? camera_offset : vec2(0.0);
	vec2 sky = p + floor(scroll * vec2(0.027, 0.035));
	float horizon = smoothstep(22.0, 381.0, sky.y);
	vec3 day_sky = mix(vec3(0.17, 0.15, 0.33), vec3(1.0, 0.49, 0.37), horizon);
	vec3 night_sky = mix(vec3(0.055, 0.081, 0.19), vec3(0.26, 0.31, 0.46), horizon);
	vec3 color = mix(day_sky, night_sky, night);

	vec2 cell = floor(sky / 34.0);
	float seed = fract(sin(dot(cell, vec2(71.5, 139.3))) * 43758.55);
	vec2 star = vec2(seed, fract(seed * 31.0)) * 20.0 + 4.0;
	float starlight = (1.0 - step(mix(0.85, 1.63, seed), distance(mod(sky, 34.0), star))) * step(0.67, seed) * seed;
	color = mix(color, vec3(0.74, 0.82, 0.96), starlight * night * (1.0 - smoothstep(129.0, 240.0, sky.y)));

	float sun_distance = distance(sky, vec2(535.0, 178.0));
	float sun = max((1.0 - step(52.0, sun_distance)) * 0.82, (1.0 - smoothstep(48.0, 131.0, sun_distance)) * 0.20);
	color = mix(color, vec3(1.0, 0.80, 0.57), sun * (1.0 - night));
	vec2 moon = sky - vec2(625.0, 142.0);
	float moon_radius = length(moon);
	float moon_disk = (1.0 - step(23.0, moon_radius)) * step(18.0, distance(moon, vec2(10.0, -9.0)));
	float moonlight = max(moon_disk * 0.94, (1.0 - smoothstep(19.0, 55.0, moon_radius)) * 0.17);
	color = mix(color, vec3(0.86, 0.94, 0.99), moonlight * night);

	vec2 cloud_p = sky - vec2(wind, 4.0);
	float cloud_tile = cloud_p.x / 540.0;
	float cloud_x = mix(fract(cloud_tile), 1.0 - fract(cloud_tile), mod(floor(cloud_tile), 2.0));
	vec4 cloud = texture(clouds, vec2(min(cloud_x, 0.999), clamp(cloud_p.y / 380.0, 0.0, 0.999)));
	cloud.a *= 1.0 - smoothstep(155.0, 267.0, cloud_p.y);
	color = layer(color, cloud, vec3(1.02, 0.82, 0.99), vec3(0.28, 0.51, 0.92), 0.36);

	vec2 ridge_p = p + floor(scroll * vec2(0.14, 0.12)) - vec2(270.0, 235.0);
	vec4 distant_ridge = landscape(mountains, ridge_p + vec2(390.0, 10.0), vec2(760.0, 317.0));
	color = layer(color, distant_ridge, vec3(0.81, 0.66, 0.95), vec3(0.35, 0.68, 1.04), 0.46);
	vec4 main_ridge = landscape(mountains, ridge_p - vec2(12.0, 39.0), vec2(1110.0, 435.0));
	color = layer(color, main_ridge, vec3(0.77, 0.55, 0.83), vec3(0.32, 0.55, 0.90), 0.85);

	vec2 trees_p = p + floor(scroll * vec2(0.40, 0.26)) - vec2(56.0, 269.0);
	color = layer(color, landscape(treeline, trees_p, vec2(795.0, 310.0)), vec3(0.92, 0.91, 1.09), vec3(0.41, 0.66, 0.97), 0.91);
	vec2 forest_p = p + floor(scroll * vec2(0.56, 0.39)) - vec2(172.0, 437.0);
	color = layer(color, landscape(forest, forest_p, vec2(585.0, 310.0)), vec3(0.72, 0.80, 0.93), vec3(0.38, 0.59, 0.79), 1.0);
	vec2 skyline = p + floor(scroll * vec2(0.27, 0.17)) - vec2(0.0, 74.0);
	color = layer(color, landscape(bastion, skyline, vec2(1008.0, 354.0)),
		vec3(1.15, 0.89, 1.0), vec3(0.68, 0.83, 1.04), 0.78);
	if (storm) {
		color = mix(color, vec3(0.16, 0.17, 0.34), 0.17);
	}
	COLOR = vec4(color, 1.0);
}
