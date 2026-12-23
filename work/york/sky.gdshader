shader_type sky;
render_mode use_half_res_pass,use_quarter_res_pass;
#include "res://air.gdshaderinc"
// Physically based air (quarter size), clouds with real depth (half size), sun, moon and stars.
uniform float day=1.;
uniform float warm=0.;
uniform float drift=0.;
// 0 clear, .35 fair, 1 fully overcast.
uniform float cloudy=.3;
uniform float flash=0.;
uniform sampler3D puff : repeat_enable,filter_linear_mipmap;
// Moves every frame without making the reflections start over.
global uniform float cloud_shift;
const float LOW=1500.;
const float HIGH=2900.;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float cover_at(vec2 q){
	float c=textureLod(puff,vec3(q*.000052,.31),0.).r*.62+textureLod(puff,vec3(q*.00019,.72),0.).r*.38;
	return smoothstep(mix(.60,.18,cloudy),mix(.78,.50,cloudy),c);
}
float density(vec3 q,bool fine){
	float v=clamp((q.y-LOW)/(HIGH-LOW),0.,1.);
	float c=cover_at(q.xz);
	// Flat bases and rounded tops.
	float d=c*smoothstep(0.,.10,v)*smoothstep(1.,.25,v+(1.-c)*.45);
	if(d<=.01)return 0.;
	float n=textureLod(puff,q*vec3(.00062,.00085,.00062),0.).r;
	if(fine)n=n*.68+textureLod(puff,q*.0023,0.).r*.32;
	return clamp((d-(1.-n)*.62)*2.3,0.,1.);
}
void sky(){
	bool cube=AT_CUBEMAP_PASS;
	vec3 sun=LIGHT0_ENABLED?LIGHT0_DIRECTION:normalize(vec3(.3,.03,.9));
	float vis=smoothstep(0.,.22,day);
	float grey=smoothstep(.45,1.,cloudy);
	vec3 night_air=mix(vec3(.030,.034,.050),vec3(.0065,.010,.024),pow(max(EYEDIR.y,0.),.4));
	if(AT_QUARTER_RES_PASS){
		COLOR=air(EYEDIR,sun,14)*vis;
		ALPHA=1.;
	}else if(AT_HALF_RES_PASS){
		vec3 dir=EYEDIR;
		vec3 col=vec3(0.);
		float left=1.;
		if(dir.y>.012){
			float k=1./(dir.y+.035);
			// Low clouds are seen through far more air, so they get more steps.
			int steps=cube?8:26+int(26.*pow(1.-dir.y,5.));
			float t=LOW*k;
			float seg=(HIGH-LOW)*k/float(steps);
			float jitter=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
			t+=seg*(cube?.5:mix(.35+.3*jitter,jitter,smoothstep(.30,.06,dir.y)));
			float mu=dot(dir,sun);
			float ph=mix(.62/pow(1.36-1.2*mu,1.5)*.36,.22,.45)+.10;
			vec3 beam=sunlight(max(sun.y,.02))*vis*mix(6.2,2.0,grey);
			vec3 fill=mix(vec3(.016,.019,.028),mix(vec3(.40,.52,.74),vec3(.46,.40,.46),warm),vis)*mix(1.,.80,grey);
			vec2 wind=vec2(cloud_shift*6.,cloud_shift*2.2)*1000.;
			for(int i=0;i<steps;i++){
				vec3 q=vec3(dir.x*t,LOW+(t*(dir.y+.035)-LOW),dir.z*t);
				q.xz+=wind;
				float d=density(q,!cube&&t<16000.);
				if(d>.005){
					float s=0.;
					for(int j=1;j<=3;j++)s+=density(q+sun*float(j*j)*70.,false)*float(2*j-1)*70.;
					float a=1.-exp(-d*seg*.0042/max(k*.16,1.));
					float v=clamp((q.y-LOW)/(HIGH-LOW),0.,1.);
					// Direct light, its powdery edge, and light from the sky above.
					float lit=exp(-s*.0125)+.22*exp(-s*.0026);
					vec3 c=beam*lit*ph*(1.-.45*exp(-d*7.))+fill*(.42+.58*v);
					col+=left*a*c;
					left*=1.-a;
					if(left<.02)break;
				}
				t+=seg;
			}
			// High thin ice cloud.
			vec2 w=dir.xz/(dir.y+.06)*7600.+wind*.6;
			float ice=textureLod(puff,vec3(w*vec2(.000028,.00011),.15),0.).r*.6+textureLod(puff,vec3(w*vec2(.00009,.00031),.5),0.).r*.4;
			ice=smoothstep(.50,.80,ice)*.42*(1.-grey);
			col+=left*ice*(beam*ph*.42+fill*.7);
			left*=1.-ice;
			float haze=smoothstep(.02,.21,dir.y);
			col*=haze;
			left=mix(1.,left,haze);
		}
		COLOR=col/max(1.-left,.001);
		ALPHA=1.-left;
	}else{
		vec3 c=QUARTER_RES_COLOR.rgb+night_air;
		c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(.92,.98,1.05)*.92,grey*.88);
		if(EYEDIR.y<0.)c*=mix(vec3(1.),vec3(.46,.41,.35),smoothstep(0.,-.22,EYEDIR.y));
		float dark=1.-smoothstep(0.,.5,day);
		if(dark>0.&&EYEDIR.y>.01&&!cube){
			vec2 g=EYEDIR.xz/(1.+EYEDIR.y)*420.;
			float pick=h(floor(g));
			float star=step(.9965,pick)*smoothstep(.42,.0,length(fract(g)-.5))*(.15+1.3*pow(h(floor(g)+3.),4.));
			vec3 tone=mix(vec3(1.,.82,.66),vec3(.72,.83,1.),h(floor(g)+9.));
			c+=tone*star*dark*smoothstep(.01,.25,EYEDIR.y);
			vec3 m=normalize(vec3(.45,.55,-.7));
			float md=dot(EYEDIR,m);
			float disc=smoothstep(.99994,.99996,md);
			vec3 mx=normalize(cross(m,vec3(0.,1.,0.)));
			vec2 face=vec2(dot(EYEDIR,mx),dot(EYEDIR,cross(mx,m)))*110.;
			float seas=textureLod(puff,vec3(face*.45,.4),0.).r;
			c+=(vec3(1.5,1.46,1.34)*disc*(.55+.75*smoothstep(.35,.65,seas))+vec3(.05,.06,.085)*pow(max(md,0.),420.))*dark;
		}
		if(LIGHT0_ENABLED&&!cube&&EYEDIR.y>-.01){
			// Real apparent size, slightly enlarged by glare; darker towards the rim.
			float r=acos(clamp(dot(EYEDIR,sun),-1.,1.))/.0060;
			vec3 beam=sunlight(max(sun.y,.02))*vis*(1.-grey*.985);
			float disc=smoothstep(1.06,.92,r)*(.45+.55*sqrt(max(1.-r*r,0.)));
			c+=beam*(disc*60.+.55*exp(-r*.32)+.10*exp(-r*.055));
		}
		vec4 cloud=HALF_RES_COLOR;
		c=mix(c,cloud.rgb,clamp(cloud.a,0.,1.));
		c+=vec3(.55,.62,.85)*flash*(.35+cloud.a);
		COLOR=clamp(c,vec3(.0001),vec3(60.));
	}
}
