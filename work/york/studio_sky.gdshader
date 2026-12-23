shader_type sky;
// The photo studio that car paint mirrors: soft light boxes in a dark room.
float panel(vec3 d,vec3 at,vec3 right,vec2 size,float edge){
	vec3 n=normalize(at);
	float k=dot(d,n);
	if(k<=0.)return 0.;
	vec3 p=d/k-n;
	vec3 up=normalize(cross(n,right));
	vec2 q=abs(vec2(dot(p,normalize(right-n*dot(right,n))),dot(p,up)))-size;
	return smoothstep(edge,-edge,q.x)*smoothstep(edge,-edge,q.y);
}
void sky(){
	vec3 d=EYEDIR;
	vec3 c=mix(vec3(.020,.023,.028),vec3(.10,.115,.135),smoothstep(-.1,.9,d.y));
	c+=vec3(.16,.18,.21)*exp(-abs(d.y-.06)*9.);
	c+=vec3(1.,.985,.96)*7.*panel(d,vec3(0.,1.,-.15),vec3(1.,0.,0.),vec2(.42,1.5),.10);
	c+=vec3(.90,.95,1.)*4.2*panel(d,vec3(-1.,.42,-.35),vec3(0.,0.,1.),vec2(1.1,.16),.05);
	c+=vec3(1.,.93,.84)*3.2*panel(d,vec3(1.,.36,.30),vec3(0.,0.,1.),vec2(1.2,.12),.05);
	c+=vec3(.95,.97,1.)*2.6*panel(d,vec3(-.25,.30,-1.),vec3(1.,0.,0.),vec2(.55,.07),.04);
	c+=vec3(.95,.97,1.)*2.6*panel(d,vec3(.2,.34,1.),vec3(1.,0.,0.),vec2(.7,.07),.04);
	if(d.y<0.)c=mix(c,vec3(.018,.019,.021),smoothstep(0.,-.12,d.y));
	if(!AT_CUBEMAP_PASS){
		// What the camera sees: a dark wall with a soft pool of light behind the car
		vec2 u=(SCREEN_UV-vec2(.5,.46))*vec2(1.25,1.5);
		c=mix(vec3(.075,.085,.098),vec3(.010,.011,.013),smoothstep(.0,.78,length(u)));
	}
	COLOR=c;
}
