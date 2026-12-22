shader_type spatial;
// Things inside a room: wood with grain, plaster and cloth with a fine weave.
uniform vec3 tint:source_color;
uniform float gloss=.14;
uniform float view=0.;
varying vec3 spot;
varying vec3 up;
#include "res://relief.gdshaderinc"
void vertex(){
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	// The room hangs far above the map: only the small part of the position matters.
	vec3 p=vec3(spot.x,mod(spot.y,64.),spot.z);
	vec2 q=up.y>.6?p.xz:(up.x>.6?p.zy:p.xy);
	float wood=smoothstep(.10,.22,tint.r-tint.b)*step(tint.g,tint.r*.86)*step(tint.b,tint.g)*step(.12,tint.g)*step(tint.r,.56);
	float near=1.-smoothstep(5.,13.,length(VERTEX));
	float lines=soft(vec2(q.x*1.1,q.y*26.))*.6+soft(vec2(q.x*2.7+9.,q.y*71.))*.4;
	float rings=soft(vec2(q.x*.7,q.y*5.));
	float grain=(lines-.5)*.62*near+(rings-.5)*.40;
	float cloth=(soft(q*95.)-.5)*.13*near+(soft(q*1.3)-.5)*.07;
	ALBEDO=tint*(1.+mix(cloth,grain,wood));
	if(view>.5){
		// Sky and garden through the window.
		float h=p.y-mod(12000.,64.)-2.;
		float top=.05+soft(vec2(q.x*2.3,3.))*.55-.25+soft(vec2(q.x*9.,8.))*.12;
		vec3 leaves=vec3(.07,.13,.035)*(.55+soft(q*13.)*.9+soft(q*37.)*.5);
		vec3 sky=mix(vec3(.62,.74,.86),vec3(.30,.50,.80),clamp(h*.7,0.,1.));
		sky=mix(sky,vec3(.9),smoothstep(.5,.8,soft(q*vec2(1.3,3.))*.7+soft(q*vec2(4.,8.))*.3)*.7);
		ALBEDO=mix(leaves,sky,smoothstep(-.03,.03,h-top));
	}
	ROUGHNESS=view>.5?.12:1.-mix(gloss,.42+lines*.16,wood);
	SPECULAR=.38;
}
