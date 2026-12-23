shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// Blood on the ground and on walls. One flat patch per splat, smear or tyre print.
// INSTANCE_CUSTOM: birth time in two parts (eights of seconds, rest), picture 0..15, strength.
uniform sampler2D shapes : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float clock=0.;
global uniform float rain_wet;
varying flat vec3 tag;
varying vec2 cell;
void vertex(){
	float age=clock-(INSTANCE_CUSTOM.x*8.+INSTANCE_CUSTOM.y);
	float kind=floor(INSTANCE_CUSTOM.z+.5);
	tag=vec3(age,kind,INSTANCE_CUSTOM.w);
	cell=(vec2(mod(kind,4.),floor(kind*.25))+.004+UV*.992)*.25;
	// A drop spreads in a blink. Before that the patch does not exist.
	float open=age<0.?0.:(kind<8.?min(1.,.35+age*9.):1.);
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX*open,1.);
	// Slightly towards the eye, so it never fights with the ground.
	v.xyz-=normalize(v.xyz)*(.032+min(.0027*length(v.xyz),.33));
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	vec4 t=texture(shapes,cell);
	// A smear that runs dry breaks up into patches instead of turning into glass.
	float full=tag.z;
	if(tag.y>7.5&&tag.y<11.5){
		t.a*=smoothstep(0.,.30,t.b*1.5+full-.50);
		full=.55+.45*full;
	}
	float age=tag.x;
	float dry=smoothstep(12.,95.,age)*(1.-rain_wet);
	float wash=clamp(age*rain_wet*.012,0.,1.);
	float thick=t.b*(1.-wash*.8);
	float a=t.a*mix(.80,.97,thick)*full*(1.-wash*.92);
	ALPHA=1.-pow(1.-a,1.25);
	vec3 thin=mix(vec3(.066,.0024,.0021),vec3(.040,.0062,.0042),dry);
	vec3 deep=mix(vec3(.034,.0011,.0011),vec3(.022,.0038,.0026),dry);
	ALBEDO=mix(thin,deep,smoothstep(.1,.85,thick));
	ROUGHNESS=mix(mix(.34,.13,thick),mix(.80,.52,thick),dry);
	SPECULAR=mix(.5,.32,dry);
	NORMAL_MAP=vec3(t.rg,1.);
	NORMAL_MAP_DEPTH=.9;
}
