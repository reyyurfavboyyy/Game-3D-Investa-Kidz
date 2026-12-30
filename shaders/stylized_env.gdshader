shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Material solid permukaan: 0 rumput, 1 aspal, 2 trotoar, 3 plaza, 4 dinding/prop.
// Tidak menimpa atlas/normal/roughness pada mesh bertekstur.
uniform int kind=0;
uniform vec4 base_color : source_color=vec4(0.42,0.59,0.34,1.0);
uniform vec3 sun_direction=vec3(0.4,0.7,0.4);
uniform vec4 shadow_tint : source_color=vec4(0.80,0.87,1.0,1.0);
varying vec3 world_pos;
varying vec3 world_normal;
float hash2(vec2 p){
	vec3 q=fract(vec3(p.xyx)*0.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 c=base_color.rgb;
	ROUGHNESS=0.93;
	SPECULAR=0.15;
	if(kind!=4){
		vec2 uv=world_pos.xz;
		float detail=1.0-smoothstep(12.0,35.0,length(VERTEX));
		float grain=(noise2(uv*25.0)-0.5)*detail;
		if(kind==0){
			float patch=noise2(uv*0.24+vec2(17,8));
			c*=mix(vec3(0.89,0.96,0.96),vec3(1.10,1.05,0.94),patch);
			c*=1.0+grain*0.065;
			ROUGHNESS=1.0;
		}else if(kind==1){
			c*=1.0+(noise2(uv*0.40)-0.5)*0.09+grain*0.06;
		}else{
			vec2 tile=uv/(kind==3?1.25:1.10);
			vec2 edge=min(fract(tile),1.0-fract(tile));
			float width=max(fwidth(tile.x),fwidth(tile.y));
			float joint=1.0-smoothstep(0.013,0.023+width,min(edge.x,edge.y));
			float variation=(hash2(floor(tile))-0.5)*0.09;
			c*=1.0+variation+grain*0.05;
			c=mix(c,c*0.82,joint*(kind==3?0.55:0.77));
			ROUGHNESS=0.86;
		}
	}else{
		ROUGHNESS=0.86;
		SPECULAR=0.12;
	}
	float shade=1.0-smoothstep(-0.15,0.60,dot(normalize(world_normal),normalize(sun_direction)));
	ALBEDO=c*mix(vec3(1.0),shadow_tint.rgb,shade*0.28);
}
