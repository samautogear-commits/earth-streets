shader_type canvas_item;
// Looking through a telescopic sight: clear glass, a dark tube round it and a fine reticle.
uniform float ratio=1.78;
uniform float kick=0.;
// 0 mil-dots, 1 fine hash marks, 2 German post, 3 holdover marks, 4 Russian post and bars, 5 chevrons with a range curve,
// 6 lit chevron, 7 plain duplex, 8 circle
uniform int kind=0;
float ln(float d,float w){return smoothstep(w,w*.35,abs(d));}
float bar(float d,float w,float px){return smoothstep(w+px*.6,w-px*.6,abs(d));}
float vee(vec2 p,float s,float w){ // a chevron with its point at p=0
	return ln(p.y-abs(p.x)*1.15,w*1.5)*step(abs(p.x),s);
}
vec2 marks(vec2 u,float px){ // black, red
	float x=abs(u.x);float y=u.y;float l=0.;float r=0.;float w=1.2*px;
	if(kind==0||kind==1){
		float far=max(x,abs(y));
		float t=bar(far-.70,.27,px);
		l=max(ln(u.x,mix(w,6.*px,t)),ln(y,mix(w,6.*px,t)));
		for(int i=1;i<9;i++){
			float s=float(i)*.075;
			if(kind==0)l=max(l,smoothstep(.0085+px,.0085-px*.3,min(length(vec2(x-s,y)),length(vec2(u.x,abs(y)-s)))));
			else{
				float h=i%2==0?.024:.012;
				l=max(l,ln(x-s,w)*step(abs(y),h));l=max(l,ln(abs(y)-s,w)*step(x,h));
				if(y>0.&&i%2==0)for(int j=1;j<=i/2+1;j++)l=max(l,smoothstep(2.4*px,1.2*px,length(vec2(x-float(j)*.075,y-s))));
			}
		}
		l*=kind==1?smoothstep(.012,.016,length(u)):1.;
		if(kind==1)r=smoothstep(2.6*px,1.4*px,length(u));
	}else if(kind==2){
		l=step(0.,y)*bar(u.x,.020*smoothstep(-.02,.05,y),px);
		l=max(l,bar(y,.011,px)*step(.13,x));
	}else if(kind==3){
		l=max(ln(u.x,w)*step(-.9,y),ln(y,w));l=max(l,bar(y,.006,px)*step(.42,x));l=max(l,bar(u.x,.006,px)*step(.62,abs(y)));
		for(int i=1;i<6;i++){
			float s=.028*float(i)+.017*float(i*i);
			l=max(l,ln(y-s,w)*step(x,.075-.009*float(i)));
		}
		r=smoothstep(1.4*px,.6*px,abs(length(u)-.030));
	}else if(kind==4){
		l=step(0.,y)*bar(u.x,.013,px);l=max(l,step(0.,y)*step(y,.045)*bar(u.x,y*.29,px));l*=1.;
		l=max(l,bar(y,.008,px)*step(.10,x));
	}else if(kind==5){
		for(int i=0;i<4;i++)l=max(l,vee(vec2(u.x,y-.085*float(i)),.022,w));
		for(int i=1;i<11;i++)l=max(l,ln(x-.032*float(i)-.02,w)*step(0.,y)*step(y,i%5==0?.034:.018));
		l=max(l,ln(y-.0,w)*step(.05,x)*step(x,.36));
		// Range finder: a man of ordinary height fits between the curve and the line.
		float q=u.x+.62;
		l=max(l,ln(y-.50,w)*step(0.,q)*step(q,.34));l=max(l,ln(y-(.485-.028/(q+.10)*.9+.01),w)*step(0.,q)*step(q,.34));
	}else if(kind==6){
		r=vee(vec2(u.x,y),.040,px*2.2);
		l=ln(u.x,w)*step(.07,y)*step(y,.42);
		for(int i=1;i<5;i++)l=max(l,ln(y-.055*float(i)-.055,w)*step(x,.052-.009*float(i)));
	}else if(kind==7){
		float t=smoothstep(.27,.30,max(x,abs(y)));
		l=max(ln(u.x,mix(w,8.*px,t)),ln(y,mix(w,8.*px,t)));
	}else{
		l=bar(length(u)-.115,.0125,px);
	}
	return vec2(l,r);
}
void fragment(){
	vec2 u=(UV-.5)*vec2(ratio,1.)*2.;
	float d=length(u+vec2(0.,kick*2.));
	float px=2./(1./SCREEN_PIXEL_SIZE.y);
	float R=kind==4||kind==2?.80:(kind==6||kind==8?.97:.90);
	float tube=smoothstep(R-.012,R+.004,d);
	float shade=smoothstep(R-.34,R,d)*.80;
	float a=max(tube,shade*shade);
	vec3 c=vec3(0.);
	// A thin bright rim where the light catches the ring
	float rim=smoothstep(.010,.0,abs(d-R-.012));
	c+=vec3(.045,.05,.055)*rim;
	if(d<R){
		vec2 m=marks(u,px);
		a=max(a,m.x*.95);
		c=mix(c,vec3(1.,.13,.06),m.y);
		a=max(a,m.y);
	}
	COLOR=vec4(c,a);
}
