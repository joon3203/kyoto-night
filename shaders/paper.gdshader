shader_type spatial;
// 창호지 너머 등불빛: 창마다 밝기와 일렁임이 다르다
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 glow : source_color = vec3(1.0, 0.50, 0.17);
uniform float energy = 2.0;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec3 c=floor(wp/vec3(3.1,2.7,3.1));float r=h(c.xz+c.y*7.0);
	float fl=0.93+0.07*sin(TIME*(3.0+r*4.0)+r*40.0)*sin(TIME*1.7+r*9.0);
	vec3 t=texture(tex,UV).rgb;float grad=mix(1.12,0.66,fract(wp.y/2.7));
	ALBEDO=t*0.35;ROUGHNESS=0.95;
	EMISSION=glow*mix(vec3(1.0),vec3(1.0,0.86,0.7),r)*t*energy*(0.42+0.85*r)*fl*grad;
}
