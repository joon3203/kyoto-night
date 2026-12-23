shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D n1:hint_normal,repeat_enable;uniform sampler2D noise:repeat_enable;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=wp.xz;vec3 a=texture(n1,p*0.09+vec2(0.0,TIME*0.055)).rgb,b=texture(n1,p*0.23+vec2(0.02,0.09)*TIME).rgb;
	NORMAL_MAP=normalize(a+b-1.0)*0.5+0.5;NORMAL_MAP_DEPTH=0.32;float f=smoothstep(0.64,0.8,texture(noise,p*vec2(0.10,0.028)+vec2(0.0,TIME*0.03)).r);
	ALBEDO=mix(vec3(0.008,0.018,0.028),vec3(0.22,0.26,0.32),f*0.35);ROUGHNESS=mix(0.06,0.5,f);METALLIC=0.0;SPECULAR=0.8;ALPHA=0.90;
}
