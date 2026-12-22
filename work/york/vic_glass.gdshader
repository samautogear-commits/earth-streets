shader_type spatial;
render_mode cull_back,depth_draw_never;
varying vec3 p;
varying vec3 no;
global uniform float rain_wet;
float quad_d(vec2 q,vec2 c[4]){
	float d=-9.;
	for(int i=0;i<4;i++){ vec2 a=c[i]; vec2 e=c[(i+1)%4]-a; vec2 w=q-a; d=max(d,(e.y*w.x-e.x*w.y)/length(e)); }
	return d;
}
void vertex(){ p=VERTEX; no=NORMAL; }
void fragment(){
	vec3 N=normalize(no);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),5.);
	bool side=abs(N.x)>.62;
	float tint=side?(p.z>.16?.78:.42):(p.z<0.?.16:.74);
	if(!side&&p.z<0.)tint=max(tint,smoothstep(1.30,1.38,p.y)*.75);
	// Heater lines in the rear window
	if(!side&&p.z>0.&&abs(p.x)<.62&&fract(p.y*34.)<.06)tint=.9;
	vec2 b=p.zy*vec2(90.,60.)+(side?0.:p.x*80.);
	vec2 cell=floor(b);
	float r=fract(sin(dot(cell,vec2(12.9,78.2)))*43758.5);
	vec2 o=fract(b)-.5;
	float bead=rain_wet*step(.62,r)*smoothstep(.34,.18,length(o));
	NORMAL=normalize(NORMAL+vec3(o*bead*1.6,0.));
	ALBEDO=vec3(.006,.010,.010);
	ALPHA=clamp(mix(tint,1.,f*.9+.03)+bead*.10,0.,1.);
	ROUGHNESS=.025;
	METALLIC=0.;
	SPECULAR=.75;
}
