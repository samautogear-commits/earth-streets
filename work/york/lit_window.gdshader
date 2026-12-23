shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,shadows_disabled;
// Lamplight behind the 100 York windows; each one comes on at its own time in the evening.
global uniform float night;
varying vec2 who;
varying vec3 spot;
#include "res://cuts.gdshaderinc"
void vertex(){
	who=INSTANCE_CUSTOM.xy;
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(night<.02)VERTEX=vec3(0.);
}
void fragment(){
	if(open_house(spot))discard;
	float lit=smoothstep(who.y*.5,who.y*.5+.2,night);
	float curtain=smoothstep(0.,.10,abs(UV.x-.5)-.18*who.x);
	float blind=UV.y<who.x*.45?.72:1.;
	ALBEDO=mix(vec3(1.,.66,.33),vec3(.95,.86,.70),who.x)*lit*mix(1.,.6,curtain)*blind*(.55+.35*UV.y);
	ALPHA=lit;
}
