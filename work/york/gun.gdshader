shader_type spatial;
render_mode cull_disabled;
// Gun metal, polymer, wood, skin and cloth. UV = metallic, roughness. UV2.x: 1 glowing sight, 2 clear glass with a red dot, 3 coated lens, 4 cloth.
#include "res://relief.gdshaderinc"
varying vec3 p;
float fine2(vec3 q){ return soft(q.zy*900.+q.x*700.); }
void vertex(){ p=VERTEX; }
void fragment(){
	int k=int(UV2.x+.5);
	vec3 c=COLOR.rgb;
	float metal=UV.x;
	float rough=UV.y;
	vec3 e=vec3(0.);
	if(k==0){
		float n=soft(p.zy*420.+p.x*300.);
		float fine=soft(p.zy*2600.+p.x*1900.);
		float hand1=soft(p.zy*46.+p.x*31.);
		if(metal>.3){
			// Blued or parkerised steel: brushed, with bright rubbed spots.
			c*=.86+.28*fine;
			float rub=smoothstep(.74,.92,hand1*.7+n*.35);
			c=mix(c,vec3(.33,.33,.34),rub*.35*metal);
			rough=clamp(rough+(n-.5)*.16-rub*.12,.06,1.);
		}else{
			// Polymer grain, or the figure of oiled walnut where the colour is warm.
			float warm=smoothstep(.012,.05,c.r-c.b)*step(c.r,.35);
			float grain=soft(vec2(p.z*34.+soft(p.zy*9.)*2.2,p.y*520.+p.x*260.));
			c*=mix(.88+.20*fine,.55+.85*grain,warm*.8);
			rough=clamp(mix(rough+(fine-.5)*.18,.34+.25*grain,warm*.7),.1,1.);
			NORMAL=normalize(NORMAL+vec3(fine-.5,n-.5,0.)*.16*(1.-warm));
		}
	}else if(k==1)e=c*1.6;
	else if(k==2){
		// Skin: uneven colour, fine creases
		float m=soft(p.zy*90.+p.x*70.);
		c*=mix(vec3(.88,.80,.78),vec3(1.06,1.02,1.),m);
		c*=.93+.10*fine2(p);
		rough=.52+.2*m;
		NORMAL=normalize(NORMAL+vec3(soft(p.zy*620.)-.5,soft(p.xz*620.)-.5,0.)*.22);
	}else if(k==3){
		float f=clamp(dot(NORMAL,VIEW),0.,1.);
		c=vec3(.004,.006,.010);
		e=mix(vec3(.10,.02,.16),vec3(.01,.05,.09),f)*.35;
		rough=.03; metal=.0;
	}else if(k==4){
		float w=sin(p.z*2600.+p.x*900.)*sin(p.y*2600.);
		c*=.82+.16*w+.25*soft(p.zy*60.+p.x*40.);
		rough=.95;
		NORMAL=normalize(NORMAL+vec3(soft(p.zy*38.)-.5,soft(p.xz*30.)-.5,0.)*.5);
	}
	// Where the view cuts through a part it is solid, not hollow.
	if(!FRONT_FACING&&k!=3){ c=vec3(.004); metal=0.; rough=1.; SPECULAR=0.; }
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=rough;
	EMISSION=e;
}
