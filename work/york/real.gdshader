shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
uniform sampler2D skin : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D surface : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief_map : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 base : source_color=vec3(.5);
uniform vec3 coat : source_color=vec3(.5);
uniform float repaint=0.;
uniform float metres=4.5;
// Lamps on each side: distance from the middle, height, half width, half height. Length of the vehicle is 1.
uniform vec4 lamp_front=vec4(0.);
uniform vec4 lamp_tail=vec4(0.);
uniform float dirt=1.;
instance uniform float brake : instance_index(0)=0.;
instance uniform float reverse : instance_index(1)=0.;
instance uniform float beams : instance_index(2)=0.;
instance uniform vec4 dent0 : instance_index(3)=vec4(0.);
instance uniform vec4 dent1 : instance_index(4)=vec4(0.);
instance uniform vec4 dent2 : instance_index(5)=vec4(0.);
instance uniform vec4 dent3 : instance_index(6)=vec4(0.);
instance uniform float burnt : instance_index(7)=0.;
#include "res://dents.gdshaderinc"
global uniform float night;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 p;
varying vec3 no;
varying float bent;
void vertex(){
	vec3 v=VERTEX*metres;
	bent=crush(v,NORMAL);
	VERTEX=v/metres;
	p=VERTEX;
	no=NORMAL;
}
float lamp(vec4 l,float side){
	// Never larger than a real lamp.
	vec2 d=(vec2(abs(p.x),p.y)-l.xy)/clamp(l.zw,vec2(.0001),vec2(.21,.17)/metres);
	return (1.-smoothstep(.55,1.1,length(d)))*side;
}
void fragment(){
	vec3 t=texture(skin,UV).rgb;
	vec3 s=texture(surface,UV).rgb;
	float dist=length(VERTEX);
	float close=1.-smoothstep(3.,12.,dist);
	float paint=smoothstep(.25,.75,s.r);
	float lum=dot(t,vec3(.3,.59,.11))/max(.004,dot(base,vec3(.3,.59,.11)));
	vec3 c=mix(t,coat*clamp(lum,0.,1.9),paint*repaint);
	float rough=s.g;
	float metal=s.b;
	vec3 m=p*metres;
	// Lacquer over the paint, a little road dirt low down.
	float low=smoothstep(.62,.12,m.y);
	float grime=soft(m.zy*vec2(3.,7.));
	float dust=low*(.15+.85*grime)*(1.-rain_wet*.8)*dirt;
	rough=mix(rough,min(rough,.26),paint);
	metal=mix(metal,min(metal,.35),paint);
	c=mix(c,vec3(.12,.105,.088),dust*.30);
	c*=1.-.10*smoothstep(.5,.8,soft(m.xz*5.+m.y*3.))*dirt;
	rough=mix(rough,.8,dust*.7);
	metal*=1.-dust*.6;
	rough=clamp(rough+(soft(m.zy*21.+m.x*13.)-.5)*.07,.03,1.);
	NORMAL_MAP=texture(relief_map,UV).rgb;
	NORMAL_MAP_DEPTH=1.;
	CLEARCOAT=paint*(1.-dust)*.8;
	CLEARCOAT_ROUGHNESS=.04+.3*dust;
	vec3 e=vec3(0.);
	float lit=max(night,beams);
	float bright=clamp(dot(t,vec3(.33))*2.2+.35,0.,1.5);
	float f=lamp(lamp_front,step(p.z,-.30)*smoothstep(.05,.35,-no.z))*(1.-paint*.92);
	float r=lamp(lamp_tail,step(.30,p.z)*smoothstep(.05,.35,no.z))*(1.-paint*.85);
	// Red glass shines; whatever is painted round it only catches a little of it.
	r*=mix(.22,1.,smoothstep(.03,.20,t.r-max(t.g,t.b)));
	e+=vec3(1.,.94,.82)*f*lit*bright*bright*2.6;
	e+=vec3(1.,.03,.015)*r*(night*1.6+beams*.6+brake*5.);
	e+=vec3(1.)*r*reverse*1.6;
	// Snow and rain lie on it like on everything else.
	float up=clamp(no.y,0.,1.);
	float flakes=smoothstep(1.-snow_cover*1.1,1.15-snow_cover,soft(m.xz*3.)*.5+.45)*smoothstep(.45,.8,up);
	c=mix(c,vec3(.44,.47,.52),flakes*.9);
	rough=mix(rough,.85,flakes);
	c*=mix(1.,.86,rain_wet);
	rough*=mix(1.,.6,rain_wet);
	// Knocks: bare creased metal. Fire: soot and rust.
	float hurt=smoothstep(.02,.16,bent);
	c=mix(c,c*.35+.03,hurt*.7*(.5+.5*soft(m.zy*23.)));
	rough=mix(rough,.55,hurt);
	if(burnt>.01){
		float rust=soft(m.zy*4.)*.6+soft(m.xz*11.)*.4;
		c=mix(c,mix(vec3(.012),vec3(.11,.055,.03),smoothstep(.45,.75,rust)),burnt*.96);
		rough=mix(rough,.95,burnt);
		metal*=1.-burnt;
		CLEARCOAT*=1.-burnt;
		e*=1.-burnt;
	}
	if(!FRONT_FACING){ c=vec3(.012); rough=.95; metal=0.; e=vec3(0.); CLEARCOAT=0.; }
	ALBEDO=c;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.5;
	EMISSION=e;
}
