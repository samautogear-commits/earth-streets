extends SceneTree
# Turns scanned CC0 surfaces from Poly Haven (polyhaven.com) into the game's own surface files.
# surf_<name>.webp is the colour. surf_<name>_r.webp packs R,G = slope along the picture's x and y, B = roughness, A = height.
# Godot.exe --headless --path york --script ../make_surfaces.gd -- <folder with the 2K jpgs> <road|walk|brick|litter|bark>
const SETS={"road":["asphalt_02",2048],"walk":["asphalt_04",2048],"brick":["red_brick",2048],"litter":["leafy_grass",1024],"bark":["tree_bark_03",1024]}
func _initialize():
	var a=OS.get_cmdline_user_args()
	make(a[0],a[1])
	quit()
func read(dir,name,part,size):
	var im=Image.load_from_file("%s/%s_%s.jpg"%[dir,name,part])
	im.convert(Image.FORMAT_RGB8)
	if im.get_width()!=size: im.resize(size,size,Image.INTERPOLATE_LANCZOS)
	return im.get_data()
func make(dir,what):
	var w=SETS[what][1]
	var n=SETS[what][0]
	var c=read(dir,n,"diff",w)
	var nor=read(dir,n,"nor_gl",w)
	var ro=read(dir,n,"rough",w)
	var hi=read(dir,n,"disp",w)
	var out=PackedByteArray()
	out.resize(w*w*4)
	# Height uses its full range, whatever the scan was saved with.
	var lo=255
	var top=0
	for i in range(0,w*w,97):
		lo=mini(lo,hi[i*3])
		top=maxi(top,hi[i*3])
	var span=255./maxf(1.,top-lo)
	var slab=w/3.
	var tone=[.93,1.02,.97,1.04,.95,1.,.98,1.05,.94]
	for y in w:
		for x in w:
			var i=y*w+x
			var k=i*3
			var gx=nor[k]
			var gy=255-nor[k+1]
			var h=clampi(int((hi[k]-lo)*span),0,255)
			var r=ro[k]
			if what=="walk":
				# Three by three slabs with tooled joints and softly rounded edges.
				var fx=fposmod(x+.5,slab)
				var fy=fposmod(y+.5,slab)
				var dx=minf(fx,slab-fx)
				var dy=minf(fy,slab-fy)
				var d=minf(dx,dy)
				var t=tone[int(x/slab)%3+int(y/slab)%3*3]*1.22
				if d<2.5:
					t*=.50
					h=int(h*.25)
				elif d<15.:
					var e=1.-(d-3.5)/11.5
					t*=1.-.10*e
					if dx<dy: gx=clampi(gx+int((1. if fx>slab*.5 else -1.)*78.*e),0,255)
					else: gy=clampi(gy+int((1. if fy>slab*.5 else -1.)*78.*e),0,255)
				for q in 3: c[k+q]=clampi(int(c[k+q]*t),0,255)
			out[i*4]=gx
			out[i*4+1]=gy
			out[i*4+2]=r
			out[i*4+3]=h
	Image.create_from_data(w,w,false,Image.FORMAT_RGB8,c).save_webp(ProjectSettings.globalize_path("res://surf_%s.webp"%what),true,.93)
	Image.create_from_data(w,w,false,Image.FORMAT_RGBA8,out).save_webp(ProjectSettings.globalize_path("res://surf_%s_r.webp"%what),true,.95)
	print("wrote ",what)
