shader_type spatial;
render_mode cull_disabled;
// A cloth cape: pinned at the shoulders, folds that deepen downwards, and wind.
uniform vec4 tint : source_color=vec4(.5,.02,.03,1.);
instance uniform float wind=.1;
varying float down;
void vertex(){
	down=UV.y;
	float a=UV.x*6.28;
	float t=TIME*(1.6+wind*9.);
	float fold=sin(a*3.+sin(UV.y*2.+t*.3))*.016*(.4+down*1.4);
	float wave=(sin(UV.y*5.-t+a*.5)*.5+sin(UV.y*9.-t*1.7+a*1.3)*.25)*down*down*mix(.035,.17,wind);
	VERTEX.z+=fold+wave+down*wind*.05;
	VERTEX.x+=sin(UV.y*4.-t*.8)*down*.03*wind;
	float slope=cos(a*3.)*.16*(.4+down);
	NORMAL=normalize(vec3(-slope,.05+cos(UV.y*5.-t)*down*mix(.05,.4,wind),1.));
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float weave=.93+.07*sin(UV.x*900.)*sin(UV.y*1400.);
	float hem=smoothstep(.965,.972,UV.y)*.25;
	ALBEDO=tint.rgb*weave*(FRONT_FACING?1.:.55)*(1.-hem);
	ROUGHNESS=.62;
	SPECULAR=.35;
}
