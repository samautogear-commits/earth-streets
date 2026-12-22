shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world.xz;
	vec2 pitch=vec2(5400.,5800.);
	vec2 local=mod(p+pitch*.5,pitch)-pitch*.5;
	vec2 d=abs(local);
	float farfade=smoothstep(120.,1200.,length(world-CAMERA_POSITION_WORLD));
	vec3 field=texture(grass,p*.13).rgb;
	vec3 rock=texture(paving,p*.019).rgb;
	vec3 tar=texture(asphalt,p*.22).rgb;
	vec3 concrete=texture(paving,p*.22).rgb;
	float patches=.5+.25*sin(p.x*.006+sin(.007*p.y))+.25*cos(p.y*.011+p.x*.008);
	vec3 base=field*mix(vec3(.46,.67,.65),vec3(.84,1.09,.91),patches);
	base=mix(base,rock*vec3(.58,.55,.52),smoothstep(255.,765.,world.y));
	base=mix(base,vec3(.84,.89,.91),smoothstep(615.,755.,world.y+patches*65.));
	bool metro=length(p-local)>10.;
	bool city=metro&&max(d.x,d.y)<1120.;
	bool strip=metro&&d.x<26.&&local.y>1070.&&local.y<2135.;
	vec2 lane=city?abs(mod(local+90.,180.)-90.):d;
	float lateral=min(lane.x,lane.y);
	float along=lane.x<lane.y?p.y:p.x;
	bool outside=abs(p.x)>1870.||abs(p.y)>1970.;
	if(city||(metro&&local.x>20.&&local.x<160.&&local.y>1470.&&local.y<1830.))base=concrete;
	if(outside&&lateral<(city?12.5:10.5)){
		base=tar;
		float line=1.-smoothstep(.09,.17,abs(lateral-.39));
		float dash=step(5.,mod(along,10.))*(1.-smoothstep(.06,.13,abs(lateral-5.7)));
		if(!city||max(lane.x,lane.y)>13.) {
			base=mix(base,vec3(.94,.57,.075),line*(1.-farfade));
			base=mix(base,vec3(.84,.84,.79),dash*(1.-farfade));
		}
		if(city&&abs(max(lane.x,lane.y)-15.)<1.9&&lateral<11.5&&mod(lateral,1.8)<1.05)base=mix(base,vec3(.84),.76*(1.-farfade));
	}
	if(strip)base=tar;
	ALBEDO=base;
	ROUGHNESS=.9;
}

