shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Air opaque ringan, riak normal tanpa perpindahan collider. Waktu diberikan node pausable.
uniform vec4 deep_color : source_color=vec4(0.10,0.34,0.48,1.0);
uniform vec4 shallow_color : source_color=vec4(0.23,0.65,0.68,1.0);
uniform float motion_time=0.0;
uniform float edge_foam : hint_range(0.0,1.0)=0.0;
varying vec3 world_pos;
varying vec3 world_normal;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=world_pos.xz;
	float t=motion_time*0.52;
	float a=dot(p,vec2(1.7,2.2))+t;
	float b=dot(p,vec2(-2.4,1.1))-t*1.1;
	float wave=sin(a)*0.58+sin(b)*0.42;
	float detail=1.0-smoothstep(30.0,115.0,length(VERTEX));
	if(world_normal.y>0.6){
		vec2 slope=(cos(a)*vec2(1.7,2.2)*0.016+cos(b)*vec2(-2.4,1.1)*0.012)*detail;
		NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(vec3(-slope.x,1.0,-slope.y)));
	}
	float fresnel=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 c=mix(deep_color.rgb,shallow_color.rgb,clamp(0.46+wave*0.10*detail+fresnel*0.26,0.0,1.0));
	float crest=smoothstep(0.85,0.99,wave)*0.025*detail;
	float foam=(1.0-smoothstep(0.007,0.038,min(UV.y,1.0-UV.y)))*edge_foam;
	foam*=0.55+0.45*sin(p.x*0.9+t*1.4)*sin(p.x*0.9+t*1.4);
	ALBEDO=mix(c+crest,vec3(0.58,0.82,0.83),foam*0.68);
	ROUGHNESS=0.49+wave*0.025;
	METALLIC=0.04;
	SPECULAR=0.25;
	EMISSION=c*0.02;
}
