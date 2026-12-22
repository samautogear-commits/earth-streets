shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D streets : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D central : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 york;
uniform float size;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
// Smooth cubic lookup so kerbs curve instead of following map pixels.
vec3 zone_map(vec2 uv){
	const float n=2048.;
	vec2 p=uv*n-.5;
	vec2 f=fract(p);
	vec2 i=p-f;
	vec2 w0=(1.-f)*(1.-f)*(1.-f)/6.;
	vec2 w1=(4.-6.*f*f+3.*f*f*f)/6.;
	vec2 w3=f*f*f/6.;
	vec2 w2=1.-w0-w1-w3;
	vec2 a=w0+w1;
	vec2 b=w2+w3;
	vec2 lo=(i-.5+w1/a)/n;
	vec2 hi=(i+1.5+w3/b)/n;
	return (textureLod(streets,lo,0.).rgb*a.x+textureLod(streets,vec2(hi.x,lo.y),0.).rgb*b.x)*a.y
		+(textureLod(streets,vec2(lo.x,hi.y),0.).rgb*a.x+textureLod(streets,hi,0.).rgb*b.x)*b.y;
}
void fragment(){
	vec2 p=world.xz;
	vec3 field=texture(grass,p*.13).rgb;
	vec3 tar=texture(asphalt,p*.22).rgb*.75;
	vec3 stone=texture(paving,p*.22).rgb*.86;
	float patches=.5+.25*sin(p.x*.015+sin(.02*p.y))+.25*cos(p.y*.018+p.x*.015);
	vec3 base=field*mix(vec3(.50,.62,.56),vec3(.86,.96,.80),patches);
	base=mix(base,stone*.74,smoothstep(1800.,3150.,world.y));
	base=mix(base,vec3(.84,.89,.91),smoothstep(3400.,4250.,world.y));
	vec2 step_px=fwidth(UV)*2048.;
	float zoom=max(step_px.x,step_px.y);
	vec3 zones=zoom<1.2?zone_map(UV):texture(streets,UV).rgb;
	float aa=clamp(zoom*.3,.035,.2);
	vec3 ground=base*(1.-min(1.,zones.g*2.8)*.25);
	ground=mix(ground,stone,smoothstep(.135-aa*.5,.135+aa*.5,zones.r));
	ground=mix(ground,tar,smoothstep(.56-aa,.56+aa,zones.r));
	float wet=smoothstep(.68-aa,.68+aa,zones.g)*(1.-smoothstep(.1,.3,zones.r));
	ground=mix(ground,mix(vec3(.05,.21,.32),vec3(.11,.34,.39),patches),wet);
	vec2 off=UV*size-york;
	vec3 lanes=texture(central,(off+.125)/768.+.5).rgb;
	if(length(off)<340.){
		vec3 special=mix(base,stone,lanes.g);
		special=mix(special,tar,lanes.r);
		special=mix(special,lanes.b>.67?vec3(.95,.61,.16):vec3(.86),min(1.,lanes.b*2.));
		ground=mix(special,ground,smoothstep(324.,340.,length(off)));
	}
	ALBEDO=ground;
	ROUGHNESS=mix(.87,.16,wet);
}
