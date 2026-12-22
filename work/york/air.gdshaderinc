// Light scattered by the air: blue overhead, pale at the horizon, red when the sun is low.
const vec3 RAY=vec3(5.8e-6,13.5e-6,33.1e-6);
const vec3 OZONE=vec3(.65e-6,1.88e-6,.085e-6);
const float MIE=5.5e-6;
float air_mass(float c){
	c=clamp(c,.0,1.);
	return 1./(c+.15*pow(max(93.885-degrees(acos(c)),1.),-1.253));
}
vec3 sunlight(float c){
	float m=air_mass(c);
	return exp(-(RAY*8000.+OZONE*15000.+MIE*1.1*1200.)*m);
}
vec3 air(vec3 dir,vec3 sun,int steps){
	float up=max(dir.y,.0015);
	const float R=6371000.;
	const float top=60000.;
	float bb=R*up;
	float far=-bb+sqrt(bb*bb+2.*R*top+top*top);
	float mu=dot(dir,sun);
	float pr=.0596831*(1.+mu*mu);
	const float g=.78;
	float pm=.1193662*((1.-g*g)*(1.+mu*mu))/((2.+g*g)*pow(1.+g*g-2.*g*mu,1.5));
	float msun=air_mass(sun.y);
	vec3 sum=vec3(0.);
	vec2 depth=vec2(0.);
	float last=0.;
	for(int i=0;i<steps;i++){
		float k=(float(i)+1.)/float(steps);
		float t=far*k*k*k;
		float d=t-last;
		float mid=(t+last)*.5;
		last=t;
		float h=sqrt(R*R+mid*mid+2.*R*mid*up)-R;
		vec2 dens=exp(-vec2(h)/vec2(8000.,1200.))*d;
		depth+=dens*.5;
		vec3 tau=RAY*(depth.x+8000.*exp(-h/8000.)*msun)+OZONE*15000.*msun*.8+MIE*1.1*(depth.y+1200.*exp(-h/1200.)*msun);
		vec3 a=exp(-tau);
		// The small constant stands in for light that bounced more than once.
		sum+=a*(RAY*dens.x*(pr+.028)+MIE*dens.y*(pm+.02));
		depth+=dens*.5;
	}
	return sum*15.;
}
