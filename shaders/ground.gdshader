shader_type spatial;
// 판석길 / 흙길 / 자갈 / 이끼를 마스크로 섞고, 비 온 뒤의 물기를 얹는다
uniform sampler2D mask : repeat_disable, filter_linear;
uniform vec4 rect; // x0,z0,w,h
uniform sampler2D pa:source_color,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D pn:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D pr:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D da:source_color,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D dn:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ga:source_color,repeat_enable,filter_linear_mipmap_anisotropic;uniform sampler2D gn:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ma:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D noise:repeat_enable,filter_linear_mipmap;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=wp.xz;vec4 m=texture(mask,(p-rect.xy)/rect.zw);float n=texture(noise,p*0.021).r,n2=texture(noise,p*0.13).r;
	float side=step(0.5,m.a);vec2 q=mix(p.xy,p.yx,side)/3.4;
	float e=(n2-0.5)*0.55;float pv=smoothstep(0.42,0.58,m.r+e*0.6),gr=smoothstep(0.4,0.6,m.g+e),ms=smoothstep(0.52,0.75,m.b+(n-0.5)*0.9+e*0.5);
	vec3 a=mix(texture(da,p/2.6).rgb,texture(ga,p/1.7).rgb,gr);vec3 N=mix(texture(dn,p/2.6).rgb,texture(gn,p/1.7).rgb,gr);float pud=smoothstep(0.53,0.66,n+(n2-0.5)*0.25)*(1.0-gr);
	float r=mix(0.86,0.08,pud*0.95);a*=mix(1.0,0.45,pud);N=mix(N,vec3(0.5,0.5,1.0),pud);
	a=mix(a,texture(ma,p/2.2).rgb,ms);r=mix(r,0.95,ms);
	float pp=smoothstep(0.42,0.68,n);vec3 pal=texture(pa,q).rgb;float prr=texture(pr,q).r;
	a=mix(a,pal*mix(1.0,0.62,pp),pv);r=mix(r,mix(prr*0.95,prr*0.42,pp),pv);N=mix(N,texture(pn,q).rgb,pv);
	ALBEDO=a;ROUGHNESS=clamp(r,0.05,1.0);NORMAL_MAP=N;NORMAL_MAP_DEPTH=mix(0.9,0.8,pv);SPECULAR=0.5;
}
