shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,blend_mix;
#include "res://air.gdshaderinc"
// A sky dome that only reflections can see; same air as sky.gdshader.
uniform float day=1.;
uniform float warm=0.;
uniform float cloudy=.3;
uniform float drift=0.;
uniform vec3 sun=vec3(.3,.7,.3);
varying vec3 dir;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.)),f.x),f.y);}
void vertex(){ dir=VERTEX; }
void fragment(){
	vec3 e=normalize(dir);
	float vis=smoothstep(0.,.22,day);
	float grey=smoothstep(.45,1.,cloudy);
	vec3 c=air(e,normalize(sun),8)*vis+mix(vec3(.030,.034,.050),vec3(.0065,.010,.024),pow(max(e.y,0.),.4));
	c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(.92,.98,1.05)*.92,grey*.88);
	c*=mix(1.,.42,smoothstep(0.,-.22,e.y));
	vec2 p=e.xz/(max(e.y,0.)+.09)*1.15+vec2(drift*6.,drift*2.);
	float d=n(p)*.55+n(p*2.1+4.)*.28+n(p*4.3+9.)*.17;
	float a=smoothstep(mix(.60,.10,cloudy),mix(.80,.42,cloudy),d)*smoothstep(.015,.16,e.y);
	vec3 lit=mix(vec3(.016,.019,.028),mix(vec3(1.25),vec3(1.3,.72,.48),warm),vis)*mix(1.,.55,grey);
	ALBEDO=mix(c,lit,a*.85);
	ALPHA=.999;
}
