extends SceneTree
# Makes relief maps from the surface pictures, so brick, asphalt, paving, grass and facades have real depth.
# R,G = slope along the picture's x and y, B = roughness, A = height (surfaces) or glass (facades).
# Godot.exe --headless --path york --script ../make_relief.gd -- <0..3 | facade>
func _initialize():
	var what=OS.get_cmdline_user_args()[0]
	if what=="facade": facade()
	else: surface(int(what))
	quit()
func lum(c): return c.r*.3+c.g*.59+c.b*.11
func blurred(im,k):
	var b=im.duplicate()
	b.resize(maxi(2,im.get_width()/k),maxi(2,im.get_height()/k),Image.INTERPOLATE_TRILINEAR)
	b.resize(im.get_width(),im.get_height(),Image.INTERPOLATE_CUBIC)
	return b
func write(h,w,rough,extra,strength,path,wrap=true):
	var out=PackedByteArray()
	out.resize(w*w*4)
	var at=0
	for y in w:
		var up=(y+w-1)%w if wrap else maxi(0,y-1)
		var dn=(y+1)%w if wrap else mini(w-1,y+1)
		for x in w:
			var l=(x+w-1)%w if wrap else maxi(0,x-1)
			var r=(x+1)%w if wrap else mini(w-1,x+1)
			var gx=(h[y*w+l]-h[y*w+r])*strength
			var gy=(h[up*w+x]-h[dn*w+x])*strength
			var n=Vector3(gx,gy,1.).normalized()
			out[at]=int(n.x*127.+127.5)
			out[at+1]=int(n.y*127.+127.5)
			out[at+2]=int(clampf(rough[y*w+x],0.,1.)*255.)
			out[at+3]=int(clampf(extra[y*w+x],0.,1.)*255.)
			at+=4
	Image.create_from_data(w,w,false,Image.FORMAT_RGBA8,out).save_png(ProjectSettings.globalize_path(path))
	print("wrote ",path)
func surface(j):
	var atlas=Image.load_from_file(ProjectSettings.globalize_path("res://materials.png"))
	atlas.convert(Image.FORMAT_RGBA8)
	var half=int(atlas.get_width()/2)
	var im=atlas.get_region(Rect2i((j%2)*half+3,int(j/2)*half+3,half-6,half-6))
	var w=im.get_width()
	var soft=blurred(im,24)
	var near=blurred(im,3)
	var h=PackedFloat32Array()
	var rough=PackedFloat32Array()
	h.resize(w*w)
	rough.resize(w*w)
	for y in w:
		for x in w:
			var c=near.get_pixel(x,y).lerp(im.get_pixel(x,y),.45)
			var v=lum(c)
			var d=v-lum(soft.get_pixel(x,y))
			var i=y*w+x
			match j:
				0:
					h[i]=.5+d*1.5
					rough[i]=clampf(.90-d*.9,.62,.97)
				1:
					h[i]=.6+maxf(d,-.3)*.9
					rough[i]=clampf(.84-d*.5,.6,.95)
				2:
					var hi=maxf(c.r,maxf(c.g,c.b))
					var s=(hi-minf(c.r,minf(c.g,c.b)))/maxf(hi,.01)
					var brick=smoothstep(.20,.46,s)
					h[i]=brick*.62+d*.55*brick+.18
					rough[i]=lerpf(.97,clampf(.84-d*.6,.7,.95),brick)
				3:
					h[i]=.5+d*1.6
					rough[i]=.92
	write(h,w,rough,h,[2.2,2.4,2.6,2.0][j],"res://relief%d.png"%j)
func facade():
	var im=Image.load_from_file(ProjectSettings.globalize_path("res://facade.png"))
	im.convert(Image.FORMAT_RGBA8)
	var w=im.get_width()
	var q=w/2
	var soft=blurred(im,24)
	# Window openings: first centre, spacing, half size, measured on the picture. Order: top left, top right, bottom left, bottom right.
	var rows=[[64.,125.,57.,83.,156.5,65.],[68.,124.,42.,87.,157.,50.],[70.,123.,38.,96.,154.5,56.],[63.,126.,57.,90.,156.,66.]]
	var h=PackedFloat32Array()
	var rough=PackedFloat32Array()
	var glass=PackedFloat32Array()
	h.resize(w*w)
	rough.resize(w*w)
	glass.resize(w*w)
	for y in w:
		for x in w:
			var k=(1 if x>=q else 0)+(2 if y>=q else 0)
			var r=rows[k]
			var u=float(x%q)
			var v=float(y%q)
			var i0=clampi(roundi((u-r[0])/r[1]),0,4)
			var j0=clampi(roundi((v-r[3])/r[4]),0,3)
			var e=minf(r[2]-absf(u-r[0]-i0*r[1]),r[5]-absf(v-r[3]-j0*r[4]))
			var g=smoothstep(-1.,2.5,e)
			var c=im.get_pixel(x,y)
			var d=lum(c)-lum(soft.get_pixel(x,y))
			var wall=.72+d*(1.1 if k==1 else .55)
			if k==1:
				var hi=maxf(c.r,maxf(c.g,c.b))
				wall-=.16*(1.-smoothstep(.16,.42,(hi-minf(c.r,minf(c.g,c.b)))/maxf(hi,.01)))
			var i=y*w+x
			h[i]=lerpf(wall,.12,g)
			rough[i]=lerpf([.38,.90,.84,.40][k],.06,g)
			glass[i]=g
	write(h,w,rough,glass,2.2,"res://facade_relief.png",false)
