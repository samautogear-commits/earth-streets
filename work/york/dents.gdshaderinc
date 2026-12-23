// Pushes panels in around up to four blows. dent.xyz = where, w = how deep.
float crush(inout vec3 v,vec3 n){
	vec4 list[4]={dent0,dent1,dent2,dent3};
	float sum=0.;
	vec3 at=v;
	for(int i=0;i<4;i++){
		if(list[i].w<.005)continue;
		float r=.55+list[i].w*2.4;
		float k=1.-smoothstep(0.,r,distance(at,list[i].xyz));
		if(k<=0.)continue;
		float jag=.6+.8*fract(sin(dot(floor(at*5.5),vec3(12.99,78.23,37.72)))*43758.55);
		float deep=list[i].w*k*jag;
		v+=normalize(vec3(0.,.55,list[i].z*.35)-list[i].xyz)*deep;
		sum+=deep;
	}
	return sum;
}
