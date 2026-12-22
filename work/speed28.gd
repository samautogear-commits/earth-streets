extends "res://../show_vic.gd"
# Frame times at 1080p. Parts: speedhome speedcity
func timing(label,n=150):
	town.ui.visible=true
	await frames(30)
	var times=[]
	for i in n:
		var t=Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec()-t)/1000.)
	times.sort()
	print("TIME %-28s median %.1f  slow1in20 %.1f  worst %.1f  GPU %.1f CPU %.1f draws %d"%[label,times[n/2],times[int(n*.95)],times[-1],RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func big():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_position(Vector2i.ZERO)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	town.close()
	await until(3,func(): return false)
	print("size ",root.size)
func speedhome():
	await big()
	await timing("walking at 100 York")
	var v=board()
	town.third=true
	town.yaw=v.car.rotation.y
	await timing("undercover car, outside")
	town.third=false
	await timing("undercover car, inside")
	town.test_key(KEY_W,true)
	await timing("driving it, inside")
	town.test_key(KEY_W,false)
	town.third=true
	town.hour=21.6
	v.lights()
	v.wail()
	await until(1.5,func(): return false)
	await timing("night, lights and siren")
	town.third=false
	await timing("night, lights, inside")
func speedcity():
	town.trip("Times Square")
	await until(40,func(): return town.chunks.size()>=9)
	await ready_near(20000)
	await big()
	town.hour=10.
	await timing("Times Square, day")
	town.hour=21.5
	sky_now("Rain")
	await until(3,func(): return false)
	await timing("Times Square, rain at night")
	town.bring_vic()
	var v=board()
	town.third=true
	v.lights()
	await until(1,func(): return false)
	await timing("same, police lights")
	await snap("cop_city",false)
