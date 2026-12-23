shader_type spatial;
render_mode cull_disabled;
varying vec3 w;
varying vec3 wn;
float h3(vec3 p){ uvec3 q=uvec3(ivec3(floor(p))+ivec3(100000)); q=q*uvec3(1664525u,1013904223u,374761393u); uint n=q.x^(q.y>>3u)^(q.z<<5u)^(q.y+q.z); n=(n^(n>>13u))*1274126177u; n^=n>>16u; return float(n&65535u)/65535.; }
float soft3(vec3 p){
	vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float rough3(vec3 p){ return soft3(p)*.5+soft3(p*2.1+7.)*.28+soft3(p*4.7+3.)*.22; }
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=NORMAL; }
float relief(vec3 p,int k){
	if(k==5){
		vec2 q=vec2(p.x+p.z,p.y)*vec2(4.4,13.); q.x+=.5*mod(floor(q.y),2.);
		vec2 f=abs(fract(q)-.5);
		return (1.-smoothstep(.42,.47,max(f.x*1.05-.025,f.y*.98)))*.7+soft3(p*40.)*.12;
	}
	if(k==6)return rough3(p*6.)*.10;
	if(k==8)return rough3(p*13.)*.30;
	if(k<=2)return rough3(p*5.)*.7+soft3(p*31.)*.25;
	float a=rough3(p*2.3);
	// Broken layers of rock
	return a*.8+abs(fract(p.y*1.7+a*1.4+soft3(p*.8)*2.)-.5)*.35+soft3(p*17.)*.14;
}
void fragment(){
	int k=int(COLOR.r*32.+.5);
	float light=COLOR.g;
	vec3 n=normalize(wn);
	float r=relief(w,k);
	float e=.012;
	vec3 g=vec3(relief(w+vec3(e,0,0),k)-r,relief(w+vec3(0,e,0),k)-r,relief(w+vec3(0,0,e),k)-r)/e;
	float fade=1.-smoothstep(9.,26.,length(VERTEX));
	n=normalize(n-(g-n*dot(g,n))*.055*fade);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec3 c;
	float rough=.95; float metal=0.; float spec=.3;
	float a=rough3(w*3.1);
	if(k<=2){
		c=mix(vec3(.075,.047,.028),vec3(.20,.135,.082),a);
		float stone=smoothstep(.76,.80,soft3(w*7.));
		c=mix(c,vec3(.24,.22,.20),stone);
		if(k==1&&wn.y>.5)c=mix(vec3(.05,.085,.02),vec3(.13,.18,.05),a);
	}else if(k==5){ c=mix(vec3(.30,.29,.27),mix(vec3(.22,.075,.05),vec3(.42,.17,.11),h3(floor(vec3((w.x+w.z)*4.4,w.y*13.,1.)))),smoothstep(.25,.5,r)); }
	else if(k==6){
		c=mix(vec3(.33,.325,.31),vec3(.43,.42,.40),a); rough=.88;
		// Rooms: a plain painted ceiling with panel joints.
		if(wn.y<-.5){ c=vec3(.50,.49,.465)*(.93+.07*a); vec2 j=abs(fract(w.xz*.5)-.5); c*=1.-.35*smoothstep(.485,.495,max(j.x,j.y))*fade; }
	}
	else if(k==8){ c=mix(vec3(.035),vec3(.10,.10,.105),soft3(w*26.)); }
	else if(k==31)c=vec3(.004);
	else c=mix(vec3(.105,.102,.100),vec3(.30,.285,.27),smoothstep(.2,.8,a))*(.8+.35*COLOR.b);
	if(k>=10&&k<=14){
		// Ore: rounded nuggets grown into the rock
		vec3 q=w*3.4; vec3 i=floor(q); float best=1.;float id=0.;
		for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){
			vec3 o=i+vec3(float(x),float(y),float(z));
			vec3 j=o+vec3(h3(o),h3(o+17.),h3(o+31.));
			float d=length(q-j)*(.8+.6*soft3(w*9.));
			if(d<best){best=d;id=h3(o+5.);}
		}
		float on=smoothstep(.50,.42,best)*step(.25,id);
		vec3 m=k==10?vec3(.012,.012,.014):k==11?vec3(.72,.31,.16):k==12?vec3(.60,.45,.36):k==13?vec3(1.,.66,.16):vec3(.30,.86,.92);
		c=mix(c,m*(.65+.5*soft3(w*22.)),on);
		metal=on*(k==10?.0:k==14?.1:.85); rough=mix(rough,k==14?.08:k==10?.35:.32,on); spec=mix(spec,.7,on);
		if(k==14)EMISSION=vec3(.05,.20,.23)*on*.35;
	}
	if(k==20)c=vec3(.02)+.05*a;
	// Edges between blocks, so the grid can just be read.
	vec3 f=abs(fract(vec3(w.x+.5,w.y,w.z+.5))-.5);
	vec3 t=1.-abs(wn);
	float edge=max(f.x*t.x,max(f.y*t.y,f.z*t.z));
	c*=1.-.30*smoothstep(.475,.5,edge)*fade;
	c*=.72+.45*r;
	ALBEDO=c;
	ROUGHNESS=rough; METALLIC=metal; SPECULAR=spec;
	AO=mix(.05,1.,light*light); AO_LIGHT_AFFECT=0.;
}
