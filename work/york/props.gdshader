shader_type spatial;
render_mode cull_disabled;
// Street furniture and house details. UV = metallic, roughness. UV2.x = lamp kind.
// INSTANCE_CUSTOM.xy = signal phase and group (see streets.gd signal_state).
global uniform float night;
global uniform float signal_clock;
global uniform float rain_wet;
global uniform float snow_cover;
varying float flat_up;
varying vec3 at;
#include "res://relief.gdshaderinc"
varying vec3 facing;
varying flat vec4 tag;
#include "res://cuts.gdshaderinc"
void vertex(){
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
	tag=INSTANCE_CUSTOM;
	flat_up=NORMAL.y;
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(torn(at,normalize((INV_VIEW_MATRIX*vec4(facing+vec3(0.,0.,.00001),0.)).xyz),1.))discard;
	if(UV2.x>5.5&&UV2.x<6.5&&(open_house(at)||dot(facing,VIEW)<0.))discard;
	if(UV2.x>6.5&&fract((FRAGCOORD.x+FRAGCOORD.y)*.5)<.4&&open_house(at))discard;
	NORMAL=normalize(facing+vec3(0.,0.,.00001));
	ALBEDO=mix(COLOR.rgb*mix(1.,.8,rain_wet),vec3(.80,.84,.90),smoothstep(.5,.9,flat_up)*snow_cover*.9);
	METALLIC=UV.x;
	ROUGHNESS=mix(UV.y,UV.y*.6,rain_wet);
	int kind=int(UV2.x+.5);
	if(kind>0&&kind<4){
		float t=mod(signal_clock+tag.x+tag.y*15.,30.);
		int state=t<11.5?3:(t<14.?2:1);
		if(state==kind)EMISSION=COLOR.rgb*3.4;
		else ALBEDO=COLOR.rgb*.12;
	}
	if(kind==4)EMISSION=vec3(1.,.80,.52)*(.05+night*9.);
	if(kind==5)EMISSION=vec3(1.,.72,.40)*night*.4;
	if(kind==6){
		// Shop window: shelves, goods and lamps behind glass.
		vec2 q=vec2(at.x+at.z,at.y);
		float shelf=fract(q.y*1.55);
		vec2 id=vec2(floor(q.x*4.6),floor(q.y*1.55));
		float tall=.25+.6*rnd(id+3.);
		float item=step(shelf,tall)*step(.10,fract(q.x*4.6))*step(.22,rnd(id+9.));
		vec3 tone=mix(vec3(.55,.20,.14),mix(vec3(.18,.34,.42),vec3(.72,.62,.38),rnd(id+5.)),step(.35,rnd(id)));
		vec3 inn=mix(vec3(.34,.29,.23),tone*.62,item)*(1.-.55*smoothstep(.93,.97,shelf));
		float fall=.45+.85*soft(vec2(q.x*.55,2.));
		ALBEDO=inn*.16;
		ROUGHNESS=.05;
		METALLIC=0.;
		SPECULAR=.85;
		EMISSION=inn*vec3(1.,.80,.56)*fall*(.05+night*1.5);
	}
}
