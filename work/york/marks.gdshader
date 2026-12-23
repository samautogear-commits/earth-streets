shader_type spatial;
render_mode cull_disabled;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 facing;
varying float flat_up;
varying vec3 spot;
#include "res://relief.gdshaderinc"
void vertex(){
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
	flat_up=NORMAL.y;
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Paint lies almost on the road, drawn a little nearer to the eye so the two never fight.
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	v.xyz-=normalize(v.xyz)*(.012+min(.0025*length(v.xyz),.30));
	POSITION=PROJECTION_MATRIX*v;
}
#include "res://cuts.gdshaderinc"
void fragment(){
 if(excavated(spot-vec3(0.,.5,0.))) discard;
	NORMAL=normalize(facing+vec3(0.,0.,.00001));
	// A little wear, so paint, turf and gravel are not one flat colour.
	float close=1.-smoothstep(25.,90.,length(VERTEX));
	vec3 c=COLOR.rgb*.82*(1.+(soft(spot.xz*19.)-.5)*.16*close+(soft(spot.xz*.5)-.5)*.16);
	c*=mix(1.,.66,rain_wet);
	// Traffic scuffs paint off in small flakes.
	float flake=smoothstep(.60,.76,soft(spot.xz*31.)*.5+soft(spot.xz*67.)*.3+soft(spot.xz*3.)*.2);
	c=mix(c,vec3(.085),flake*.38*close*step(.5,flat_up)*step(.45,COLOR.r));
	bool cast=COLOR.a>.9&&COLOR.a<.985;
	if(cast&&COLOR.r<.10&&flat_up>.5){
		// Tarmac: fine stones and darker wheel tracks.
		c*=.80+.55*soft(spot.xz*41.)*close+.2*(1.-close);
		c*=.86+.28*soft(spot.xz*.35);
	}
	if(!cast&&flat_up>.5&&COLOR.r>.30&&COLOR.r<.40){
		// Cast concrete on top: sand and pebbles, stains, and worn edges.
		float grit=soft(spot.xz*46.)*.5+soft(spot.xz*97.)*.5;
		c*=.80+.42*grit*close+.20*(1.-close);
		c*=mix(.74,1.10,soft(spot.xz*.8+3.));
		c=mix(c,c*vec3(.62,.60,.56),smoothstep(.58,.82,soft(spot.xz*2.7+11.))*.6);
	}
	if(cast&&COLOR.r>.10){
		// Poured concrete of a bridge: board marks, rain streaks and stains.
		float run=spot.x+spot.z;
		c*=.86+.22*soft(vec2(run*.6,spot.y*2.2))+.10*(soft(vec2(run*17.,spot.y*17.))-.5)*close;
		c*=1.-.30*smoothstep(.55,.85,soft(vec2(run*2.3,spot.y*.22+4.)))*(1.-flat_up);
		c*=mix(1.,.80,smoothstep(.485,.496,abs(fract(run*.28)-.5))*close*(1.-abs(flat_up)));
	}
	if(!cast&&flat_up<.5&&COLOR.r>.3){
		// The face of a kerb: warmer stone, tyre-blackened and split into blocks.
		float along=abs(fract((spot.x+spot.z)*.42)-.5);
		c*=vec3(.80,.75,.66)*(.62+.38*soft(spot.xz*vec2(2.1,1.7)+spot.y*9.));
		c*=mix(1.,.45,smoothstep(.485,.496,along)*close);
	}
	ROUGHNESS=mix(.80,.35,rain_wet);
	SPECULAR=.35;
	if(COLOR.a<.9){
		// Swimming pools.
		vec2 w=vec2(soft(spot.xz*1.6+TIME*.5),soft(spot.xz*1.6-TIME*.45+7.))-.5;
		NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(w.x*.22,1.,w.y*.22)),0.)).xyz);
		float glint=pow(1.-abs(soft(spot.xz*2.2+TIME*.4)-.5)*2.,7.);
		c=COLOR.rgb*(.85+glint*.6);
		ROUGHNESS=.05;
	}else{
		float s=smoothstep(1.-snow_cover*1.25,1.1-snow_cover*1.1,soft(spot.xz*.6)*.4+.45)*step(.5,flat_up);
		c=mix(c,vec3(.80,.84,.90),clamp(s,0.,.94));
	}
	ALBEDO=c;
}