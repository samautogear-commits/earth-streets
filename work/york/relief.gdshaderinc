// Shared surface helpers.
float rnd(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
// Smooth noise, one cell per unit, read from a small picture: one lookup instead of four sums.
global uniform sampler2D noise_map : filter_linear,repeat_enable;
float soft(vec2 p){vec2 i=floor(p);vec2 f=p-i;f=f*f*(3.-2.*f);return textureLod(noise_map,(i+f+.5)/256.,0.).r;}
// Unit directions in which u and v grow, for a flat piece of surface.
void across(vec3 pos,vec2 uv,vec3 n,out vec3 t,out vec3 b){
	vec3 px=dFdx(pos);vec3 py=dFdy(pos);
	vec2 ux=dFdx(uv);vec2 uy=dFdy(uv);
	vec3 a=cross(py,n);vec3 c=cross(n,px);
	t=a*ux.x+c*uy.x;
	b=a*ux.y+c*uy.y;
	t=normalize(t+vec3(1e-9));
	b=normalize(b+vec3(1e-9));
	// Some walls wind the other way round.
	if(dot(cross(px,py),n)<0.){t=-t;b=-b;}
}
vec2 slope(vec4 r){return r.rg*2.-1.;}
// Years outdoors: soot, rain runs, sun bleaching and moss. m runs along the wall and up it, low is the height above the ground.
vec3 aged(vec3 c,vec2 m,float low,float much){
	float big=soft(m*vec2(.13,.19)+31.)*.6+soft(m*vec2(.61,.47)+7.)*.4;
	float run=soft(m*vec2(2.3,.12)+3.)*.55+soft(m*vec2(6.1,.27)+19.)*.45;
	float speck=soft(m*13.);
	float dirt=smoothstep(.42,.80,big)*.42+smoothstep(.46,.82,run)*.50*(.35+.65*big);
	// Splashed mud and damp climb the first metre.
	float foot=(1.-smoothstep(.05,1.25+.9*big,low));
	dirt=clamp(dirt+foot*.62*(.55+.6*speck),0.,1.);
	float grey=dot(c,vec3(.3,.59,.11));
	c=mix(c,vec3(grey)*vec3(1.05,1.03,.98)+.03,much*(.22+.30*smoothstep(.62,.30,big)));
	c*=mix(vec3(1.),vec3(.40,.365,.31)*(.85+.3*speck),dirt*much);
	float moss=foot*smoothstep(.52,.70,soft(m*vec2(1.1,.9)+53.)*.6+speck*.4);
	return mix(c,vec3(.060,.075,.028)*(.6+speck),moss*much*.7);
}
