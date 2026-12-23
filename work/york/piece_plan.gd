extends RefCounted
# Realistic furniture (mint.gg, CC0): how large each model is, and which models make up which piece of furniture.
# Size: w wide, h high or d deep, in metres. Models stand with their back against the wall, facing the room.
const MODELS={
	"beige-three-seat-sofa":{"w":2.1},"blue-velvet-sofa":{"w":2.05},"modern-gray-sofa":{"w":2.1},"black-leather-sofa":{"w":2.1},
	"wingback-armchair":{"w":.82},"leather-armchair":{"w":1.0},"mid-century-lounge-chair":{"w":.78},"modern-wood-coffee-table":{"w":.95},"glass-coffee-table":{"w":1.1},
	"tv-stand-cabinet":{"w":1.65},"flat-screen-tv":{"w":1.25,"turn":PI},"tall-white-bookcase":{"w":.92},"wooden-bookshelf":{"w":.85},
	"fiddle-leaf-fig-in-pot":{"h":1.65},"potted-monstera-plant":{"h":1.05},"potted-snake-plant":{"h":.95},"modern-floor-lamp":{"h":1.62},"modern-wooden-sideboard":{"w":1.5},
	"oak-dining-table":{"w":1.55},"upholstered-dining-chair":{"h":.86},"oak-dining-chair":{"h":.98},"double-door-refrigerator":{"h":1.80},"kitchen-gas-stove":{"w":.70},
	"kitchen-cabinet":{"w":.98},"stainless-steel-range-hood":{"w":.70},"wooden-kitchen-island":{"w":1.5},"upholstered-queen-bed":{"w":1.92},"double-bed-with-headboard":{"w":1.65},
	"wooden-platform-bed":{"w":1.94},"wooden-nightstand":{"w":.46},"bedside-table-lamp":{"h":.44},"sliding-door-wardrobe":{"w":1.50},"bedroom-wardrobe":{"w":1.15},"chest-of-drawers":{"w":.68},
	"wooden-office-desk":{"w":1.5},"office-desk-chair":{"h":1.18},"open-laptop-computer":{"w":.34},"white-porcelain-toilet":{"h":.80},"wooden-bathroom-vanity":{"w":.72},
	"modern-freestanding-bathtub":{"w":1.62},"front-load-washing-machine":{"w":.60}}
# Each piece: one of several arrangements; each part is [model, x, y, z, turn].
const SETS={
	"sofa":[[["beige-three-seat-sofa",0,0,.02,0]],[["blue-velvet-sofa",0,0,.02,0]],[["modern-gray-sofa",0,0,.02,0]],[["black-leather-sofa",0,0,.02,0]]],
	"armchair":[[["wingback-armchair",0,0,.05,0]],[["leather-armchair",0,0,.05,0]],[["mid-century-lounge-chair",0,0,.08,0]]],
	"coffee":[[["modern-wood-coffee-table",0,0,0,0]],[["glass-coffee-table",0,0,0,0]]],
	"tv":[[["tv-stand-cabinet",0,0,.03,0],["flat-screen-tv",0,.48,.12,0]]],
	"shelf":[[["tall-white-bookcase",0,0,.02,0]],[["wooden-bookshelf",0,0,.02,0]]],
	"plant":[[["fiddle-leaf-fig-in-pot",0,0,0,0]],[["potted-monstera-plant",0,0,0,0]],[["potted-snake-plant",0,0,.04,0]]],
	"floorlamp":[[["modern-floor-lamp",0,0,.03,0]]],
	"sideboard":[[["modern-wooden-sideboard",0,0,.02,0],["bedside-table-lamp",-.5,.42,.10,0]],[["modern-wooden-sideboard",0,0,.02,0]]],
	"diningset":[[["oak-dining-table",0,0,.62,0],["upholstered-dining-chair",-.38,0,.10,0],["upholstered-dining-chair",.38,0,.10,0],["upholstered-dining-chair",-.38,0,2.0,PI],["upholstered-dining-chair",.38,0,2.0,PI]],
		[["oak-dining-table",0,0,.62,0],["oak-dining-chair",-.38,0,.14,0],["oak-dining-chair",.38,0,.14,0],["oak-dining-chair",-.38,0,1.96,PI],["oak-dining-chair",.38,0,1.96,PI]]],
	"kitchenrun":[[["kitchen-cabinet",-.85,0,.01,0],["kitchen-gas-stove",0,0,.01,0],["kitchen-cabinet",.85,0,.01,0],["stainless-steel-range-hood",0,1.62,.01,0]]],
	"fridge":[[["double-door-refrigerator",0,0,.03,0]]],
	"island":[[["wooden-kitchen-island",0,0,.05,0]]],
	"bed":[[["upholstered-queen-bed",0,0,.01,0]],[["double-bed-with-headboard",0,0,.01,0]],[["wooden-platform-bed",0,0,.01,0]]],
	"nightstand":[[["wooden-nightstand",0,0,.02,0],["bedside-table-lamp",0,.52,.10,0]]],
	"wardrobe":[[["sliding-door-wardrobe",0,0,.02,0]],[["bedroom-wardrobe",0,0,.02,0]]],
	"dresser":[[["chest-of-drawers",0,0,.02,0]]],
	"desk":[[["wooden-office-desk",0,0,.02,0],["office-desk-chair",0,0,1.22,PI],["open-laptop-computer",-.1,.70,.2,0]]],
	"toilet":[[["white-porcelain-toilet",0,0,.01,0]]],
	"basin":[[["wooden-bathroom-vanity",0,0,.01,0]]],
	"tub":[[["modern-freestanding-bathtub",0,0,.05,0]]],
	"washer":[[["front-load-washing-machine",0,0,.02,0]]]}
static var loaded={}
static var rough={}
static func get_rough(slug):
	# The coarsest version that still has the outline to a few centimetres, for shadows.
	if not rough.has(slug):
		var m=get_mesh(slug)
		var d=RenderingServer.mesh_get_surface(m.get_rid(),0)
		var best=null
		for l in d.get("lods",[]): if l.edge_length<.08: best=l
		if best==null: rough[slug]=m
		else:
			var a=m.surface_get_arrays(0)
			var raw=best.index_data
			var idx=PackedInt32Array()
			if d.vertex_count<=65536:
				idx.resize(raw.size()/2)
				for i in idx.size(): idx[i]=raw.decode_u16(i*2)
			else: idx=raw.to_int32_array()
			a[Mesh.ARRAY_INDEX]=idx
			var r=ArrayMesh.new()
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			r.surface_set_material(0,m.surface_get_material(0))
			rough[slug]=r
	return rough[slug]
static func path(slug): return "res://pieces/%s.res"%slug
static func ask():
	for s in MODELS: ResourceLoader.load_threaded_request(path(s))
static func get_mesh(slug):
	if not loaded.has(slug):
		var m=ResourceLoader.load_threaded_get(path(slug)) if ResourceLoader.load_threaded_get_status(path(slug)) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED] else load(path(slug))
		var s=ShaderMaterial.new()
		s.shader=preload("res://piece.gdshader")
		s.set_shader_parameter("skin",m.albedo)
		s.set_shader_parameter("surface",m.surface)
		s.set_shader_parameter("relief_map",m.normal)
		if slug in ["bedside-table-lamp","modern-floor-lamp"]: s.set_shader_parameter("shade",m.size.y*(.52 if slug[0]=="b" else .74))
		m.body.surface_set_material(0,s)
		loaded[slug]=m.body
	return loaded[slug]
