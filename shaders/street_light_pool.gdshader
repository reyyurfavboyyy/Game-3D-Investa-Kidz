shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float distance_from_center = length(p);
	float falloff = pow(max(0.0, 1.0 - distance_from_center), 1.65);
	ALBEDO = vec3(1.0, 0.73, 0.39);
	ALPHA = falloff * strength * 0.40;
}
