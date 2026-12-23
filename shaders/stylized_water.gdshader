shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Air stilisasi dengan gelombang normal dan riak. Geometri/collision tetap sama.
uniform vec4 deep_color : source_color=vec4(0.075,0.29,0.40,1.0);
uniform vec4 shallow_color : source_color=vec4(0.22,0.56,0.59,1.0);
varying vec3 world_pos;
varying vec3 world_normal;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
void fragment(){
	vec2 p=world_pos.xz;
	float t=TIME*0.55;
	float a=dot(p,vec2(2.2,1.5))+t;
	float b=dot(p,vec2(-1.2,3.1))-t*1.27;
	float c=dot(p,vec2(4.5,-1.1))+t*0.44;
	float wave=sin(a)*0.47+sin(b)*0.33+sin(c)*0.20;
	if(world_normal.y>0.6){
		vec2 slope=cos(a)*vec2(2.2,1.5)*0.033+cos(b)*vec2(-1.2,3.1)*0.023+cos(c)*vec2(4.5,-1.1)*0.013;
		NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(vec3(-slope.x,1.0,-slope.y)));
	}
	float fresnel=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 color=mix(deep_color.rgb,shallow_color.rgb,0.38+wave*0.16+fresnel*0.28);
	float shimmer=smoothstep(.77,.98,wave)*0.045;
	ALBEDO=color+shimmer;
	ROUGHNESS=0.38+wave*.035;
	METALLIC=0.08;SPECULAR=0.38;
	EMISSION=color*0.025;
}