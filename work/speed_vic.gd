extends "res://../speed28.gd"
# What costs time inside the undercover car? Part: speedvic
func speedvic():
	await big()
	var v=board()
	town.third=false
	await timing("all on",100)
	v.set("mirror_every",1000000)
	await timing("no mirrors",100)
	v.probe.update_mode=ReflectionProbe.UPDATE_ONCE
	v.probe_wait=1e9
	await timing("no mirrors, probe still",100)
	v.probe.reflection_mask=0
	await timing("no probe at all",100)
	town.env.ssao_enabled=false
	await timing("no ssao",100)
	town.env.ssao_enabled=true
	v.body.visible=false
	await timing("no car body",100)
	v.body.visible=true
	v.probe.reflection_mask=2
	v.probe_wait=0.
	v.set("mirror_every",3)
	v.mirror.mesh_lod_threshold=6.
	v.rear_cam.far=260.
	await timing("mirror 3rd frame, 260 m",100)
	town.sun.directional_shadow_max_distance=town.sun.directional_shadow_max_distance*.6
	await timing("shorter shadows too",100)
