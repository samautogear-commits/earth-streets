shader_type spatial;
render_mode skip_vertex_transform,cull_back,shadows_disabled;
// Flying drops. The graphics card works out where each one is; the first basis column holds size, birth and life.
uniform float clock=0.;
void vertex(){
	vec3 a=MODEL_MATRIX[0].xyz;
	vec3 at=MODEL_MATRIX[3].xyz;
	float t=clock-a.y;
	vec3 v0=INSTANCE_CUSTOM.xyz;
	vec3 v=v0-vec3(0.,9.8*t,0.);
	vec3 p=at+v0*t-vec3(0.,4.9*t*t,0.);
	float speed=length(v);
	vec3 y=speed>.01?v/speed:vec3(0.,1.,0.);
	vec3 x=normalize(cross(y,abs(y.y)<.95?vec3(0.,1.,0.):vec3(1.,0.,0.)));
	vec3 z=cross(x,y);
	float s=(t<0.||t>a.z)?0.:a.x;
	// Fast drops are pulled long.
	float pull=1.+min(speed*.16,3.2);
	vec3 w=p+(x*VERTEX.x+y*VERTEX.y*pull+z*VERTEX.z)*s;
	NORMAL=normalize((VIEW_MATRIX*vec4(x*NORMAL.x+y*NORMAL.y/pull+z*NORMAL.z,0.)).xyz);
	vec4 q=VIEW_MATRIX*vec4(w,1.);
	VERTEX=q.xyz;
	POSITION=PROJECTION_MATRIX*q;
}
void fragment(){
	ALBEDO=vec3(.062,.0020,.0018);
	ROUGHNESS=.12;
	SPECULAR=.5;
}
