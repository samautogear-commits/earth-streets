shader_type spatial;
// Furniture with its own pictures. Light indoors behaves as in home.gdshader.
global uniform float night;
uniform sampler2D skin : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D surface : filter_linear_mipmap,repeat_enable;
uniform sampler2D relief_map : hint_normal,filter_linear_mipmap,repeat_enable;
// Above this height the piece is a lampshade.
uniform float shade=99.;
varying float up1;
void vertex(){up1=VERTEX.y;}
void fragment(){
	vec3 c=texture(skin,UV).rgb;
	vec3 s=texture(surface,UV).rgb;
	NORMAL_MAP=texture(relief_map,UV).rgb;
	NORMAL_MAP_DEPTH=1.;
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float corner1=mix(.45,1.,smoothstep(-.02,.60,up1));
	if(n.y<-.6)corner1*=.45;
	ALBEDO=c*c*.25+c*.75;
	ROUGHNESS=clamp(s.g,.06,1.);
	METALLIC=s.b;
	SPECULAR=.45;
	AO=.40*corner1*mix(.6,1.,s.r);
	AO_LIGHT_AFFECT=.12;
	EMISSION=c*vec3(1.,.93,.82)*(.030+.035*night)*corner1;
	if(up1>shade)EMISSION=c*vec3(1.,.82,.55)*mix(.8,1.9,night);
}
