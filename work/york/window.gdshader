shader_type spatial;
#include "res://relief.gdshaderinc"
#include "res://room.gdshaderinc"
// The windows of 100 York: glass that mirrors the street, with curtains and a room behind it.
global uniform float night;
varying vec3 q;
varying flat vec2 who;
varying float front;
varying vec3 spot;
varying vec3 wn;
#include "res://cuts.gdshaderinc"
void vertex(){
	q=VERTEX;
	front=NORMAL.z;
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 at=MODEL_MATRIX[3].xyz;
	who=floor(vec2(at.x*1.7+at.z*2.3,at.y*1.3));
}
void fragment(){
	if(torn(spot,wn,1.)||open_house(spot))discard;
	vec3 c=vec3(.03);
	if(front>.5){
		vec3 t=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz);
		vec3 b=-normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz);
		vec2 cu=vec2(q.x+.5,.5-q.y);
		vec3 v=-VIEW;
		vec3 ray=vec3(dot(v,t)/2.7,dot(v,b)/2.6,dot(v,NORMAL)/3.4);
		float g;
		vec3 inn=room(vec2(.2,.2)+cu*.6,ray,who,g);
		float w=dice(who+11.);
		vec2 at=cu+ray.xy/max(abs(ray.z),.05)*.04;
		float drape=smoothstep(.16+w*.36,.17+w*.36,abs(at.x-.5));
		float blind=step(.70,dice(who+23.))*step(at.y,.2+.55*w);
		vec3 fabric=mix(vec3(.66,.63,.57),vec3(.42,.46,.50),step(.6,w))*(.84+.16*sin(at.x*(blind>.5?0.:90.))+blind*.12*sin(at.y*170.));
		c=mix(inn*.12*g,fabric*.36,max(drape,blind));
		vec2 lean=(vec2(dice(who+31.),dice(who+37.))-.5)*.03;
		NORMAL=normalize(NORMAL+t*lean.x+b*lean.y);
	}
	ALBEDO=c;
	// Only the pane is polished; its thin edges must not flash.
	ROUGHNESS=front>.5?.045:.7;
	SPECULAR=front>.5?.85:.3;
}
