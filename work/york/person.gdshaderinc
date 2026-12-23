// What skin, cloth and hair share: places on the resting body, wounds, and how they take light.
// CUSTOM0 = where the point sits on the standing body. UV2 = material + corner shade, bone. CUSTOM1 = second colour. CUSTOM2 = per-person choices.
global uniform float rain_wet;
global uniform float snow_cover;
instance uniform vec4 wound0 : instance_index(0) = vec4(0.);
instance uniform vec4 wound1 : instance_index(1) = vec4(0.);
instance uniform vec4 wound2 : instance_index(2) = vec4(0.);
instance uniform vec4 wound3 : instance_index(3) = vec4(0.);
instance uniform vec4 wound4 : instance_index(4) = vec4(0.);
instance uniform vec4 wound5 : instance_index(5) = vec4(0.);
instance uniform vec4 wound6 : instance_index(6) = vec4(0.);
instance uniform vec4 wound7 : instance_index(7) = vec4(0.);
instance uniform float soaked : instance_index(8) = 0.;
instance uniform float mood : instance_index(9) = 0.;
instance uniform int gone : instance_index(10) = 0;
instance uniform float girth : instance_index(11) = 0.;
instance uniform float damp : instance_index(12) = 0.;
uniform sampler2DArray cloth : filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 rest;
varying float extra;
varying flat vec4 pick;
varying flat vec3 second;
varying flat int bone;
varying float hurt;
// Filled in by fragment() for light()
varying vec4 lit;
varying vec3 strand;
// Weight sits on the belly and hips first.
float plump(vec3 r){
	float t=smoothstep(.80,.95,r.y)*smoothstep(1.42,1.25,r.y)*(1.-smoothstep(.17,.23,abs(r.x))*.5);
	return t*(.55+.75*exp(-pow((r.y-1.06)/.11,2.))*(r.z<.02?1.25:.6))+.22*smoothstep(.45,.80,r.y)*(1.-t)*step(r.y,1.);
}
bool torn(vec2 uv2){return ((gone>>int(uv2.y+.5))&1)==1;}
float hash3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973)+.17);p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float lump(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
// x open flesh, y torn rim, z blood soaked into what is round it
vec3 one(vec4 w,float rough,float drip){
	if(w.w<=0.)return vec3(0.);
	vec3 q=rest-w.xyz;
	float l=length(q)/w.w;
	if(l>3.6)return vec3(0.);
	float d=l+(rough-.5)*.42;
	// Blood runs down in uneven streams.
	vec3 r=q;
	if(r.y<0.)r.y/=1.6+3.4*drip;
	r.y*=.95;
	float s=length(r)/w.w+(rough-.5)*.45;
	return vec3(1.-smoothstep(.27,.33,d),smoothstep(.24,.33,d)*(1.-smoothstep(.36,.52,d)),1.-smoothstep(.70,1.06,s));
}
vec3 wounds(){
	float rough=lump(rest*95.)*.6+lump(rest*240.)*.4;
	float drip=lump(vec3(rest.x*62.,2.,rest.z*62.));
	drip*=drip;
	vec3 a=max(max(one(wound0,rough,drip),one(wound1,rough,drip)),max(one(wound2,rough,drip),one(wound3,rough,drip)));
	a=max(a,max(max(one(wound4,rough,drip),one(wound5,rough,drip)),max(one(wound6,rough,drip),one(wound7,rough,drip))));
	if(soaked>0.){
		// Patches that spread: even soaked through, some of the cloth stays clean.
		float big=lump(rest*vec3(9.,6.,9.)+3.)*.55+lump(rest*vec3(29.,17.,29.))*.30+rough*.15;
		float edge=.86-soaked*.42;
		a.z=max(a.z,smoothstep(edge-.02,edge+.09,big+.12*drip)*.86);
	}
	return a;
}
bool wounded(){return soaked>0.||wound0.w+wound1.w+wound2.w+wound3.w+wound4.w+wound5.w+wound6.w+wound7.w>0.;}
// Turns directions on the resting body into directions on the picture.
mat3 turn(vec3 v){
	vec3 a=dFdx(rest)*1000.,b=dFdy(rest)*1000.,c=dFdx(v)*1000.,d=dFdy(v)*1000.;
	vec3 n=normalize(cross(a,b)+1e-12),m=normalize(cross(c,d)+1e-12);
	vec3 a1=normalize(a+1e-9),c1=normalize(c+1e-9);
	return mat3(c1,cross(m,c1),m)*transpose(mat3(a1,cross(n,a1),n));
}
float gloss(vec3 n,vec3 h,float r){float a=r*r;a*=a;float c=max(dot(n,h),0.);float k=c*c*(a-1.)+1.;return a/(3.14159*k*k);}
