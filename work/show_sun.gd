extends "res://../show_rest.gd"
# Looks for black pixels in the sun while effects are switched off one at a time. Part: sunny
func dark():
	var at=town.cam.unproject_position(town.cam.global_position+town.sun.global_basis.z*4000.)
	var im=root.get_texture().get_image()
	var n=0
	for x in range(-9,10):
		for y in range(-9,10):
			var q=Vector2i(at)+Vector2i(x,y)
			if Rect2i(Vector2i.ZERO,im.get_size()).has_point(q) and im.get_pixelv(q).g<.5: n+=1
	return n
func measure(label):
	# Normal play, looking just beside the sun.
	var total=0
	for i in 20:
		var d=town.sun.global_basis.z
		town.yaw=atan2(-d.x,-d.z)+.05+i*.004
		town.pitch=asin(d.y)-.12+i*.003
		await process_frame
		await process_frame
		total+=dark()
	print(label," black pixels ",total)
func sunny():
	town.close()
	town.ui.visible=false
	town.pos=town.spawn+Vector3(10,0,20)
	town.pos.y=town.land_y(town.pos)
	await until(1,func(): return false)
	await measure("as is")
	for k in ["fog_enabled","glow_enabled","ssao_enabled"]:
		town.env.set(k,false)
		await measure(k+" off")
		town.env.set(k,true)
	town.life.visible=false
	await measure("no life")
	town.life.visible=true
	var s=town.env.sky.sky_material.shader
	var code=s.code
	s.code=code.replace("		COLOR=c;","		COLOR=clamp(c,vec3(0.),vec3(9.));")
	await measure("clamped to 9")
	s.code=code.replace("float sun=LIGHT0_ENABLED?max(0.,dot(EYEDIR,LIGHT0_DIRECTION)):0.;","float sun=LIGHT0_ENABLED?clamp(dot(EYEDIR,LIGHT0_DIRECTION),0.,.99999):0.;")
	await measure("sun below one")