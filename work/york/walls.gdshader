shader_type spatial;
render_mode cull_disabled;
// COLOR.b picks the surface: low = city facade, middle = house siding, high = roof.
uniform sampler2D facade : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float night;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 facing;
varying vec3 spot;
varying float flat_up;
varying vec2 plan;
float dice(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;spot=floor(VERTEX*.07+NORMAL*3.);flat_up=NORMAL.y;plan=VERTEX.xz;}
float inside(vec2 d,vec2 size,vec2 aa){
	vec2 s=smoothstep(size+aa,size-aa,d);
	return s.x*s.y;
}
void fragment(){
	NORMAL=normalize(facing);
	vec3 pane;
	vec3 lit=vec3(0.);
	float gloss=0.;
	float shine=.72;
	if(COLOR.b>.65){
		vec3 roof=texture(paving,UV*.15).rgb;
		vec3 tone=mix(vec3(.20,.21,.23),vec3(.50,.33,.25),smoothstep(.3,.6,COLOR.r));
		float rows=.93+.07*sin(UV.y*17.);
		pane=roof*tone*mix(1.,rows,clamp(1.-fwidth(UV.y)*5.,0.,1.));
		shine=.9;
	}else if(COLOR.b>.2||COLOR.r<.25){
		bool home=COLOR.b>.2;
		vec2 cell=home?vec2(2.9,2.85):vec2(3.33,3.04);
		vec2 aa=fwidth(UV/cell)*.75+.0005;
		float far=clamp(max(aa.x,aa.y)*2.4,0.,1.);
		vec2 d=abs(fract(UV/cell)-.5);
		vec3 wall=texture(brick,UV*.25).rgb*.92;
		if(home&&COLOR.r>.3){
			vec3 paint=COLOR.r<.5?vec3(.86,.84,.78):(COLOR.r<.7?vec3(.62,.69,.72):(COLOR.r<.85?vec3(.80,.72,.57):vec3(.55,.61,.52)));
			float lap=mix(.9+.1*smoothstep(.0,.25,fract(UV.y*5.5)),.97,clamp(fwidth(UV.y)*9.,0.,1.));
			wall=paint*lap;
		}
		float trim=inside(d,home?vec2(.21,.25):vec2(.28,.29),aa);
		float glass=inside(d,home?vec2(.18,.22):vec2(.25,.266),aa);
		float bars=max(smoothstep(.012+aa.x,.012,d.x),smoothstep(.009+aa.y,.009,abs(d.y-(home?0.:.143))));
		vec3 sharp=mix(wall,vec3(.82,.81,.77),trim);
		sharp=mix(sharp,mix(vec3(.075,.13,.165),vec3(.82,.81,.77),bars),glass);
		float on=step(.52,dice(floor(UV/cell)+floor(COLOR.g*97.)+floor(COLOR.r*31.)));
		lit=mix(vec3(1.,.62,.30),vec3(1.,.80,.55),dice(floor(UV/cell)+7.))*on*mix(glass*(1.-bars),.22,far);
		gloss=glass*(1.-bars)*(1.-far);
		pane=mix(sharp,mix(wall,vec3(.22,.25,.27),home?.18:.3),far);
	}else{
		vec2 id=vec2(step(.5,COLOR.r),step(.5,fract(COLOR.r*2.)));
		vec2 coord=fract(UV/16.);
		pane=textureGrad(facade,(id+coord*.983+.008)*.5,dFdx(UV)/32.,dFdy(UV)/32.).rgb;
		shine=.48;
		vec2 room=floor(UV/vec2(3.2,4.));
		float dark_glass=smoothstep(.34,.16,dot(pane,vec3(.33)));
		lit=mix(vec3(1.,.68,.38),vec3(1.,.80,.56),dice(room+3.))*step(.5,dice(room+floor(COLOR.g*97.)))*dark_glass*(.22+pane*2.2);
		gloss=dark_glass*.8;
	}
	pane*=mix(.57,1.14,COLOR.g);
	pane*=mix(1.,.76,rain_wet);
	shine=mix(shine,shine*.55,rain_wet*step(.3,flat_up));
	float cap=smoothstep(.3,.6,flat_up)*smoothstep(0.,.55,snow_cover)*(.86+.14*sin(plan.x*1.7)*sin(plan.y*1.3));
	pane=mix(pane,vec3(.82,.86,.92),cap);
	ALBEDO=pane;
	EMISSION=lit*night*.5;
	ROUGHNESS=mix(shine,.07,gloss);
	METALLIC=gloss*.45;
}
