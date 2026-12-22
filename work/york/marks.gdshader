shader_type spatial;
render_mode cull_disabled;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 facing;
varying float flat_up;
varying vec3 spot;
float grain(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float soft(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y);}
void vertex(){
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
	flat_up=NORMAL.y;
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	NORMAL=normalize(facing);
	// A little wear, so paint, turf and gravel are not one flat colour.
	float close=1.-smoothstep(25.,90.,length(VERTEX));
	vec3 c=COLOR.rgb*.82*(1.+(soft(spot.xz*7.)-.5)*.34*close+(soft(spot.xz*.5)-.5)*.16);
	c*=mix(1.,.66,rain_wet);
	ROUGHNESS=mix(.85,.42,rain_wet);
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