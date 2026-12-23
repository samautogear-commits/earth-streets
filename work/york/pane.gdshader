shader_type spatial;
render_mode cull_back,depth_draw_never;
// Car windows, clear headlamp covers and red tail-lamp covers. UV2.x = 21 clear, 22 red, otherwise window.
instance uniform float brake : instance_index(0)=0.;
instance uniform vec4 dent0 : instance_index(3)=vec4(0.);
instance uniform vec4 dent1 : instance_index(4)=vec4(0.);
instance uniform vec4 dent2 : instance_index(5)=vec4(0.);
instance uniform vec4 dent3 : instance_index(6)=vec4(0.);
instance uniform float burnt : instance_index(7)=0.;
varying float bent;
#include "res://relief.gdshaderinc"
#include "res://dents.gdshaderinc"
global uniform float night;
global uniform float rain_wet;
varying vec3 p;
varying vec3 no;
void vertex(){ p=VERTEX; no=NORMAL; bent=crush(VERTEX,NORMAL); }
void fragment(){
	if(burnt>.5||bent>.17)discard;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),5.);
	int k=int(UV2.x+.5);
	ROUGHNESS=.025;
	METALLIC=0.;
	SPECULAR=.75;
	if(k==21){
		ALBEDO=vec3(.50,.52,.53);
		ALPHA=mix(.05,.75,f);
	}else if(k==22){
		ALBEDO=vec3(.17,.002,.003);
		ALPHA=mix(.58,.95,f);
		EMISSION=vec3(1.,.02,.01)*(night*.18+brake*.9);
	}else if(k==25||k==26){
		// Aircraft canopies: almost clear, or with a trace of gold.
		ALBEDO=k==25?vec3(.010,.016,.018):vec3(.075,.050,.012);
		ALPHA=mix(k==25?.20:.34,.96,f);
	}else{
		bool side=abs(no.x)>.60;
		float tint=side?(p.z>.25?.74:.44):(p.z<.3?.20:.70);
		vec2 b=p.zy*vec2(90.,60.)+(side?0.:p.x*80.);
		vec2 cell=floor(b);
		float r=fract(sin(dot(cell,vec2(12.9,78.2)))*43758.5);
		vec2 o=fract(b)-.5;
		float bead=rain_wet*step(.62,r)*smoothstep(.34,.18,length(o));
		NORMAL=normalize(NORMAL+vec3(o*bead*1.6,0.));
		ALBEDO=vec3(.006,.010,.010);
		ALPHA=clamp(mix(tint,1.,f*.9+.03)+bead*.10,0.,1.);
	}
}
