shader_type sky;
// Langit stylized: gradien atmosfer, matahari lembut, awan prosedural.
uniform vec3 sun_direction=vec3(0.361,0.777,-0.515);
uniform vec4 zenith : source_color = vec4(0.16,0.42,0.77,1.0);
uniform vec4 horizon : source_color = vec4(0.65,0.79,0.90,1.0);
uniform vec4 cloud_tint : source_color = vec4(0.97,0.98,1.0,1.0);
uniform float night_amount : hint_range(0.0,1.0)=0.0;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n2(vec2 p){
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0,1.0)),f.x),f.y);
}
float fbm(vec2 p){
	return n2(p)*0.53+n2(p*2.02+7.2)*0.27+n2(p*4.07-3.1)*0.13+n2(p*8.13+4.4)*0.07;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float h=max(0.0,d.y);
	vec3 c=mix(horizon.rgb,zenith.rgb,pow(h,0.56));
	float sun=max(0.0,dot(d,normalize(sun_direction)));
	c+=vec3(0.17,0.11,0.043)*pow(sun,8.0)*(1.0-night_amount);
	c+=vec3(0.45,0.34,0.18)*pow(sun,150.0)*(1.0-night_amount);
	c+=vec3(1.0,0.82,0.52)*smoothstep(0.99955,0.99982,sun)*(1.0-night_amount);
	vec2 uv=d.xz/(max(d.y,0.05)+0.18)*2.4+vec2(9.7,1.6);
	float fluff=fbm(uv);
	float mask=smoothstep(0.47,0.67,fluff)*smoothstep(0.025,0.23,h);
	float shade=fbm(uv+vec2(-0.18,0.14));
	vec3 white=mix(vec3(0.55,0.68,0.81),cloud_tint.rgb,smoothstep(0.34,0.65,shade));
	c=mix(c,mix(white,cloud_tint.rgb,night_amount),mask*mix(0.92,0.35,night_amount));
	vec2 stars=vec2(atan(d.z,d.x),asin(clamp(d.y,-1.0,1.0)))*70.0;
	float star=step(0.975,hash2(floor(stars)))*(1.0-smoothstep(0.03,0.16,length(fract(stars)-0.5)));
	c+=vec3(star*night_amount*smoothstep(0.06,0.25,h)*(1.0-mask)*0.85);
	float moon=max(0.0,dot(d,normalize(vec3(-0.25,0.65,-0.72))));
	c+=vec3(0.77,0.86,1.0)*night_amount*(smoothstep(0.9993,0.9996,moon)+0.15*pow(moon,120.0));
	c=mix(mix(vec3(0.57,0.72,0.76),horizon.rgb*0.75,night_amount),c,smoothstep(-0.22,0.02,d.y));
	COLOR=c;
}