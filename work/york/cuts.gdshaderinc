global uniform sampler2D cut_map;
global uniform vec3 cut_origin;
global uniform vec4 room_a;
global uniform vec4 room_b;
// Inside or on the walls of the building whose rooms are open to view: its windows are clear then.
bool open_house(vec3 p){
	if(room_b.x<=0.||p.y<room_b.z||p.y>room_b.w)return false;
	vec2 d=p.xz-room_a.xy;
	return abs(dot(d,room_a.zw))<room_b.x&&abs(dot(d,vec2(-room_a.w,room_a.z)))<room_b.y;
}
// Has the one metre block at this place been dug out? Ask half a metre behind the surface.
bool excavated(vec3 p){
	ivec3 u=ivec3(floor(vec3(p.x+.5,p.y,p.z+.5))-cut_origin);
	if(u.x<0||u.y<0||u.z<0||u.x>=128||u.y>=64||u.z>=128)return false;
	return texelFetch(cut_map,ivec2(u.x+(u.y&7)*128,u.z+(u.y>>3)*128),0).r>.5;
}
// The same for something fixed to a wall: it goes when the wall behind or beside it goes.
bool torn(vec3 p,vec3 n,float size){
	if(cut_origin.y<-90000.)return false;
	if(excavated(p-n*.5))return true;
	if(size>3.2)return false;
	return excavated(p)||excavated(p+vec3(.6,0.,0.))||excavated(p-vec3(.6,0.,0.))||excavated(p+vec3(0.,0.,.6))||excavated(p-vec3(0.,0.,.6));
}
