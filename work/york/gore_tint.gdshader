shader_type spatial;
render_mode blend_mul,unshaded,fog_disabled,depth_draw_never,cull_disabled,shadows_disabled;
// Drawn before gore_splat: a thin film of blood filters light, so a yellow line under it turns red, not brown.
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
	// The film also fills the fine gaps between streaks, which bright paint would show.
	vec4 near=texture(shapes,cell,2.5);
	t=max(t,near*vec4(1.,1.,1.,1.4));
	// A smear that runs dry breaks up into patches instead of turning into glass.
	float full=tag.z;
	if(tag.y>7.5&&tag.y<11.5){
		t.a*=smoothstep(0.,.30,t.b*1.5+full-.50);
		full=.55+.45*full;
	}
	float age=tag.x;
	float wash=clamp(age*rain_wet*.012,0.,1.);
	float thick=t.b*(1.-wash*.8);
	float a=t.a*mix(.80,.97,thick)*full*(1.-wash*.92);
	ALBEDO=mix(vec3(1.),vec3(.075,.0075,.006),smoothstep(.03,.16,a));
}
