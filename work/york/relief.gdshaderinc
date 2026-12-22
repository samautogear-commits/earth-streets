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
