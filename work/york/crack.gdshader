shader_type spatial;
render_mode unshaded,depth_draw_never,cull_back,shadows_disabled;
uniform float much=0.;
varying vec3 p;
varying vec3 n;
float h(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5); }
void vertex(){ p=VERTEX+.5; n=NORMAL; }
void fragment(){
	vec2 u=abs(n.y)>.5?p.xz:(abs(n.x)>.5?p.zy:p.xy);
	vec2 q=u*5.; vec2 i=floor(q); float a=9.; float b=9.;
	for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){
		vec2 o=i+vec2(float(x),float(y)); float d=length(q-o-vec2(h(o),h(o+9.)));
		if(d<a){b=a;a=d;}else if(d<b)b=d;
	}
	float grow=1.-smoothstep(much*.95-.1,much*.95+.05,length(u-.5)*1.25);
	float c=smoothstep(.09,.02,b-a)*grow;
	vec2 f=abs(u-.5); float edge=smoothstep(.485,.497,max(f.x,f.y));
	ALBEDO=vec3(.01); ALPHA=max(c*.85,edge*.45);
}
