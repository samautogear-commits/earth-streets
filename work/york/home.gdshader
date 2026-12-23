shader_type spatial;
render_mode cull_disabled;
// Everything inside a building. UV = metallic, roughness. UV2.x = what it is made of.
global uniform float night;
varying vec3 at;
varying vec3 facing;
varying vec3 way;
#include "res://relief.gdshaderinc"
#include "res://cuts.gdshaderinc"
varying float up1;
float pick(float a,float b){return fract(sin(mod(a,911.)*12.9898+b*78.233)*43758.5453);}
void vertex(){
	up1=(MODEL_MATRIX*vec4(VERTEX,1.)).y-UV2.y;
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(way+vec3(0.,.00001,0.));
	int kind=int(UV2.x+.5);
	if(cut_origin.y>-90000.&&(kind==19||abs(n.y)>.7)&&excavated(at+(abs(n.y)>.7?-n*.13:n*.3)))discard;
	vec3 a=abs(n);
	// The two directions along the surface, whichever way the building is turned.
	vec3 side=a.y>.7?vec3(1.,0.,0.):normalize(cross(vec3(0.,1.,0.),n));
	vec2 q=a.y>.7?at.xz:vec2(dot(at,side),at.y);
	vec3 c=COLOR.rgb;
	float rough=UV.y;
	float near=1.-smoothstep(4.,14.,length(VERTEX));
	vec3 bump=vec3(0.);
	if(kind==10){
		vec2 w=q;
		if(a.y>.7){
			// Floorboards and table tops: planks of different lengths and shades.
			float row=floor(q.y/.14);
			float cut=floor(q.x/1.35+rnd(vec2(row,3.)));
			vec2 id=vec2(row,cut);
			c*=.80+.42*rnd(id+7.);
			float gap=min(smoothstep(0.,.022,fract(q.y/.14)),smoothstep(0.,.0035,fract(q.x/1.35+rnd(vec2(row,3.)))));
			c*=mix(1.,mix(.45,1.,gap),near);
			w=q+vec2(rnd(id)*9.,0.);
		}else w=q.yx;
		float lines=soft(vec2(w.x*1.3,w.y*34.))*.6+soft(vec2(w.x*3.1+9.,w.y*88.))*.4;
		float rings=soft(vec2(w.x*.8,w.y*6.));
		c*=1.+((lines-.5)*.55*near+(rings-.5)*.38);
		rough=clamp(rough+(lines-.5)*.18,.12,1.);
	}else if(kind==11||kind==14){
		float f=kind==14?55.:130.;
		float weave=(sin(q.x*f*3.1)*sin(q.y*f*3.1))*.5*near;
		c*=1.+weave*.12+(soft(q*f*.7)-.5)*.24*near+(soft(q*2.1)-.5)*.16;
		// Cloth catches light at a glancing angle.
		c*=1.+.35*pow(1.-abs(dot(normalize(facing),VIEW)),3.);
	}else if(kind==12){
		float s=a.y>.7?.42:.11;
		vec2 g=fract(q/s);
		vec2 id=floor(q/s);
		float line=smoothstep(.0,.018,min(min(g.x,1.-g.x),min(g.y,1.-g.y))*s/.42*2.);
		c*=(.90+.18*rnd(id))*(.94+.12*soft(q*7.));
		c=mix(c*vec3(.50,.49,.47),c,mix(1.,line,near));
		rough=mix(.7,rough*.55,line);
	}else if(kind==13||kind==19){
		c*=.965+.07*soft(q*3.)+.05*(soft(q*60.)-.5)*near;
	}else if(kind==15){
		float vein=abs(soft(q*2.3+soft(q*5.)*1.3)-.5);
		c*=.88+.22*soft(q*38.)*near+.10;
		c=mix(c,c*.62,smoothstep(.045,.0,vein)*.6);
	}else if(kind==17){
		// Spines of books, each its own colour, width and height.
		float x=dot(at,a.z>a.x?vec3(1.,0.,0.):vec3(0.,0.,1.));
		x=dot(at,side);
		float id=floor(x/.032);
		float g=fract(x/.032);
		vec3 tone=mix(vec3(.36,.10,.07),mix(vec3(.07,.16,.27),mix(vec3(.10,.22,.12),vec3(.56,.48,.34),step(.5,pick(id,5.))),step(.35,pick(id,2.))),step(.28,pick(id,1.)));
		c=a.y>.7?vec3(.62,.58,.48):tone*(.7+.5*pick(id,8.));
		c*=mix(1.,.35+.65*smoothstep(0.,.14,g)*smoothstep(1.,.86,g),near);
		if(a.y<.7&&abs(fract(at.y*7.)-.5)<.05)c=mix(c,vec3(.62,.50,.25),.5*near);
	}
	ALBEDO=c;
	NORMAL=normalize(facing+vec3(0.,0.,.00001));
	if(dot(NORMAL,VIEW)<0.)NORMAL=-NORMAL;
	METALLIC=UV.x;
	ROUGHNESS=rough;
	SPECULAR=.42;
	// Less of the sky reaches indoors, and less still into the corners by floor and ceiling.
	// Darker low down and under things, and where wall meets ceiling.
	float corner1=UV2.y>-9000.?mix(.42,1.,smoothstep(-.02,.75,up1))*mix(.72,1.,smoothstep(2.75,2.25,up1)):1.;
	if(a.y>.7&&up1<.06)corner1=.85;
	if(n.y<-.7&&up1<2.)corner1*=.45;
	AO=.36*corner1;
	AO_LIGHT_AFFECT=.12;
	EMISSION=c*vec3(1.,.93,.82)*(.030+.035*night)*corner1;
	if(kind==16){
		vec2 g=floor(q*vec2(9.,14.));
		EMISSION=c*(.55+.5*soft(q*3.+TIME*.15))*(.75+.5*rnd(g));
		ROUGHNESS=.12;
	}
	if(kind==18)EMISSION=c*2.6;
}
