shader_type spatial;

uniform vec3 color_a : source_color = vec3(0.13, 0.55, 0.13); // Grass Green
uniform vec3 color_b : source_color = vec3(0.1, 0.45, 0.1);   // Darker Green
uniform float grid_scale = 1.0;

void fragment() {
	// Calculate world coordinates based grid
	vec2 uv = (UV * 100.0) / grid_scale; // Assuming plane is 100x100
	
	// Create checkerboard pattern
	float check = mod(floor(uv.x) + floor(uv.y), 2.0);
	
	// Add grid lines
	vec2 grid = fract(uv);
	float line = step(0.95, grid.x) + step(0.95, grid.y);
	
	vec3 base_color = mix(color_a, color_b, check * 0.2); // Subtle checker
	vec3 final_color = mix(base_color, vec3(0.8, 0.9, 0.6), clamp(line, 0.0, 0.3)); // Add faint lines
	
	ALBEDO = final_color;
	ROUGHNESS = 0.8;
}
