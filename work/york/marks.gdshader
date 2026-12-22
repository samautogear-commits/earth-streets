shader_type spatial;
render_mode cull_disabled;
varying vec3 facing;
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;}
void fragment(){NORMAL=normalize(facing);ALBEDO=COLOR.rgb*.82;ROUGHNESS=.85;}
