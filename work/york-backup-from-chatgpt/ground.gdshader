shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D streets : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D central : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 york;
uniform float size;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world.xz;
	vec3 field=texture(grass,p*.13).rgb;
	vec3 tar=texture(asphalt,p*.22).rgb*.75;
	vec3 stone=texture(paving,p*.22).rgb;
	float patches=.5+.25*sin(p.x*.015+sin(.02*p.y))+.25*cos(p.y*.018+p.x*.015);
	vec3 base=field*mix(vec3(.46,.67,.65),vec3(.83,1.04,.92),patches);
	base=mix(base,stone*.74,smoothstep(1800.,3150.,world.y));
	base=mix(base,vec3(.84,.89,.91),smoothstep(3400.,4250.,world.y));
	vec3 zones=texture(streets,UV).rgb;
	float m=zones.r;
	vec3 ground=base*(1.-zones.g*.25);
	if(zones.b>.26) ground=mix(vec3(.05,.21,.32),vec3(.11,.34,.39),patches);
	if(m>.1)ground=stone;
	if(m>.45)ground=tar;
	if(zones.b<.1)ground=mix(ground,tar,smoothstep(.36,.68,m));
	vec2 off=UV*size-york;
	vec3 lanes=texture(central,(off+.125)/768.+.5).rgb;
	if(length(off)<340.){
		vec3 special=mix(base,stone,lanes.g);
		special=mix(special,tar,lanes.r);
		special=mix(special,lanes.b>.67?vec3(.95,.61,.16):vec3(.86),min(1.,lanes.b*2.));
		ground=mix(special,ground,smoothstep(324.,340.,length(off)));
	}
	ALBEDO=ground;
	ROUGHNESS=zones.b>.25?.21:.87;
}
