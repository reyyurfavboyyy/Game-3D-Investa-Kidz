shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Opaque toon untuk mesh warna solid. Mesh bertekstur memakai overlay terpisah.
uniform vec4 base_color : source_color = vec4(0.65,0.65,0.65,1.0);
uniform vec4 shadow_tint : source_color = vec4(0.72,0.78,0.95,1.0);
uniform vec4 rim_tint : source_color = vec4(1.0,0.92,0.78,1.0);
uniform vec3 sun_direction = vec3(0.4,0.7,0.4);
uniform float cel_amount : hint_range(0.0,1.0) = 0.68;
uniform float rim_strength : hint_range(0.0,0.35) = 0.105;
uniform float roughness : hint_range(0.0,1.0) = 0.80;
void fragment(){
	vec3 world_normal=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	float n=smoothstep(-0.12,0.48,dot(world_normal,normalize(sun_direction)));
	ALBEDO=base_color.rgb*mix(vec3(1.0),shadow_tint.rgb,(1.0-n)*0.30);
	float rim=smoothstep(0.50,0.91,1.0-max(dot(NORMAL,VIEW),0.0));
	EMISSION=base_color.rgb*rim_tint.rgb*rim*rim_strength*(0.35+0.65*n);
	ROUGHNESS=roughness;
	SPECULAR=0.19;
}
void light(){
	float n=max(dot(NORMAL,LIGHT),0.0);
	float soft_band=smoothstep(0.07,0.66,n)*0.80+n*0.20;
	float shade=mix(n,soft_band,cel_amount);
	DIFFUSE_LIGHT+=shade*ATTENUATION*LIGHT_COLOR/PI;
	float shine=pow(max(dot(NORMAL,normalize(LIGHT+VIEW)),0.0),mix(18.0,42.0,1.0-roughness));
	SPECULAR_LIGHT+=shine*0.035*ATTENUATION*LIGHT_COLOR/PI;
}
