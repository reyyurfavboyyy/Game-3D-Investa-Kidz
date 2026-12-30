shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Lapisan warna tipis, bukan material pengganti. Albedo, normal, roughness, SSS dan UV asli tetap dirender.
uniform vec3 sun_direction=vec3(0.4,0.7,0.4);
uniform vec4 shadow_tint : source_color=vec4(0.30,0.36,0.53,1.0);
uniform vec4 rim_tint : source_color=vec4(1.0,0.91,0.76,1.0);
uniform float shadow_strength : hint_range(0.0,0.30)=0.11;
uniform float rim_strength : hint_range(0.0,0.25)=0.12;
void fragment(){
	vec3 wn=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	float band=1.0-smoothstep(-0.06,0.48,dot(wn,normalize(sun_direction)));
	float shadow=band*shadow_strength;
	float rim=smoothstep(0.64,0.97,1.0-clamp(dot(NORMAL,VIEW),0.0,1.0))*rim_strength*(1.0-band*0.68);
	float alpha=shadow+rim;
	ALBEDO=mix(shadow_tint.rgb,rim_tint.rgb,rim/max(alpha,0.0001));
	ALPHA=min(alpha,0.23);
}
