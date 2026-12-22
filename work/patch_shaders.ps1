. "$PSScriptRoot\patchlib.ps1"
$globals="global uniform float rain_wet;`nglobal uniform float snow_cover;`n"
Read-Source 'project.godot'
Set-Part "eye={" "rain_wet={`n`"type`": `"float`",`n`"value`": 0.0`n}`nsnow_cover={`n`"type`": `"float`",`n`"value`": 0.0`n}`neye={"
Set-Part 'config/name="Earth Streets 2027"' 'config/name="Earth Streets 2028"'
Save-Source 'project.godot'

Read-Source 'ground.gdshader'
Set-Part "varying vec3 world;`n" ($globals+@'
varying vec3 world;
float grain(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float soft(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y);}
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

'@)
Set-Part "	ALBEDO=ground;`n	ROUGHNESS=mix(.87,.16,wet);" @'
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
		SPECULAR=mix(.5,.62,wet);
		ground*=mix(1.,.55+.45*face_on,wet);
	}
	ALBEDO=ground;
	ROUGHNESS=rough;
'@.TrimEnd()
Save-Source 'ground.gdshader'

Read-Source 'marks.gdshader'
$script:text=@'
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
'@.Replace("`r`n","`n")
Save-Source 'marks.gdshader'

Read-Source 'walls.gdshader'
Set-Part "global uniform float night;`n" ("global uniform float night;`n"+$globals)
Set-Part "varying vec3 spot;`n" "varying vec3 spot;`nvarying float flat_up;`nvarying vec2 plan;`n"
Set-Part "spot=floor(VERTEX*.07+NORMAL*3.);" "spot=floor(VERTEX*.07+NORMAL*3.);flat_up=NORMAL.y;plan=VERTEX.xz;"
Set-Part "	ALBEDO=pane*mix(.57,1.14,COLOR.g);" @'
	pane*=mix(.57,1.14,COLOR.g);
	pane*=mix(1.,.76,rain_wet);
	shine=mix(shine,shine*.55,rain_wet*step(.3,flat_up));
	float cap=smoothstep(.3,.6,flat_up)*smoothstep(0.,.55,snow_cover)*(.86+.14*sin(plan.x*1.7)*sin(plan.y*1.3));
	pane=mix(pane,vec3(.82,.86,.92),cap);
	ALBEDO=pane;
'@.TrimEnd()
Save-Source 'walls.gdshader'

Read-Source 'leaf.gdshader'
Set-Part "global uniform vec3 eye;`n" ("global uniform vec3 eye;`n"+$globals+"varying float lit_top;`n")
Set-Part "	crown=MODELVIEW_NORMAL_MATRIX*NORMAL;" "	crown=MODELVIEW_NORMAL_MATRIX*NORMAL;`n	lit_top=NORMAL.y;"
Set-Part "		// Sunlight glowing through thin leaves." "		ALBEDO=mix(ALBEDO*mix(1.,.8,rain_wet),vec3(.76,.81,.88)*(.4+t.rgb*.6),snow_cover*smoothstep(-.1,.55,lit_top)*.8);`n		// Sunlight glowing through thin leaves."
Save-Source 'leaf.gdshader'

Read-Source 'grass.gdshader'
Set-Part "global uniform vec3 eye;`n" ("global uniform vec3 eye;`n"+$globals)
Set-Part "	VERTEX*=fade;" "	VERTEX*=fade*(1.-snow_cover*.85);"
Set-Part "	ALBEDO=mix(low,high,COLOR.r);" "	ALBEDO=mix(mix(low,high,COLOR.r)*mix(1.,.8,rain_wet),vec3(.78,.82,.88),snow_cover*COLOR.r);"
Save-Source 'grass.gdshader'

Read-Source 'props.gdshader'
Set-Part "global uniform float signal_clock;`n" ("global uniform float signal_clock;`n"+$globals+"varying float flat_up;`n")
Set-Part "	tag=INSTANCE_CUSTOM;" "	tag=INSTANCE_CUSTOM;`n	flat_up=NORMAL.y;"
Set-Part "	ALBEDO=COLOR.rgb;`n	METALLIC=UV.x;`n	ROUGHNESS=UV.y;" "	ALBEDO=mix(COLOR.rgb*mix(1.,.8,rain_wet),vec3(.80,.84,.90),smoothstep(.5,.9,flat_up)*snow_cover*.9);`n	METALLIC=UV.x;`n	ROUGHNESS=mix(UV.y,UV.y*.6,rain_wet);"
Save-Source 'props.gdshader'

Read-Source 'sky.gdshader'
Set-Part "uniform float drift=0.;`n" "uniform float drift=0.;`n// 0 clear, .35 fair, 1 fully overcast.`nuniform float cloudy=.3;`nuniform float flash=0.;`n"
Set-Part "float cover=smoothstep(.50,.72,d);" "float cover=smoothstep(mix(.60,.10,cloudy),mix(.80,.42,cloudy),d);"
Set-Part "c.rgb=vec3(mix(1.05,.52,thick*cover));" "c.rgb=vec3(mix(1.05,.52,thick*cover))*mix(1.,.62,smoothstep(.45,1.,cloudy))*(.86+.28*d);"
Set-Part "		c=mix(c,cloud.rgb*glow,cloud.a*.92);" @'
		float grey=smoothstep(.45,1.,cloudy);
		c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(.78,.84,.92),grey*.8);
		c=mix(c,cloud.rgb*glow,cloud.a*.92);
		c+=vec3(.55,.62,.85)*flash*(.35+cloud.a);
'@.TrimEnd()
Set-Part "*(1.-cloud.a*.85)*step(0.,EYEDIR.y);" "*(1.-cloud.a*.85)*(1.-grey*.97)*step(0.,EYEDIR.y);"
Save-Source 'sky.gdshader'
