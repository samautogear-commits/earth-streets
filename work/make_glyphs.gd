extends SceneTree
# Bakes the letters and digits for number plates, signs and race numbers from Godot's own font (Open Sans, OFL).
func _initialize(): run()
func run():
	var v=SubViewport.new()
	v.size=Vector2i(36*64,96)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var bg=ColorRect.new()
	bg.color=Color.BLACK
	bg.size=v.size
	v.add_child(bg)
	var f=FontVariation.new()
	f.base_font=ThemeDB.fallback_font
	f.variation_embolden=.9
	var text="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	for i in 36:
		var l=Label.new()
		l.text=text[i]
		l.add_theme_font_override("font",f)
		l.add_theme_font_size_override("font_size",92)
		var w=f.get_string_size(text[i],HORIZONTAL_ALIGNMENT_LEFT,-1,92).x
		var k=minf(1.,56./w)
		l.scale=Vector2(k,1.22)
		l.position=Vector2(i*64+32-w*k*.5,-33)
		v.add_child(l)
	root.add_child(v)
	DisplayServer.window_set_position(Vector2i(-4200,0))
	for k in 4: await process_frame
	var im=v.get_texture().get_image()
	im.convert(Image.FORMAT_L8)
	im.save_png(ProjectSettings.globalize_path("res://glyphs.png"))
	print("GLYPHS ",im.get_size())
	quit()
