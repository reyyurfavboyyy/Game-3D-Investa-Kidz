shader_type sky;
// Langit anime bersih: gradasi halus, gumpalan awan tiga oktav, matahari/bulan.
uniform vec3 sun_direction=vec3(0.361,0.777,-0.515);
uniform vec4 zenith : source_color=vec4(0.14,0.43,0.79,1.0);
uniform vec4 horizon : source_color=vec4(0.65,0.82,0.95,1.0);
uniform vec4 cloud_tint : source_color=vec4(0.98,0.99,1.0,1.0);
uniform float night_amount : hint_range(0.0,1.0)=0.0;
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
float cloud_noise(vec2 p){
	return noise2(p)*0.60+noise2(p*2.07+7.2)*0.28+noise2(p*4.13-3.1)*0.12;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float h=max(d.y,0.0);
	vec3 c=mix(horizon.rgb,zenith.rgb,pow(h,0.62));
	float sun=max(0.0,dot(d,normalize(sun_direction)));
	float day=1.0-night_amount;
	c+=vec3(0.12,0.08,0.03)*pow(sun,9.0)*day;
	c+=vec3(0.37,0.25,0.10)*pow(sun,180.0)*day;
	c+=vec3(1.28,1.05,0.67)*smoothstep(0.99935,0.99975,sun)*day;
	vec2 uv=d.xz/(max(d.y,0.0)+0.38)*3.0+vec2(9.7,1.6);
	float fluff=cloud_noise(uv);
	float mask=smoothstep(0.51,0.65,fluff)*smoothstep(0.025,0.21,h);
	float shade=cloud_noise(uv+vec2(-0.24,0.18));
	vec3 cloud=mix(cloud_tint.rgb*vec3(0.64,0.76,0.90),cloud_tint.rgb,smoothstep(0.36,0.62,shade));
	c=mix(c,cloud,mask*mix(0.92,0.42,night_amount));
	vec2 stars=vec2(atan(d.z,d.x),asin(clamp(d.y,-1.0,1.0)))*70.0;
	float star=step(0.981,hash2(floor(stars)))*(1.0-smoothstep(0.05,0.16,length(fract(stars)-0.5)));
	c+=vec3(star*night_amount*smoothstep(0.08,0.28,h)*(1.0-mask)*0.75);
	float moon=max(0.0,dot(d,normalize(vec3(-0.25,0.65,-0.72))));
	c+=vec3(0.68,0.81,1.0)*night_amount*(smoothstep(0.9992,0.9996,moon)+0.12*pow(moon,120.0));
	c=mix(horizon.rgb*mix(0.92,0.75,night_amount),c,smoothstep(-0.24,0.02,d.y));
	COLOR=c;
}
