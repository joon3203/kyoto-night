shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,shadows_disabled,depth_draw_never;
// 솟는 불꽃. INSTANCE_CUSTOM 없이 위치로 모양을 다르게 한다
uniform sampler2D noise:repeat_enable,filter_linear_mipmap;uniform float power=1.0;varying float sd;
void vertex(){sd=fract((MODEL_MATRIX[3].x+MODEL_MATRIX[3].z)*3.7);vec3 up=vec3(0.0,1.0,0.0);vec3 f=normalize(vec3(INV_VIEW_MATRIX[2].x,0.0,INV_VIEW_MATRIX[2].z));vec3 r=cross(up,f);float s=length(MODEL_MATRIX[0].xyz),h=length(MODEL_MATRIX[1].xyz);MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(r*s,0.0),vec4(up*h,0.0),vec4(f*s,0.0),MODEL_MATRIX[3]);}
void fragment(){vec2 u=vec2(UV.x*2.0-1.0,1.0-UV.y);float t=TIME*0.95+sd*9.0;
	float a=texture(noise,vec2(u.x*0.22+sd,u.y*0.30-t*0.55)).r,b=texture(noise,vec2(u.x*0.55+sd*2.0,u.y*0.62-t*1.05)).r;
	float x=u.x+(a-0.5)*0.95*u.y+(b-0.5)*0.35*u.y;
	float w=mix(0.92,0.18,pow(u.y,0.85))*smoothstep(-0.02,0.10,u.y);float body=1.0-smoothstep(w*0.15,w,abs(x));
	float n=smoothstep(0.25,0.75,a*0.5+b*0.5);
	float f=clamp(body*(1.55-u.y*1.15)-(1.0-n)*mix(0.35,1.25,u.y),0.0,1.0);f*=1.0-smoothstep(0.80,1.0,u.y);
	vec3 c=mix(vec3(1.0,0.10,0.01),vec3(1.0,0.42,0.06),smoothstep(0.10,0.45,f));c=mix(c,vec3(1.0,0.84,0.42),smoothstep(0.5,0.95,f));
	ALBEDO=c*mix(0.9,1.75,f)*power;ALPHA=smoothstep(0.02,0.40,f)*0.92*clamp(power,0.0,1.0);}
