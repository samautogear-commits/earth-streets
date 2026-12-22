shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D streets : filter_linear_mipmap_anisotropic,repeat_disable;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 world;
#include "res://relief.gdshaderinc"
// Slope of a few crossing waves.
vec2 ripple(vec2 p,float t){
	vec2 s=vec2(0.);
	vec2 d=vec2(.80,.60);
	float k=.21;
	float a=.055;
	for(int i=0;i<6;i++){
		s+=d*cos(dot(d,p)*k+t*sqrt(9.8*k)*.55)*a;
		d=mat2(vec2(-.42,.907),vec2(-.907,-.42))*d;
		k*=1.73;
		a*=.86;
	}
	return s;
}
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
	vec3 leafy=texture(grass,p*.42).rgb;
	float broad=dot(texture(grass,p.yx*.047).rgb,vec3(.3,.6,.1));
	vec3 field=leafy*(.62+broad*1.35);
	float wear=.5+.3*sin(p.x*.11+sin(p.y*.07)*2.)*sin(p.y*.13+p.x*.03)+.2*sin(p.x*.9)*sin(p.y*.8);
	vec3 grit=texture(asphalt,p*.71).rgb*.6+texture(asphalt,p.yx*.17).rgb*.4;
	float age=soft(p*.045)*.5+soft(p*.31+3.)*.3+soft(p*1.7)*.2;
	vec3 tar=vec3(dot(grit,vec3(.33)));
	tar=mix(tar,grit,.35)*mix(.40,.66,wear*.35+age*.65);
	// Old oil and tyre dirt.
	tar*=1.-.30*smoothstep(.62,.80,soft(p*.42+20.)*.65+soft(p*2.1)*.35);
	vec3 stone=texture(paving,p*.22).rgb;
	stone=mix(vec3(dot(stone,vec3(.33))),stone,.8)*vec3(1.,.98,.94)*mix(.50,.72,soft(p*.12+5.)*.6+soft(p*.9)*.4);
	stone*=mix(1.,.90+.2*rnd(floor(p*.66)),.8);
	float patches=.5+.25*sin(p.x*.015+sin(.02*p.y))+.25*cos(p.y*.018+p.x*.015);
	vec3 base=field*mix(vec3(.52,.54,.46),vec3(.70,.69,.54),patches);
	// Lawns are never one green: dry straw, clover and worn earth.
	float dry=soft(p*.13+2.)*.55+soft(p*.7)*.45;
	base=mix(vec3(dot(base,vec3(.3,.6,.1))),base,.74);
	base=mix(base,base*vec3(1.30,1.06,.80),smoothstep(.48,.85,dry)*.6);
	base=mix(base,vec3(.115,.088,.060)*(.7+broad*1.6),smoothstep(.70,.88,soft(p*.23+11.)*.6+soft(p*1.3)*.4)*.55);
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
	float hard=smoothstep(.135-aa*.5,.135+aa*.5,zones.r);
	float road=smoothstep(.56-aa,.56+aa,zones.r);
	float away=length(VERTEX);
	// Rain darkens everything and leaves puddles on the hard ground.
	float pool=0.;
	if(rain_wet>.01){
		pool=smoothstep(.62,.40,soft(p*.23)*.7+soft(p*.9)*.3)*hard*smoothstep(.25,.9,rain_wet)*(1.-wet);
		ground*=mix(1.,mix(.72,.50,hard),rain_wet*(1.-wet));
		ground=mix(ground,ground*.45,pool);
	}
	float rough=mix(mix(.87,mix(.70,.32,hard),rain_wet),.05,pool);
	if(snow_cover>.01){
		float drift=soft(p*.6)*.6+soft(p*2.7)*.4;
		float tracks=road*smoothstep(.2,.8,soft(p*.35))*.55;
		float s=smoothstep(1.-snow_cover*1.3,1.15-snow_cover*1.1,drift*.35+.55-tracks-road*.12)*(1.-wet);
		ground=mix(ground,vec3(.80,.84,.90)*(.93+.07*drift),clamp(s,0.,.96));
		rough=mix(rough,.8,s);
	}
	// Relief of the surface itself, fading out before it could shimmer.
	float fine=1.-smoothstep(28.,85.,away);
	if(fine>.01){
		vec4 rt=texture(asphalt_relief,p*.71);
		vec4 rs=texture(paving_relief,p*.22);
		vec4 rg=texture(grass_relief,p*.42);
		vec2 k=mix(mix(slope(rg)*1.1,slope(rs)*.8,hard),slope(rt)*.95,road)*fine*(1.-wet)*(1.-pool)*(1.-snow_cover*.8);
		NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(k.x,1.,k.y)+(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz-vec3(0.,1.,0.)),0.)).xyz);
		float hh=mix(mix(rg.a,rs.a,hard),rt.a,road);
		AO=mix(1.,.45+.55*smoothstep(.2,.62,hh),fine*(1.-pool)*(1.-wet));
		AO_LIGHT_AFFECT=.3;
		rough=mix(rough,min(rough,mix(mix(.95,rs.b,hard),rt.b,road)),fine*(1.-rain_wet));
	}
	SPECULAR=mix(mix(.08,.30,hard),.5,max(rain_wet,pool));
	if(wet>.01){
		float t=TIME;
		float calm=1./(1.+away*.012);
		vec2 slope=ripple(p,t)*(.25+.75*calm);
		slope+=(vec2(soft(p*1.9+t*.7),soft(p*1.9-t*.6+9.))-.5)*.09*calm;
		vec3 n=normalize(vec3(-slope.x,1.,-slope.y));
		NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(n,0.)).xyz,wet));
		float face_on=max(dot(normalize(NORMAL),VIEW),0.);
		vec3 deep=mix(vec3(.018,.075,.105),vec3(.03,.13,.15),soft(p*.01));
		// Pale shallows and foam where the water meets the bank.
		float shore=1.-smoothstep(.68,.99,zones.g);
		deep=mix(deep,vec3(.10,.24,.22),shore*.7);
		float foam=smoothstep(.56,.72,soft(p*.8+vec2(t*.25,0.))*.55+soft(p*2.6-t*.3)*.45)*shore;
		foam+=smoothstep(.17,.23,length(slope))*.35*calm;
		ground=mix(ground,mix(deep,vec3(.72,.78,.79),clamp(foam,0.,.8)),wet);
		rough=mix(rough,mix(.06,.5,clamp(foam,0.,1.))+.10*(1.-calm),wet);
		SPECULAR=mix(SPECULAR,.62,wet);
		ground*=mix(1.,.55+.45*face_on,wet);
	}
	ALBEDO=ground;
	ROUGHNESS=rough;
}
