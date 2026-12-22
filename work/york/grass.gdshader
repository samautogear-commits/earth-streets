shader_type spatial;
render_mode cull_disabled;
// COLOR.r is height along the blade, COLOR.g a random tone.
global uniform vec3 eye;
global uniform float rain_wet;
global uniform float snow_cover;
varying vec3 up_normal;
varying vec3 place;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	place=root;
	// Blades shrink away at the edge of the patch so nothing pops.
	float fade=1.-smoothstep(24.,36.,distance(root.xz,eye.xz));
	VERTEX*=fade*(1.-snow_cover*.85);
	float gust=sin(TIME*1.7+root.x*.35+root.z*.22)*.5+sin(TIME*3.1+root.z*.9)*.25;
	VERTEX.x+=gust*.045*COLOR.r*COLOR.r;
	VERTEX.z+=gust*.03*COLOR.r*COLOR.r;
	up_normal=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	NORMAL=normalize(up_normal);
	float patches=.5+.25*sin(place.x*.015+sin(.02*place.z))+.25*cos(place.z*.018+place.x*.015);
	vec3 low=mix(vec3(.065,.11,.035),vec3(.09,.135,.045),patches);
	vec3 high=mix(vec3(.15,.24,.075),vec3(.24,.30,.11),COLOR.g*.7);
	ALBEDO=mix(mix(low,high,COLOR.r)*mix(1.,.8,rain_wet),vec3(.78,.82,.88),snow_cover*COLOR.r);
	ROUGHNESS=.8;
	SPECULAR=.25;
}
