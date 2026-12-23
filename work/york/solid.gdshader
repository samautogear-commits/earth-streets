shader_type spatial;
// Plain painted or stone parts of buildings that can be mined away.
uniform vec4 tint : source_color=vec4(1.);
uniform sampler2D skin : source_color,filter_linear_mipmap_anisotropic,repeat_enable,hint_default_white;
uniform float skinned=0.;
uniform float grain=.3;
uniform float gloss=.78;
uniform float metal=0.;
uniform vec4 glow : source_color=vec4(0.);
varying vec3 at;
varying vec3 wn;
varying flat float span;
#include "res://relief.gdshaderinc"
#include "res://cuts.gdshaderinc"
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	span=max(length(MODEL_MATRIX[0].xyz),max(length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)));
}
void fragment(){
	vec3 n=normalize(wn);
	if(torn(at,n,span))discard;
	vec3 c=tint.rgb;
	if(skinned>.5){
		vec3 w=pow(abs(n),vec3(6.)); w/=w.x+w.y+w.z;
		vec3 q=at*grain;
		c*=texture(skin,q.zy*vec2(1.,-1.)).rgb*w.x+texture(skin,q.xz).rgb*w.y+texture(skin,q.xy*vec2(1.,-1.)).rgb*w.z;
	}
	if(glow.a<=0.&&metal<.4)c=aged(c,abs(n.y)>.7?at.xz:vec2(at.x+at.z,at.y),99.,.55);
	ALBEDO=c; ROUGHNESS=gloss; METALLIC=metal; EMISSION=glow.rgb*glow.a;
}
