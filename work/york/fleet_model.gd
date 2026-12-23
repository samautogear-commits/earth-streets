extends Resource
# One finished vehicle: body, wheels and spinning parts, with their pictures. Made by bake_fleet.gd. Its length is 1.
@export var slug=""
@export var size=Vector3.ONE
@export var body:ArrayMesh
@export var wheels:Array=[]
@export var hubs:PackedVector3Array
@export var radii:PackedFloat32Array
@export var spinners:Array=[]
@export var spin_at:PackedVector3Array
@export var spin_axis:PackedInt32Array
@export var spin_r:PackedFloat32Array
@export var top:PackedFloat32Array
@export var paint=Color.WHITE
@export var repaint=false
@export var albedo:Texture2D
@export var surface:Texture2D
@export var normal:Texture2D
