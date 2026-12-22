extends RefCounted
var b:PackedByteArray
var offset:int=0
var limit:int=0
func u()->int:
	var n:int=0
	var shift:int=0
	while offset<limit and shift<=63:
		var v:int=b[offset]
		offset+=1
		n|=(v&127)<<shift
		if v<128: return n
		shift+=7
	return n
func read_fields(start:int,end:int):
	offset=start
	var data={}
	while offset<end and offset<limit:
		var tag=u()
		var i=tag>>3
		var val
		match tag&7:
			0: val=u()
			1:
				if offset+8>limit: break
				val=b.decode_double(offset)
				offset+=8
			2:
				var n=u()
				if n<0 or n>limit-offset: break
				val=Vector2i(offset,offset+n)
				offset+=n
			5:
				if offset+4>limit: break
				val=b.decode_float(offset)
				offset+=4
			_: break
		if not data.has(i): data[i]=[]
		data[i].append(val)
	return data
func group(v):
	return read_fields(v.x,v.y)
func string(v):
	return b.slice(v.x,v.y).get_string_from_utf8()
func delta()->int:
	var k=u()
	return (k>>1)^(-(k&1))
func decode(bytes):
	b=bytes
	limit=b.size()
	if limit>2 and b[0]==31 and b[1]==139:
		b=b.decompress_dynamic(33554432,FileAccess.COMPRESSION_GZIP)
		limit=b.size()
	var result=[]
	for ref in read_fields(0,limit).get(3,[]):
		var layer=group(ref)
		if not layer.has(1): continue
		var name1=string(layer[1][0])
		if name1 not in ["building","transportation","water","waterway","aeroway","landcover","park","transportation_name","poi","place","landuse","housenumber"]: continue
		var scale=1./layer.get(5,[4096])[0]
		var keys=[]
		var values=[]
		for tag in layer.get(3,[]): keys.append(string(tag))
		for value in layer.get(4,[]):
			var fields=group(value)
			var v=null
			for k in fields:
				v=fields[k][0]
				if k==1: v=string(v)
				elif k==6: v=(v>>1)^(-(v&1))
			values.append(v)
		var named=name1 in ["transportation_name","poi","place"]
		for feature in layer.get(2,[]):
			var info=group(feature)
			if not info.has(4): continue
			var props={}
			if info.has(2):
				var indexes=info[2][0]
				offset=indexes.x
				while offset<indexes.y and offset<limit:
					var i=u()
					var j=u()
					if i>=0 and i<keys.size() and j>=0 and j<values.size(): props[keys[i]]=values[j]
			if named and not props.has("name"): continue
			if props.get("brunnel","")=="tunnel": continue
			var path=info[4][0]
			offset=path.x
			var x:int=0
			var z:int=0
			var poly=PackedVector2Array()
			while offset<path.y and offset<limit:
				var cmd=u()
				if (cmd&7)==7: continue
				if (cmd&7) not in [1,2] or cmd>>3>100000: break
				if (cmd&7)==1 and poly.size()>1:
					result.append([name1,poly,props,info.get(3,[0])[0]])
					poly=PackedVector2Array()
				for j in cmd>>3:
					if offset>=limit: break
					x+=delta()
					z+=delta()
					poly.append(Vector2(x*scale,z*scale))
			if poly.size()>0: result.append([name1,poly,props,info.get(3,[0])[0]])
	return result

