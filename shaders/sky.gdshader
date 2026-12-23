shader_type sky;
uniform sampler2D noise:repeat_enable;
uniform vec3 moon=vec3(-0.45,0.42,0.79);
uniform float dawn=0.0;
float h(vec3 p){return fract(sin(dot(p,vec3(12.98,78.23,37.7)))*43758.5);}
void sky(){
	vec3 d=EYEDIR;float y=max(d.y,0.0);vec3 m=normalize(moon);
	vec3 c=mix(vec3(0.050,0.066,0.120),vec3(0.018,0.030,0.082),smoothstep(0.0,0.25,y));c=mix(c,vec3(0.004,0.008,0.028),smoothstep(0.2,0.9,y));
	vec3 g=floor(d*210.0);vec3 f=fract(d*210.0)-0.5;float s=h(g);c+=vec3(0.8,0.88,1.0)*smoothstep(0.9965,1.0,s)*smoothstep(0.42,0.0,length(f))*smoothstep(0.02,0.25,y)*2.2;
	float a=dot(d,m);float disk=smoothstep(0.99935,0.99948,a);vec3 u=normalize(cross(m,vec3(0,1,0))),w=cross(u,m);vec2 q=vec2(dot(d,u),dot(d,w))*22.0;
	c=mix(c,vec3(1.0,0.96,0.84)*(1.9-0.9*texture(noise,q*0.5+0.3).r),disk);
	c+=vec3(0.32,0.38,0.55)*pow(max(a,0.0),700.0)*0.5+vec3(0.10,0.13,0.22)*pow(max(a,0.0),24.0)*0.55;
	vec2 cu=d.xz/(d.y+0.16);float cl=texture(noise,cu*0.10+TIME*0.0009).r*0.65+texture(noise,cu*0.27+TIME*0.0016).r*0.35;cl=smoothstep(0.50,0.78,cl)*smoothstep(0.02,0.22,y);
	vec3 cc=mix(vec3(0.035,0.045,0.085),vec3(0.30,0.34,0.46),pow(max(a,0.0),7.0)*0.8);c=mix(c,cc,cl*0.72);
	vec3 dw=mix(vec3(1.0,0.62,0.40),vec3(0.55,0.50,0.68),smoothstep(0.0,0.22,y));dw=mix(dw,vec3(0.22,0.30,0.55),smoothstep(0.15,0.8,y));dw=mix(dw,vec3(1.0,0.72,0.62),cl*0.55);dw+=vec3(1.0,0.6,0.3)*pow(max(dot(d,normalize(vec3(0.75,0.12,-0.25))),0.0),12.0)*0.6;
	COLOR=mix(c,dw*0.75,dawn);
}
