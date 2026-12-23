shader_type spatial;
// Every item and block: one material, with the surface worked out from what the thing is made of.
// COLOR main colour, UV2 = (kind of surface, roughness), UV = (second colour packed, glow or metal).
varying vec3 lp;
varying flat vec3 ln;
varying flat vec3 other;
varying flat float kind;
varying flat float light;
float h1(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float h3(vec3 p){return h1(p.xy+p.z*17.3);}
vec2 h2(vec2 p){return vec2(h1(p),h1(p+31.7));}
float ns(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){return ns(p)*.5+ns(p*2.03+7.1)*.27+ns(p*4.1+3.3)*.15+ns(p*8.3)*.08;}
vec3 cells(vec2 p){
	// nearest distance, gap to the second nearest, number of the cell
	vec2 i=floor(p);vec2 f=fract(p);float a=9.;float b=9.;float n=0.;
	for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){
		vec2 g=vec2(float(x),float(y));vec2 o=h2(i+g)*.8+.1;float d=length(g+o-f);
		if(d<a){b=a;a=d;n=h1(i+g+5.);}else if(d<b)b=d;
	}
	return vec3(a,b-a,n);
}
vec4 look_stone(vec2 p,vec3 c){float n=fb(p*6.);float v=fb(p*3.+4.);return vec4(c*(.62+v*.45)*(.74+n*.52),n*.55);}
vec3 look_soil(vec2 p,vec3 c){vec3 q=cells(p*17.);return c*(.62+q.z*.42)*(.8+fb(p*6.)*.4);}
// What the surface looks like at a point: rgb and height.
vec4 look(int k,vec2 p,vec3 c,vec3 d,float side){
	float n=fb(p*6.);
	if(k==1){ // planks
		float row=floor(p.y*4.);vec2 q=vec2(p.x+h1(vec2(row,3.))*.9,p.y);
		float board=floor(q.x*1.02);float id=h1(vec2(row,board));
		float grain=fb(vec2(q.x*3.+id*9.,p.y*46.+ns(q*vec2(4.,9.))*3.));
		float knot=smoothstep(.13,.0,length((fract(q*vec2(1.02,4.))-vec2(.2+id*.6,.5))*vec2(1.,.32)));
		float seam=smoothstep(.0,.035,min(fract(p.y*4.),1.-fract(p.y*4.)))*smoothstep(0.,.012,min(fract(q.x*1.02),1.-fract(q.x*1.02)));
		vec3 w=c*(.80+id*.30)*(.72+grain*.55);w=mix(w,w*.45,knot*.8);
		return vec4(w*mix(.32,1.,seam),seam*.8+grain*.2);
	}
	if(k==2){ // bark
		float r=abs(ns(vec2(p.x*13.+ns(p*vec2(3.,2.))*2.,p.y*2.6))-.5)*2.;float f=fb(p*vec2(24.,9.));
		float g=smoothstep(.05,.55,r);
		return vec4(mix(d,c,g)*(.62+f*.7),g*.8+f*.35);
	}
	if(k==3){ // end grain
		float r=length(p-vec2(0.));float a=atan(p.y,p.x);float ring=sin(r*88.+ns(p*7.)*3.)*.5+.5;
		float crack=smoothstep(.03,.0,abs(sin(a*3.5+ns(p*4.)*1.6))*r)*smoothstep(.05,.2,r);
		vec3 w=c*(.72+ring*.30)*(.86+n*.28);
		w=mix(w,d*.8,smoothstep(.435,.455,max(abs(p.x),abs(p.y))));
		return vec4(w*mix(1.,.5,crack),ring*.25+.5-crack*.4);
	}
	if(k==4){ // natural stone
		float v=fb(p*3.+4.);float cr=smoothstep(.0,.05,abs(fb(p*4.3+9.)-.5));
		return vec4(mix(d,c,smoothstep(.25,.75,v))*(.74+n*.52)*mix(.62,1.,cr),n*.55+cr*.35);
	}
	if(k==5){ // cobbles
		vec3 q=cells(p*3.6+n*.35);float g=smoothstep(.03,.24,q.y);
		return vec4(mix(d*.42,c*(.62+q.z*.6)*(.78+n*.45),g),g*(1.-q.x*.35)+n*.15);
	}
	if(k==6){ // bricks
		float row=floor(p.y*4.);vec2 q=vec2(p.x*2.+.5*mod(row,2.),p.y*4.);vec2 f=fract(q);float id=h1(floor(q));
		vec2 e=min(f,1.-f)*vec2(.5,.25);float g=smoothstep(.010,.026,min(e.x,e.y)+(n-.5)*.012);
		return vec4(mix(d*(.75+n*.4),c*(.72+id*.48)*(.76+n*.48),g),g*.8+n*.2);
	}
	if(k==7){ // leaves
		vec3 q=cells(p*7.);vec3 r=cells(p*9.+3.7);float s=min(q.x,r.x*1.1);float id=q.x<r.x*1.1?q.z:r.z;
		float vein=smoothstep(.0,.05,abs(fract(p.x*7.+p.y*3.+id*4.)-.5));
		return vec4(c*(.45+id*.8)*mix(1.25,.35,smoothstep(.15,.62,s))*mix(1.12,1.,vein),1.-s*1.5);
	}
	if(k==8){ // wool and cloth
		vec2 q=p*22.;float t=sin(q.x*3.14159+sin(q.y*6.2832)*.55)*.5+.5;float u=sin(q.y*6.2832+q.x*3.14)*.5+.5;float f=ns(p*150.);
		return vec4(c*(.66+t*.2+u*.14+f*.16)*(.88+n*.24),t*.5+u*.3+f*.3);
	}
	if(k==9){ // ore
		vec4 s=look_stone(p,d);
		vec2 g=p*4.2+vec2(ns(p*9.),ns(p*9.+4.))*.35;vec3 q=cells(g);
		float in1=smoothstep(.36,.30,q.x)*step(.42,q.z);vec3 r=cells(p*15.);
		return vec4(mix(s.rgb,c*(.55+r.z*.95),in1),mix(s.a*.5,.75+r.z*.35,in1));
	}
	if(k==10){ // sand, gravel, soil
		vec3 q=cells(p*17.);vec3 r=cells(p*6.5+2.);float peb=smoothstep(.30,.24,r.x)*step(.72,r.z);
		return vec4(mix(c*(.70+q.z*.38)*(.82+n*.34),d*(.7+r.z*.45),peb),q.x*.2+peb*.55+n*.35);
	}
	if(k==11){ // glazed tiles
		vec2 f=fract(p+.5)-.5;vec2 a=abs(f);float r=length(f);float w=abs(a.x-a.y);
		float s=smoothstep(.012,-.012,abs(r-.33+.05*cos(atan(f.y,f.x)*8.))-.045);
		s=max(s,smoothstep(.012,-.012,w-.03)*step(.12,r)*step(r,.27));s=max(s,smoothstep(.012,-.012,r-.09));
		s=max(s,smoothstep(.012,-.012,a.x+a.y>.80?-(a.x+a.y-.86):1.));
		return vec4(mix(c,d,s)*(.88+n*.24),.6+s*.1);
	}
	if(k==12){ // metal
		float br=ns(vec2(p.x*4.,p.y*160.))*.5+ns(vec2(p.x*9.,p.y*70.))*.5;float sc=smoothstep(.985,1.,ns(p*vec2(70.,9.)+4.));
		vec2 f=abs(fract(p+.5)-.5);float rim=smoothstep(.40,.415,max(f.x,f.y));
		return vec4(c*(.80+br*.24)*(.9+n*.2)+sc*.15,br*.08+rim*.3);
	}
	if(k==13){ // ice
		float cr=smoothstep(.0,.045,abs(fb(p*2.6)-.5));float c2=smoothstep(0.,.03,abs(fb(p*4.+8.)-.52));
		return vec4(mix(vec3(.93,.98,1.),c,min(cr,.35+.65*c2))*(.85+n*.28),.5+n*.1);
	}
	if(k==14){ // books on a shelf
		float row=floor(p.y*2.);float y=fract(p.y*2.);float x=p.x*11.;float b=floor(x);float id=h1(vec2(b,row+3.));float tall=.62+id*.24;
		float fx=abs(fract(x)-.5)*2.;vec3 k2=.12+.55*vec3(h1(vec2(id,1.)),h1(vec2(id,2.))*.75,h1(vec2(id,3.))*.7);
		float on=step(.08,y)*step(y,tall);float band=step(abs(y-tall+.12),.02)+step(abs(y-.22),.02);
		vec3 v=mix(vec3(.02),mix(k2,vec3(.72,.55,.22),band*.8)*(1.-fx*fx*.55),on);
		float frame=max(step(y,.08),step(.44,abs(p.x)));
		return vec4(mix(v,c*(.7+n*.5),frame),mix(on*(1.-fx*fx)*.6,1.,frame));
	}
	if(k==15){ // straw
		float f=ns(vec2(p.x*70.,p.y*7.))*.6+ns(vec2(p.x*34.+9.,p.y*4.))*.4;float band=step(abs(abs(p.y)-.26),.035);
		return vec4(mix(c*(.45+f*.85),d*(.7+.3*sin(p.x*160.)),band),mix(f*.7,1.,band));
	}
	if(k==16){ // crystal
		vec3 q=cells(p*4.);vec3 r=cells(p*9.);float e=smoothstep(0.,.06,q.y);
		return vec4(mix(c*1.35+.12,c*(.45+q.z*.9)*(.85+r.z*.3),e),q.z*.9+.1*e);
	}
	if(k==17){ // cut stone
		vec2 f=fract(p+.5);vec2 e=min(f,1.-f);float m=min(e.x,e.y);float g=smoothstep(.02,.032,abs(m-.10))*smoothstep(0.,.016,m);
		return vec4(mix(d*.5,c*(.80+n*.38),g),g*.7+n*.18);
	}
	if(k==18){ // turf over soil
		vec3 soil=look_soil(p,d);float blade=ns(vec2(p.x*46.,p.y*9.));
		float lip=side<.5?1.:smoothstep(.0,.03,p.y-.30+.13*ns(vec2(p.x*24.,1.)));
		vec3 g=c*(.5+blade*.5+ns(p*vec2(60.,60.))*.45);
		return vec4(mix(soil,g,lip),lip*.5+blade*.35);
	}
	if(k==19){ // glowing
		vec3 q=cells(p*4.5);float e=smoothstep(0.,.16,q.y);
		return vec4(mix(d,c*(.8+q.z*.45),e),e*.5);
	}
	if(k==20){ // leather, skin
		vec3 q=cells(p*30.);
		return vec4(c*(.74+n*.4)*(.88+q.y*.3),q.y*.5+n*.2);
	}
	if(k==21){ // speckled stone
		vec3 q=cells(p*13.);vec3 r=cells(p*21.+4.);
		return vec4(mix(c,d,smoothstep(.45,.75,q.z))*(.72+r.z*.45),n*.2+.4);
	}
	if(k==22){ // food crust
		return vec4(mix(c,d,smoothstep(.40,.72,n))*(.78+ns(p*38.)*.35),n*.6+ns(p*38.)*.15);
	}
	if(k==23){ // fur
		float f=ns(vec2(p.x*85.+ns(p*9.)*6.,p.y*14.));
		return vec4(c*(.58+f*.58)*(.82+n*.34),f*.7);
	}
	if(k==24){ // copper that has turned green, d is the green
		float v=smoothstep(.34,.62,fb(p*3.2+2.));vec2 f=abs(fract(p*2.)-.5);float seam=smoothstep(.492,.478,max(f.x,f.y));
		return vec4(mix(c,d,v)*(.72+n*.5)*mix(.5,1.,seam),seam*.5+n*.15);
	}
	return vec4(c*(.90+n*.20),n*.12);
}
void vertex(){
	lp=VERTEX;ln=NORMAL;kind=UV2.x;light=UV.y;
	float v=UV.x;other=vec3(mod(v,64.),mod(floor(v/64.),64.),floor(v/4096.))/63.;
}
void fragment(){
	int k=int(kind+.5);
	vec3 a=abs(ln);vec2 p;float side=1.;vec3 t;vec3 b;
	if(a.y>=a.x&&a.y>=a.z){p=lp.xz;side=0.;t=vec3(1,0,0);b=vec3(0,0,1);}
	else if(a.x>=a.z){p=vec2(lp.z,lp.y-.5);t=vec3(0,0,1);b=vec3(0,1,0);}
	else{p=vec2(lp.x,lp.y-.5);t=vec3(1,0,0);b=vec3(0,1,0);}
	vec4 s=look(k,p,COLOR.rgb,other,side);
	float far=length(fwidth(p));
	const float e=.006;
	vec2 g=vec2(look(k,p+vec2(e,0.),COLOR.rgb,other,side).a,look(k,p+vec2(0.,e),COLOR.rgb,other,side).a)-s.a;
	g*=.55*smoothstep(.02,.004,far);
	vec3 T=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(t,0.)).xyz);vec3 B=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(b,0.)).xyz);
	NORMAL=normalize(NORMAL-(T*g.x+B*g.y)*1.6);
	ALBEDO=s.rgb;
	AO=mix(1.,clamp(.45+s.a*.8,.4,1.),.6);AO_LIGHT_AFFECT=.3;
	ROUGHNESS=clamp(UV2.y+(.5-s.a)*.12,.06,1.);
	METALLIC=light<-.5?.52:0.;
	SPECULAR=.45;
	EMISSION=s.rgb*max(light,0.)*1.9;
}
