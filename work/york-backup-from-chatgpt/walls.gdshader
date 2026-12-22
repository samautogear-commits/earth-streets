shader_type spatial;
render_mode cull_disabled;
uniform sampler2D facade : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
	vec2 id=vec2(step(.5,COLOR.r),step(.5,fract(COLOR.r*2.)));
	vec2 coord=fract(UV/16.);
	vec2 gradx=dFdx(UV)/32.;
	vec2 grady=dFdy(UV)/32.;
	vec3 pane=textureGrad(facade,(id+coord*.983+.008)*.5,gradx,grady).rgb;
	vec3 block=texture(brick,UV*.25).rgb;
	vec3 roof=texture(paving,UV*.15).rgb;
	if(COLOR.b>.65){
		pane=roof*mix(vec3(.14,.16,.17),vec3(.68,.34,.22),COLOR.r);
	}else if(COLOR.r<.25){
		vec2 d=abs(fract(UV/vec2(3.33,3.04))-.5);
		pane=block*.92;
		if(d.x<.28&&d.y<.29)pane=vec3(.79,.77,.71);
		if(d.x<.25&&d.y<.266&&d.x>.014&&abs(d.y-.143)>.009)pane=vec3(.075,.13,.165);
	}
	ALBEDO=pane*mix(.57,1.14,COLOR.g);
	EMISSION=pane*.12;
	ROUGHNESS=COLOR.b>.65?.88:.51;
}
