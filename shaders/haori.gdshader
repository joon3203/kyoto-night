shader_type spatial;
render_mode cull_disabled;
// 하오리: 소매·자락 끝의 흰 산 무늬(단다라)
uniform sampler2D tex:source_color,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D nrm:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 base:source_color;uniform vec3 hem:source_color;
void fragment(){
	vec3 t=texture(tex,UV).rgb;float k=1.0-COLOR.r;float z=1.0-abs(fract(COLOR.g*COLOR.b*16.0)-0.5)*2.0;
	float d=smoothstep(-0.012,0.012,k-(1.0-0.30*z))*step(0.02,k);
	vec3 c=mix(base,hem,d);ALBEDO=c*t;ROUGHNESS=0.88;NORMAL_MAP=texture(nrm,UV).rgb;SPECULAR=0.25;RIM=0.25;
	if(!FRONT_FACING){ALBEDO*=0.35;}
}
