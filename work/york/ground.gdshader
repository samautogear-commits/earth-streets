shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D streets : filter_linear_mipmap_anisotropic,repeat_disable;
global uniform float rain_wet;
global uniform float snow_cover;
global uniform vec4 seasons;
varying vec3 world;
varying vec2 lake;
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
// Two shifted copies blended along slow noise, so a scan never repeats visibly.
void shifts(vec2 p,out vec2 a,out vec2 b,out float f){
	float l=soft(p*.21)*9.+soft(p*.83)*1.5;
	float i=floor(l);
	f=smoothstep(.25,.75,l-i);
	a=sin(vec2(3.1,7.3)*i)*3.7;
	b=sin(vec2(3.1,7.3)*(i+1.))*3.7;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;lake=UV2;}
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
#include "res://cuts.gdshaderinc"
void fragment(){
 if(excavated(world-vec3(0.,.5,0.))) discard;
	vec2 p=world.xz;
	vec3 leafy=texture(grass,p*.42).rgb;
	float broad=dot(texture(grass,p.yx*.047).rgb,vec3(.3,.6,.1));
	vec3 field=leafy*(.62+broad*1.35);
	float wear=.5+.3*sin(p.x*.11+sin(p.y*.07)*2.)*sin(p.y*.13+p.x*.03)+.2*sin(p.x*.9)*sin(p.y*.8);
	vec2 step_px=fwidth(UV)*2048.;
	float zoom=max(step_px.x,step_px.y);
	vec3 zones=zoom<1.2?zone_map(UV):texture(streets,UV).rgb;
	float aa=clamp(zoom*.3,.035,.2);
	float hard=smoothstep(.135-aa*.5,.135+aa*.5,zones.r);
	float road=smoothstep(.56-aa,.56+aa,zones.r);
	float away=length(VERTEX);
	float fine=1.-smoothstep(28.,85.,away);
	vec2 dx=dFdx(p);vec2 dy=dFdy(p);
	vec4 rt=vec4(.5,.5,.85,.5);
	vec4 rs=rt;
	float age=soft(p*.045)*.5+soft(p*.31+3.)*.3+soft(p*1.7)*.2;
	vec3 tar=vec3(.10);
	float seal=0.;
	float iron=0.;
	if(road>.004){
		vec2 a;vec2 b;float f;
		shifts(p,a,b,f);
		vec2 g=p*.42;
		tar=mix(textureGrad(asphalt,g+a,dx*.42,dy*.42).rgb,textureGrad(asphalt,g+b,dx*.42,dy*.42).rgb,f);
		if(fine>.01)rt=mix(textureGrad(asphalt_relief,g+a,dx*.42,dy*.42),textureGrad(asphalt_relief,g+b,dx*.42,dy*.42),f);
		tar=mix(vec3(dot(tar,vec3(.33))),tar,.6)*mix(.40,.80,wear*.3+age*.7);
		// Square repairs: newer, darker tar with a sealed edge.
		vec2 cell=floor(p/11.);
		float turn=rnd(cell+4.)*3.14;
		vec2 q=(fract(p/11.)-.5)*11.;
		q=vec2(q.x*cos(turn)-q.y*sin(turn),q.x*sin(turn)+q.y*cos(turn));
		vec2 size=vec2(.7+2.2*rnd(cell+1.),.6+1.1*rnd(cell+2.));
		float e=max(abs(q.x)-size.x,abs(q.y)-size.y)+(soft(p*3.1)-.5)*.10;
		float soft_px=max(zoom*.02,.02);
		float has=step(.60,rnd(cell+9.));
		tar=mix(tar,tar*mix(.60,.74,rnd(cell+3.)),has*smoothstep(soft_px,-soft_px,e));
		seal=has*smoothstep(.045+soft_px,.02,abs(e))*.8;
		// Cracks filled with a thin wandering line of bitumen.
		// Dividing by the slope keeps the line one width instead of pooling.
		vec2 w=p+vec2(soft(p*1.3),soft(p*1.3+9.))*.5;
		vec2 lq=w*vec2(.085,.05)+31.;
		float here=soft(lq)-.5;
		vec2 grade=vec2(soft(lq+vec2(.02,0.)),soft(lq+vec2(0.,.02)))-.5-here;
		float line=abs(here)/max(length(grade*vec2(.085,.05))/.02,.012);
		seal=max(seal,smoothstep(.034,.016,line)*smoothstep(.50,.60,soft(p*.06+13.))*(1.-smoothstep(25.,60.,away)));
		tar=mix(tar,vec3(.016,.016,.017),seal*.85);
		// Manhole covers.
		vec2 mc=floor(p/27.);
		vec2 mq=(fract(p/27.)-.25-.5*vec2(rnd(mc+17.),rnd(mc+23.)))*27.;
		float mr=length(mq);
		if(mr<.62&&road>.97&&away<90.){
			float rim=smoothstep(.50,.47,mr)-smoothstep(.40,.385,mr);
			vec2 stud=abs(fract(mq*11.)-.5);
			float plate=smoothstep(.385,.375,mr);
			iron=smoothstep(.49,.475,mr);
			tar=mix(tar*mix(1.,.62,smoothstep(.62,.5,mr)),vec3(.085,.078,.072)*(.7+.6*soft(p*9.)),iron);
			tar*=1.-.75*smoothstep(.014,.004,abs(mr-.385));
			tar*=1.+plate*(step(.30,max(stud.x,stud.y))*.45-.18);
			if(plate>.5)rt=vec4(vec2(.5)+(step(vec2(.30),stud)-.5)*sign(fract(mq*11.)-.5)*.34,.44,.6);
			else if(iron>.5)rt=vec4(.5,.5,.42,.6);
		}
	}
	// Old oil and tyre dirt.
	tar*=1.-.30*smoothstep(.62,.80,soft(p*.42+20.)*.65+soft(p*2.1)*.35);
	// Every slab shows a different part of the scan; the joints always line up.
	vec2 sq=p*.66;
	vec2 slab=floor(sq);
	float pick=floor(rnd(slab)*9.);
	vec2 suv=(vec2(mod(pick,3.),floor(pick/3.))+fract(sq))/3.;
	vec3 stone=textureGrad(paving,suv,dx*.22,dy*.22).rgb;
	if(fine>.01&&hard>.004)rs=textureGrad(paving_relief,suv,dx*.22,dy*.22);
	stone=mix(vec3(dot(stone,vec3(.33))),stone,.8)*vec3(1.,.98,.94)*mix(.62,.98,soft(p*.12+5.)*.6+soft(p*.9)*.4);
	stone*=mix(1.,.86+.28*rnd(slab+5.),.8);
	// Chewing gum, drips and grime along the joints.
	stone*=1.-.35*smoothstep(.90,.95,soft(p*8.3+3.))*fine;
	stone*=1.-.28*smoothstep(.58,.80,soft(p*.55+41.)*.6+soft(p*2.6)*.4);
	vec3 fallen=texture(litter,p*.31).rgb;
	float patches=.5+.25*sin(p.x*.015+sin(.02*p.y))+.25*cos(p.y*.018+p.x*.015);
	vec3 base=field*mix(vec3(.52,.54,.46),vec3(.70,.69,.54),patches);
	// Lawns are never one green: dry straw, clover and worn earth.
	float dry=soft(p*.13+2.)*.55+soft(p*.7)*.45;
	base=mix(vec3(dot(base,vec3(.3,.6,.1))),base,.74);
	base=mix(base,base*vec3(1.30,1.06,.80),smoothstep(.48,.85,dry)*.6);
	// Bare spots with old leaves, from a scan.
	base=mix(base,fallen*vec3(.52,.46,.36)*(.7+broad),smoothstep(.70,.88,soft(p*.23+11.)*.6+soft(p*1.3)*.4)*.55);
	// Seasons: bright new grass with flowers, tired yellow grass under fallen leaves, brown winter turf.
	base*=mix(vec3(1.),vec3(.94,1.16,.80),seasons.x);
	float speck=soft(p*7.3)*.5+soft(p*17.1)*.5;
	base=mix(base,mix(vec3(.80,.72,.14),vec3(.78,.76,.74),step(.5,soft(p*.4+3.)))*(.5+speck),seasons.x*smoothstep(.775,.80,speck)*smoothstep(.45,.65,soft(p*.19+71.))*(1.-smoothstep(12.,40.,away)));
	base=mix(base,base*vec3(1.22,1.0,.72),seasons.z*.8);
	base=mix(base,vec3(dot(base,vec3(.3,.6,.1)))*vec3(1.28,1.08,.80),seasons.w*.75);
	float leafy1=smoothstep(.40,.74,soft(p*.31+17.)*.55+soft(p*1.9)*.45);
	vec3 leaf1=fallen*mix(vec3(1.35,.72,.30),vec3(1.25,.98,.40),soft(p*2.3+5.))*(.75+.6*speck);
	base=mix(base,leaf1,leafy1*(seasons.z*.88+seasons.w*.25));
	base=mix(base,stone*.74,smoothstep(1800.,3150.,world.y));
	base=mix(base,vec3(.84,.89,.91),smoothstep(3400.,4250.,world.y));
	vec3 ground=base*(1.-min(1.,zones.g*2.8)*.25);
	ground=mix(ground,stone,smoothstep(.135-aa*.5,.135+aa*.5,zones.r));
	ground=mix(ground,tar,smoothstep(.56-aa,.56+aa,zones.r));
	// Leaves blown against the kerbs and over the pavements.
	float blown=smoothstep(.60,.80,soft(p*7.9+23.)*.45+soft(p*3.7)*.25+soft(p*.12)*.34-road*.16*smoothstep(.60,.85,zones.r))*hard*seasons.z;
	ground=mix(ground,leaf1*.9,blown*.8*(1.-smoothstep(45.,90.,away)));
	float wet=smoothstep(.68-aa,.68+aa,zones.g)*(1.-smoothstep(.1,.3,zones.r));
	// Under a real sheet of water the ground shows its bed: sand and pebbles, darker with depth.
	float bed=wet*step(.9,lake.x);
	wet-=bed;
	bed=max(bed,smoothstep(.02,.25,lake.y)*step(.9,lake.x));
	vec3 sand=mix(vec3(.33,.27,.19),vec3(.20,.18,.14),soft(p*.35)*.6+soft(p*2.1)*.4)*(.72+.5*soft(p*11.));
	float caustic=pow(clamp(1.-abs(soft(p*.9+TIME*.35)-soft(p*.9-TIME*.3+5.))*1.6,0.,1.),9.);
	sand*=mix(1.,.45,smoothstep(.0,.3,lake.y));
	sand*=exp(-lake.y*vec3(.34,.16,.13))*(1.+caustic*.8*smoothstep(.1,.5,lake.y)*(1.-smoothstep(2.,5.,lake.y)));
	ground=mix(ground,sand,bed);
	ground=mix(ground,mix(vec3(.05,.21,.32),vec3(.11,.34,.39),patches),wet);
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
		ground=mix(ground,vec3(.40,.43,.48)*(.80+.20*drift),clamp(s,0.,.96));
		rough=mix(rough,.8,s);
	}
	// Relief of the surface itself, fading out before it could shimmer.
	if(fine>.01){
		vec4 rg=texture(grass_relief,p*.42);
		vec2 k=mix(mix(slope(rg)*1.1,slope(rs)*1.0,hard),slope(rt)*mix(1.25,.2,seal),road)*fine*(1.-wet)*(1.-pool)*(1.-snow_cover*.8);
		NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(k.x,1.,k.y)+(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz-vec3(0.,1.,0.)),0.)).xyz);
		float hh=mix(mix(rg.a,rs.a,hard),rt.a,road);
		AO=mix(1.,.45+.55*smoothstep(.2,.62,hh),fine*(1.-pool)*(1.-wet));
		AO_LIGHT_AFFECT=.3;
		rough=mix(rough,min(rough,mix(mix(.95,rs.b,hard),rt.b,road)),fine*(1.-rain_wet));
	}
	rough=mix(rough,.34,seal*.7*road*(1.-pool));
	METALLIC=iron*road*.75*(1.-snow_cover);
	SPECULAR=mix(mix(.08,.36,hard),.5,max(rain_wet,pool));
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
	// Real lawns are duller than they seem.
	float green=smoothstep(.0,.06,ground.g-max(ground.r,ground.b)*.98);
	ALBEDO=mix(ground,mix(vec3(dot(ground,vec3(.3,.59,.11))),ground,.76)*vec3(.93,1.,.98),green);
	ROUGHNESS=rough;
}
