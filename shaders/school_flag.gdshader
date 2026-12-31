shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float phase=0.0;
varying float top;
void vertex(){
	top=VERTEX.y;
	float w=UV.x;
	VERTEX.z+=w*(0.135*sin(w*7.0-phase*2.4)+0.035*sin(w*11.0+phase*1.6));
	VERTEX.y+=w*(0.035*cos(w*6.0-phase*2.4)-0.075*w);
}
void fragment(){
	ALBEDO=mix(vec3(0.91,0.92,0.94),vec3(0.80,0.024,0.04),step(0.0,top));
	ROUGHNESS=0.95;
}
