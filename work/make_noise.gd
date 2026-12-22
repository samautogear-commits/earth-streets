extends SceneTree
# One small picture of random dots; shaders read smooth noise from it instead of computing it.
func _initialize():
	var r=RandomNumberGenerator.new()
	r.seed=4242
	var d=PackedByteArray()
	for i in 65536: d.append(r.randi()%256)
	Image.create_from_data(256,256,false,Image.FORMAT_L8,d).save_png(ProjectSettings.globalize_path("res://noise.png"))
	quit()
