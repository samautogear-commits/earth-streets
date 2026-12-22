shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 facing;
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;}
void fragment(){NORMAL=normalize(facing);ALBEDO=texture(brick,UV).rgb*COLOR.rgb*1.15;ROUGHNESS=.9;}
