shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Detail permukaan di koordinat dunia. Tidak menggunakan displacement atau mengubah collider.
// kind: 0 rumput, 1 aspal, 2 trotoar, 3 plaza.
uniform int kind=0;
uniform vec4 base_color : source_color = vec4(0.42,0.59,0.34,1.0);
varying vec3 world_pos;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 uv=world_pos.xz;
	float near_detail=1.0-smoothstep(12.0,40.0,length(VERTEX));
	float grain=(noise2(uv*29.0)-0.5)*near_detail;
	float broad=noise2(uv*0.36)-0.5;
	float small=noise2(uv*3.5)-0.5;
	vec3 c=base_color.rgb;
	ROUGHNESS=0.94; SPECULAR=0.16;
	if(kind==0){
		float patch=noise2(uv*0.21+vec2(17.0,8.0));
		c=mix(c*vec3(0.88,0.97,1.03),c*vec3(1.12,1.07,0.91),patch);
		c*=1.0+small*0.085+grain*0.10;
		ROUGHNESS=1.0;
	}else if(kind==1){
		c*=1.0+broad*0.09+small*0.07+grain*0.09;
		ROUGHNESS=0.93;
	}else{
		float size=kind==3?1.25:1.1;
		vec2 tile=uv/size;
		vec2 cell=floor(tile);
		vec2 f=fract(tile);
		vec2 edge=min(f,1.0-f);
		float width=max(fwidth(tile.x),fwidth(tile.y));
		float joint=1.0-smoothstep(0.012,0.021+width,min(edge.x,edge.y));
		float shade=(hash2(cell)-0.5)*0.12;
		c*=1.0+shade+small*0.065+grain*0.08;
		c=mix(c,c*0.77,joint*(kind==3?0.42:0.65));
		ROUGHNESS=0.83;
	}
	ALBEDO=c;
}