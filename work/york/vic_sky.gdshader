shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,blend_mix;
// A sky dome that only the car's reflections can see; same colours as sky.gdshader.
uniform float day=1.;
uniform float warm=0.;
uniform float cloudy=.3;
uniform float drift=0.;
varying vec3 dir;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.)),f.x),f.y);}
void vertex(){ dir=VERTEX; }
void fragment(){
	vec3 e=normalize(dir);
	float y=max(e.y,0.);
	vec3 zenith=mix(vec3(.010,.016,.038),vec3(.085,.225,.56),day);
	vec3 rim=mix(vec3(.040,.050,.078),vec3(.52,.68,.88),day);
	rim=mix(rim,vec3(.72,.42,.30),warm*.85*max(day,.15));
	vec3 c=mix(rim,zenith,pow(y,.42));
	c=mix(c,rim*.55,smoothstep(0.,-.25,e.y));
	float grey=smoothstep(.45,1.,cloudy);
	c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(.78,.84,.92),grey*.8);
	vec2 p=e.xz/(y+.09)*1.15+vec2(drift*6.,drift*2.);
	float d=n(p)*.55+n(p*2.1+4.)*.28+n(p*4.3+9.)*.17;
	float a=smoothstep(mix(.60,.10,cloudy),mix(.80,.42,cloudy),d)*smoothstep(.015,.16,e.y);
	vec3 glow=mix(vec3(.02,.025,.035),mix(vec3(1.),vec3(1.2,.62,.42),warm),day);
	ALBEDO=mix(c,glow*mix(.95,.55,grey),a*.9);
	ALPHA=.999;
}
