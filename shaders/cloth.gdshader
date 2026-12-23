shader_type spatial;
render_mode cull_disabled;
// 바람에 흔들리는 천: UV.y=1이 매달린 위쪽
uniform sampler2D tex:source_color,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D nrm:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint:source_color;uniform float sway=0.10;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;float k=clamp(UV.y,0.0,1.0);float g=0.6+0.4*sin(TIME*0.5+w.x*0.08+w.z*0.06);
	VERTEX+=NORMAL*(sin(TIME*2.3+w.x*2.0+w.z*2.0+w.y*1.5)+0.5*sin(TIME*4.1+w.x*3.1+w.y*3.0))*sway*k*g;
}
void fragment(){vec3 t=texture(tex,UV*2.0).rgb;ALBEDO=tint*t;NORMAL_MAP=texture(nrm,UV*3.0).rgb;ROUGHNESS=0.9;SPECULAR=0.2;BACKLIGHT=tint*0.45;}
