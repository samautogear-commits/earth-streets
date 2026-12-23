shader_type spatial;
render_mode cull_disabled;
// A hot air balloon. UV2.x: 0 fabric, 1 wicker, 2 plain, 3 flame, 4 metal. UV on the fabric: which gore, how far up.
global uniform float night;
instance uniform float burn=0.;
varying vec3 lp;
varying vec3 ln;
float h1(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float ns(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	if(UV2.x>2.5&&UV2.x<3.5){
		VERTEX.xz+=vec2(sin(TIME*31.+VERTEX.y*5.),cos(TIME*27.+VERTEX.y*4.))*.05*max(0.,VERTEX.y-3.2);
		VERTEX=mix(vec3(0.,3.1,0.),VERTEX,burn*(.86+.14*sin(TIME*43.)));
	}
	lp=VERTEX;ln=NORMAL;
}
void fragment(){
	int k=int(UV2.x+.5);
	vec3 c=COLOR.rgb;
	ROUGHNESS=.7;SPECULAR=.3;
	if(k==0){
		float g=fract(UV.x);float seam=min(g,1.-g);
		float tape=smoothstep(.030,.018,seam);
		float row=fract(UV.y*26.);float stitch=smoothstep(.05,.02,min(row,1.-row));
		// Folds pulled up from the mouth and between the tapes.
		float low=smoothstep(.34,.02,UV.y);
		float fold=sin(UV.x*6.2832*3.+ns(vec2(UV.x*2.,UV.y*9.))*4.)*low;
		float sag=sin(UV.y*163.+ns(vec2(UV.x*3.,UV.y*20.))*2.)*smoothstep(.0,.12,seam)*.35;
		vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz);
		vec3 across=normalize(cross(NORMAL,up)+vec3(1e-5));
		NORMAL=normalize(NORMAL+across*fold*.28+up*sag*.10);
		c*=mix(1.,.55,tape*.8)*mix(1.,.80,stitch*.6)*(.93+.12*ns(UV*vec2(9.,60.)));
		// Thin nylon: the sky shines through by day, the burner from inside at night.
		if(!FRONT_FACING)c*=.75;
		BACKLIGHT=c*.75;
		EMISSION=c*(.05*(1.-night)+burn*night*vec3(1.,.62,.28)*2.4*exp(-UV.y*1.7)*(1.-tape*.6));
		ROUGHNESS=.46;SPECULAR=.4;
	}else if(k==1){
		// Woven willow: strands over and under upright stakes.
		float a=abs(ln.x)>abs(ln.z)?lp.z:lp.x;
		vec2 q=vec2(a*17.,lp.y*34.);float odd=mod(floor(q.y),2.);
		float over=sin((q.x+odd)*3.14159);float r=abs(fract(q.y)-.5)*2.;
		float hgt=(1.-r*r)*(.55+.45*over);
		float stake=smoothstep(.22,.10,abs(fract(q.x)-.5))*step(over,.0)*.0;
		c*=(.30+.95*clamp(hgt,0.,1.)+stake)*(.80+.4*h1(vec2(floor(q.y),floor(q.x*.5))));
		NORMAL=normalize(NORMAL+vec3(0.,(fract(q.y)-.5)*-.7,0.));
		ROUGHNESS=.8;AO=clamp(.35+hgt,.3,1.);
	}else if(k==3){
		float t=clamp((lp.y-3.1)/2.4,0.,1.);
		ALBEDO=vec3(0.);EMISSION=mix(vec3(.35,.55,1.2),vec3(2.4,1.15,.30),smoothstep(.05,.35,t))*(2.2-t*1.2);
	}else if(k==4){METALLIC=.85;ROUGHNESS=.28;}
	if(k!=3)ALBEDO=c;
	EMISSION+=k==1||k==2?c*burn*night*vec3(1.,.6,.3)*.5*smoothstep(-.5,2.,lp.y):vec3(0.);
}
