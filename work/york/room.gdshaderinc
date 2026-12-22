float dice(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5);}
// A room behind the glass: walls, floor, ceiling, back wall and curtains, seen in true perspective.
vec3 room(vec2 cell_uv,vec3 ray,vec2 id,out float glow){
	float deep=1.15;
	vec3 inv=1./max(abs(ray),vec3(.0004));
	vec2 room_at=cell_uv;
	vec2 edge=vec2(ray.x>0.?1.-room_at.x:room_at.x,ray.y>0.?1.-room_at.y:room_at.y);
	float tx=edge.x*inv.x;
	float ty=edge.y*inv.y;
	float tz=deep*inv.z;
	float t=min(tx,min(ty,tz));
	vec3 hit=vec3(room_at,0.)+ray*t;
	float depth=clamp(abs(hit.z)/deep,0.,1.);
	float pick=dice(id+17.);
	vec3 paint=mix(mix(vec3(.62,.57,.48),vec3(.50,.55,.56),step(.4,pick)),vec3(.60,.50,.42),step(.75,pick));
	vec3 c=paint;
	if(t==ty)c=ray.y>0.?vec3(.26,.18,.12)*(.8+.3*step(.5,fract(hit.x*6.))):vec3(.72,.71,.68);
	else if(t==tz){
		// Something against the back wall: a picture, or a wardrobe.
		vec2 q=abs(hit.xy-vec2(.32+.36*pick,.42))-vec2(.10,.08+.05*pick);
		if(max(q.x,q.y)<0.)c=mix(vec3(.16,.20,.24),vec3(.48,.32,.20),dice(id+5.));
		if(hit.y>.68&&abs(hit.x-.5)<.30)c=mix(vec3(.17,.19,.24),vec3(.35,.24,.18),pick);
	}
	glow=(1.-depth*.45)*(.55+.6*smoothstep(.9,.1,length(hit.xy-vec2(.5,.12))));
	return c;
}
