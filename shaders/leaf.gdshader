shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.12;
uniform float glow = 0.0;
varying float v;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;float k=clamp(VERTEX.y*0.14,0.0,1.0);
	float s=sin(TIME*1.1+w.x*0.35+w.z*0.27)+0.4*sin(TIME*2.7+w.x*1.3+w.y);
	VERTEX+=vec3(s,0.25*s,0.6*s)*sway*k;v=fract(sin(dot(floor(w.xz*0.7),vec2(12.9,78.2)))*4375.5);
}
void fragment(){
	vec4 t=texture(tex,UV);ALBEDO=t.rgb*tint*(0.8+0.35*v);ALPHA=t.a;ALPHA_SCISSOR_THRESHOLD=0.45;
	ROUGHNESS=0.85;SPECULAR=0.15;BACKLIGHT=ALBEDO*0.55;EMISSION=ALBEDO*glow;
	if(!FRONT_FACING){NORMAL=NORMAL;}
}
