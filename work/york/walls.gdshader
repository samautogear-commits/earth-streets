shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
// COLOR.b picks the surface: low = city facade, middle = house siding, high = roof.
uniform sampler2D facade : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D facade_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float night;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 facing;
varying float flat_up;
varying vec2 plan;
varying vec3 at;
#include "res://room.gdshaderinc"
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;flat_up=NORMAL.y;plan=VERTEX.xz;at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float inside(vec2 d,vec2 size,vec2 aa){
	vec2 s=smoothstep(size+aa,size-aa,d);
	return s.x*s.y;
}
void fragment(){
	vec3 N=normalize(facing);
	NORMAL=N;
	vec3 pane;
	vec3 lit=vec3(0.);
	float gloss=0.;
	float shine=.72;
	float spec=.28;
	float away=length(VERTEX);
	float close=1.-smoothstep(90.,190.,away);
	vec2 m=vec2(at.x+at.z,at.y);
	vec3 t;vec3 b;
	across(VERTEX,UV,N,t,b);
	float occ=1.;
	if(COLOR.b>.65){
		vec3 roof=texture(paving,UV*.15).rgb;
		vec3 tone=mix(vec3(.20,.21,.23),vec3(.44,.31,.25),smoothstep(.3,.6,COLOR.r));
		float show=clamp(1.-fwidth(UV.y)*5.,0.,1.);
		float course=fract(UV.y*2.7);
		float rows=.80+.22*smoothstep(0.,.22,course);
		float tab=.90+.2*rnd(vec2(floor(UV.x*3.3+.5*mod(floor(UV.y*2.7),2.)),floor(UV.y*2.7)));
		pane=roof*tone*mix(1.,rows*tab,show*step(flat_up,.985));
		pane*=.80+.36*soft(plan*.16);
		// Old rain marks on flat roofs.
		pane*=mix(1.,.72+.4*soft(plan*.55+3.),smoothstep(.97,.99,flat_up));
		shine=.93;
	}else if(COLOR.b>.2||COLOR.r<.25){
		bool home=COLOR.b>.2;
		vec2 cell=home?vec2(2.9,2.85):vec2(3.33,3.04);
		vec2 aa=fwidth(UV/cell)*.75+.0005;
		float far=clamp(max(aa.x,aa.y)*2.4,0.,1.);
		vec2 cu=fract(UV/cell);
		vec2 id=floor(UV/cell)+floor(COLOR.g*97.)+floor(COLOR.r*31.);
		vec2 d=abs(cu-.5);
		vec2 half_trim=home?vec2(.21,.25):vec2(.28,.29);
		vec2 half_glass=home?vec2(.18,.22):vec2(.25,.266);
		vec3 wall=texture(brick,UV*.5).rgb*.96;
		wall=mix(vec3(dot(wall,vec3(.3,.59,.11))),wall,.80);
		vec4 r=texture(brick_relief,UV*.5);
		vec2 s=slope(r)*.9;
		shine=r.b;
		occ=.62+.38*smoothstep(.15,.6,r.a);
		if(home&&COLOR.r>.3){
			vec3 paint=COLOR.r<.5?vec3(.80,.78,.72):(COLOR.r<.7?vec3(.50,.57,.61):(COLOR.r<.85?vec3(.70,.62,.48):vec3(.44,.50,.42)));
			// Overlapping boards: each one leans out and shades the one below.
			float board=fract(UV.y*5.5);
			float show=1.-clamp(fwidth(UV.y)*9.,0.,1.);
			wall=paint*mix(.97,.62+.40*smoothstep(0.,.13,board),show);
			s=vec2(0.,mix(0.,.22-.95*smoothstep(.12,.0,board),show));
			shine=.62;
			occ=1.;
		}
		float trim=inside(d,half_trim,aa);
		float glass=inside(d,half_glass,aa);
		float bars=max(smoothstep(.012+aa.x,.012,d.x),smoothstep(.009+aa.y,.009,abs(d.y-(home?0.:.143))));
		float clear=glass*(1.-bars);
		// The wall stands proud of the window: shade its upper and side edges.
		float reveal=1.-.55*trim*smoothstep(half_trim.y-.055,half_trim.y,.5-cu.y)-.22*trim*smoothstep(half_trim.x-.03,half_trim.x,d.x);
		// Dirt washed down from the sill.
		float below=smoothstep(half_trim.x+.03,half_trim.x-.05,d.x)*smoothstep(half_trim.y,half_trim.y+.02,cu.y-.5)*smoothstep(.5,half_trim.y,cu.y-.5);
		wall*=1.-below*.22*soft(vec2(UV.x*6.,UV.y*.4));
		float on=step(.60,dice(id));
		vec3 warm=mix(vec3(1.,.62,.30),vec3(1.,.80,.55),dice(id+7.));
		float bulb=.28+1.05*pow(dice(id+2.),1.6);
		vec3 deep=vec3(.030,.042,.050);
		vec3 shown=warm*.55;
		if(clear>.01&&away<150.&&far<.6){
			vec3 v=-VIEW;
			vec3 ray=vec3(dot(v,t)/cell.x,dot(v,b)/cell.y,dot(v,N)/3.4);
			float g;
			vec3 inn=room(cu,ray,id,g);
			// Curtains or a blind just behind the glass.
			float w=dice(id+11.);
			vec2 near_at=cu+ray.xy/max(abs(ray.z),.05)*.035;
			float drape=smoothstep(half_glass.x*(.35+w*.8),half_glass.x*(.35+w*.8)+.012,abs(near_at.x-.5));
			float blind=step(.72,dice(id+23.))*step(near_at.y,.5-half_glass.y+half_glass.y*2.*(.25+.5*w));
			float cloth=max(drape,blind);
			vec3 fabric=mix(vec3(.66,.63,.57),vec3(.42,.46,.50),step(.6,w))*(.84+.16*sin(near_at.x*(blind>.5?0.:190.))+blind*.12*sin(near_at.y*330.));
			deep=mix(inn*.10*g,fabric*.34,cloth);
			shown=mix(inn*warm*g*1.55,fabric*warm*.62,cloth);
		}
		vec3 sharp=mix(wall,vec3(.74,.73,.69),trim)*reveal;
		sharp=mix(sharp,mix(deep,vec3(.74,.73,.69),bars),glass);
		lit=mix(shown*clear,warm*.20,far)*on*bulb;
		gloss=clear*(1.-far*.6);
		pane=mix(sharp,mix(wall,vec3(.17,.20,.22),home?.18:.34),far);
		s*=1.-trim;
		// Each pane sits very slightly differently, so reflections break up from window to window.
		vec2 lean=(vec2(dice(id+31.),dice(id+37.))-.5)*.030;
		s=mix(s,lean,clear);
		NORMAL=normalize(N+(t*s.x+b*s.y)*mix(.35,1.,close));
	}else{
		vec2 id=vec2(step(.5,COLOR.r),step(.5,fract(COLOR.r*2.)));
		vec2 coord=fract(UV/16.);
		vec2 at_uv=(id+coord*.983+.008)*.5;
		vec2 gx=dFdx(UV)/32.;vec2 gy=dFdy(UV)/32.;
		pane=textureGrad(facade,at_uv,gx,gy).rgb;
		vec4 r=textureGrad(facade_relief,at_uv,gx,gy);
		vec2 pick=floor(coord*vec2(5.,4.))+floor(UV/16.)*vec2(5.,4.)+floor(COLOR.g*97.);
		float glass=r.a;
		vec2 s=slope(r)*.9;
		vec2 lean=(vec2(dice(pick+31.),dice(pick+37.))-.5)*.026;
		s=mix(s,lean,glass*step(.8,glass));
		NORMAL=normalize(N+(t*s.x+b*s.y)*mix(.3,1.,close));
		shine=r.b;
		float tower=1.-abs(id.x-id.y);
		vec3 warm=mix(mix(vec3(1.,.66,.36),vec3(1.,.82,.60),dice(pick+3.)),vec3(.86,.93,1.),step(.70,dice(pick+4.))*tower);
		// Only the glass lights up, showing the room painted behind it.
		lit=warm*step(.56,dice(pick))*glass*(.10+pow(dot(pane,vec3(.33)),.75)*1.7)*(.25+1.15*pow(dice(pick+2.),1.6));
		pane=mix(mix(vec3(dot(pane,vec3(.3,.59,.11))),pane,.84),pane*mix(.55,.42,tower),glass);
		gloss=glass;
	}
	pane*=mix(.62,1.08,COLOR.g);
	if(COLOR.b<=.65){
		// Weather: broad patches, streaks and a grubby foot.
		float age=soft(m*vec2(.09,.06))*.6+soft(m*vec2(.6,.13)+5.)*.4;
		float streak=soft(m*vec2(1.9,.09)+11.);
		pane*=mix(1.,mix(.82,1.10,age)*mix(.90,1.03,streak),1.-gloss);
	}
	pane*=mix(1.,.76,rain_wet*(1.-gloss));
	shine=mix(shine,shine*.6,rain_wet*(1.-gloss));
	float cap=smoothstep(.3,.6,flat_up)*smoothstep(0.,.55,snow_cover)*(.86+.14*sin(plan.x*1.7)*sin(plan.y*1.3));
	pane=mix(pane,vec3(.82,.86,.92),cap);
	ALBEDO=pane;
	EMISSION=lit*night*.70;
	AO=mix(occ,1.,gloss);
	AO_LIGHT_AFFECT=.35;
	ROUGHNESS=mix(shine,.045,gloss);
	SPECULAR=mix(spec,.85,gloss);
	METALLIC=0.;
}
