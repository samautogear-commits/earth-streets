extends SceneTree
# Builds leaves.png from Poly Haven scans (CC0): tree_small_02 leaves and fir_sapling_medium twigs.
# Godot_console.exe --headless --path york --script ../make_leaves.gd -- <folder with the jpgs> <out.png>
const LEAF=[[127,98,68,36,20],[110,240,80,42,-22],[138,373,76,45,-12],[118,510,58,34,-15],[122,658,78,43,-20],[150,792,75,44,-12],[135,930,60,35,-12],[293,89,56,20,8],[308,218,62,33,0],[303,327,54,34,20],[328,468,80,44,6],[346,594,80,46,-10],[350,825,80,43,8],[368,950,78,46,-10]]
# x, y, width, height, foot x, foot y
const FIR=[[190,40,250,285,313,318],[665,35,300,345,827,376],[310,405,350,392,494,793],[645,460,340,392,808,848]]
var out
func _initialize():
	var a=OS.get_cmdline_user_args()
	seed(77)
	out=Image.create(2048,1024,false,Image.FORMAT_RGBA8)
	var d=Image.load_from_file(a[0]+"/tree_small_02_leaves_diff_1k.jpg")
	var m=Image.load_from_file(a[0]+"/tree_small_02_leaves_alpha_1k.jpg")
	var twigs=[]
	for i in 9:
		var an=TAU*i/9.+randf()*.4
		twigs.append([Vector2(512,512),Vector2(512,512)+Vector2.from_angle(an)*randf_range(330,430),an])
	for t in twigs: stroke(t[0],t[1],5.)
	for layer in 3:
		for t in twigs:
			for j in 17:
				var f=randf_range(.02,1.05)
				var p=t[0].lerp(t[1],f)+Vector2(randfn(0.,48.),randfn(0.,48.))
				if p.distance_to(Vector2(512,512))>455.: continue
				var an=t[2]+randf_range(-1.25,1.25)
				leaf(d,m,LEAF.pick_random(),p,an,randf_range(.44,.62),[.50,.80,1.08][layer]*randf_range(.86,1.12))
	d=Image.load_from_file(a[0]+"/fir_sapling_medium_twigs_diff_1k.jpg")
	m=Image.load_from_file(a[0]+"/fir_sapling_medium_twigs_alpha_1k.jpg")
	for layer in 3:
		for i in 9:
			var an=TAU*(i+layer*.33)/9.+randf()*.25
			twig(d,m,FIR.pick_random(),Vector2(1536,512)+Vector2.from_angle(an)*randf_range(0,60),an,randf_range(1.0,1.22),[.55,.82,1.08][layer])
	out.save_png(a[1])
	quit()
func put(x,y,c,shade,al):
	if al<.5 or x<0 or y<0 or x>=2048 or y>=1024: return
	# Even out the scan's own green, so each kind of tree keeps its colour.
	var v=c if x>=1026 else Color(c.r/.30*.60,c.g/.44*.62,c.b/.25*.56)*shade
	out.set_pixel(x,y,Color(clampf(v.r,0,1),clampf(v.g,0,1),clampf(v.b,0,1),1.))
func leaf(d,m,l,p,an,k,shade):
	# The stem end sits at p and the leaf points along an.
	var r=deg_to_rad(l[4])
	var reach=int(l[2]*2.2*k)
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var q=Vector2(x,y).rotated(-an)/k
			# q.x runs from the stem to the tip.
			var e=Vector2(l[2]*1.08-q.x,q.y)
			if pow(e.x/(l[2]*1.10),2.)+pow(e.y/(l[3]*1.08),2.)>1.: continue
			var s=Vector2(l[0],l[1])+e.rotated(r)
			if s.x<0 or s.y<0 or s.x>1023 or s.y>1023: continue
			put(int(p.x)+x,int(p.y)+y,d.get_pixelv(Vector2i(s)),shade*(1.-.18*absf(e.y)/l[3]),m.get_pixelv(Vector2i(s)).r)
func twig(d,m,l,p,an,k,shade):
	var reach=int(l[3]*1.15*k)
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var q=Vector2(x,y).rotated(-an-PI*.5)/k
			var s=Vector2(l[4],l[5])+q
			if s.x<l[0] or s.y<l[1] or s.x>=l[0]+l[2] or s.y>=l[1]+l[3]: continue
			if int(p.x)+x<1026: continue
			var c=d.get_pixelv(Vector2i(s))
			var g=clampf((c.r*.3+c.g*.59+c.b*.11)*2.3,0.,1.)
			if s.x>890. and s.y>730.: continue
			put(int(p.x)+x,int(p.y)+y,Color(lerpf(g,c.r*2.4,.35),lerpf(g,c.g*2.0,.35),lerpf(g,c.b*2.8,.25))*shade,1.,m.get_pixelv(Vector2i(s)).r)
func stroke(a,b,w):
	var n=int(a.distance_to(b))
	for i in n:
		var p=a.lerp(b,i/float(n))
		var r=lerpf(w,1.5,i/float(n))
		for y in range(-5,6):
			for x in range(-5,6):
				if Vector2(x,y).length()<=r: out.set_pixel(int(p.x)+x,int(p.y)+y,Color(.36,.30,.22,1.))
