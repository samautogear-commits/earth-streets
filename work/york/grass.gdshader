shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
// COLOR.r is height along the blade, COLOR.g a random tone.
global uniform vec3 eye;
global uniform float rain_wet;
global uniform float snow_cover;
global uniform vec4 seasons;
uniform float reach=27.;
varying vec3 up_normal;
varying vec3 place;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	place=root;
	// Blades shrink away at the edge of the patch so nothing pops.
	float fade=1.-smoothstep(reach*.55,reach,distance(root.xz,eye.xz));
	VERTEX*=vec3(1.,fade*(1.-snow_cover*.85),1.);
	VERTEX.y-=(1.-fade)*.05;
	// Gusts roll across the lawn as waves.
	float wave=soft(root.xz*.16-vec2(TIME*.85,TIME*.32));
	float gust=(wave-.35)*1.5+sin(TIME*3.1+root.z*.9+root.x*1.3)*.16;
	VERTEX.x+=gust*.045*COLOR.r*COLOR.r;
	VERTEX.z+=gust*.03*COLOR.r*COLOR.r;
	up_normal=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
#include "res://cuts.gdshaderinc"
void fragment(){
 if(excavated(place-vec3(0.,.5,0.))) discard;
	NORMAL=normalize(up_normal+vec3(0.,0.,.00001));
	float patches=.5+.25*sin(place.x*.015+sin(.02*place.z))+.25*cos(place.z*.018+place.x*.015);
	float dry=soft(place.xz*.13+2.)*.55+soft(place.xz*.7)*.45;
	vec3 low=mix(vec3(.030,.046,.014),vec3(.042,.058,.018),patches);
	vec3 high=mix(vec3(.082,.128,.034),vec3(.150,.176,.058),COLOR.g*.75);
	high=mix(high,vec3(.215,.180,.088),smoothstep(.42,.80,dry)*.45+step(.93,COLOR.g)*.5);
	high*=mix(vec3(1.),vec3(.98,1.18,.78),seasons.x);
	high=mix(high,vec3(.235,.175,.070),seasons.z*(.35+.4*COLOR.g));
	high=mix(high,vec3(.190,.150,.085),seasons.w*.8);
	low=mix(low,vec3(.060,.046,.024),max(seasons.z*.5,seasons.w*.8));
	if(COLOR.g>.955&&COLOR.r>.75)high=mix(high,mix(vec3(.75,.66,.08),vec3(.72,.70,.74),step(.978,COLOR.g)),seasons.x);
	ALBEDO=mix(mix(vec3(dot(mix(low,high,COLOR.r),vec3(.3,.59,.11))),mix(low,high,COLOR.r),.78)*mix(1.,.8,rain_wet),vec3(.40,.43,.48),snow_cover*COLOR.r);
	// Blades low in the sward stand in each other's shade.
	AO=.35+.65*COLOR.r;
	AO_LIGHT_AFFECT=.5;
	BACKLIGHT=high*vec3(.55,.62,.25)*COLOR.r;
	ROUGHNESS=mix(.72,.42,rain_wet);
	SPECULAR=mix(.07,.25,rain_wet);
}
