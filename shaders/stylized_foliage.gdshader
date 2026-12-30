shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled, shadows_disabled;
// Foliage: UV/atlas asli tetap, vertex angin berdasarkan ketinggian lokal dan posisi dunia.
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_nearest_mipmap, repeat_enable;
uniform bool use_albedo=false;
uniform bool use_vertex_color=false;
uniform vec4 base_color : source_color=vec4(1.0);
uniform vec2 uv_scale=vec2(1.0);
uniform vec2 uv_offset=vec2(0.0);
uniform float base_y=0.0;
uniform float mesh_height=1.0;
uniform float wind_strength=0.01;
uniform float motion_time=0.0;
uniform float daylight : hint_range(0.0,1.0)=1.0;
varying float elevation;
void vertex(){
	elevation=clamp((VERTEX.y-base_y)/max(mesh_height,0.001),0.0,1.0);
	vec3 anchor=MODEL_MATRIX[3].xyz;
	float phase=motion_time*1.15+anchor.x*0.078+anchor.z*0.12;
	float flex=smoothstep(0.35,1.0,elevation);
	VERTEX.x+=sin(phase)*flex*wind_strength;
	VERTEX.z+=cos(phase*0.81+1.2)*flex*wind_strength*0.65;
}
void fragment(){
	vec3 c=base_color.rgb;
	if(use_albedo)c*=texture(albedo_tex,UV*uv_scale+uv_offset).rgb;
	if(use_vertex_color)c*=COLOR.rgb;
	vec3 bottom=vec3(0.78,0.88,0.81);
	vec3 top=mix(vec3(0.99,1.02,1.02),vec3(1.06,1.12,0.97),daylight);
	ALBEDO=c*mix(bottom,top,smoothstep(0.10,0.95,elevation));
	ROUGHNESS=0.95;
}
