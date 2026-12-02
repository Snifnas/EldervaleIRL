extends RefCounted

# Fitting changes vertex positions but preserves vertex order. Keep Godot's
# imported index buffers and convert their object-space errors to fitted units.
# The Godot 4.5.1 RenderingServer binding returns a recursive LOD array.
# ArrayMesh serializes each surface as alternating edge lengths and index bytes.
static func transformed(data: Dictionary, max_scale: float, mirrored: bool=false) -> Dictionary:
	var levels: Array=data.get("lods",[])
	var result: Dictionary={}
	for offset in range(0,levels.size(),2):
		var bytes: PackedByteArray=levels[offset+1]
		var indices: PackedInt32Array
		if int(data["vertex_count"])<=65536:
			indices.resize(bytes.size() >> 1)
			for i in range(indices.size()):
				indices[i]=bytes.decode_u16(i*2)
		else:
			indices=bytes.to_int32_array()
		if mirrored:
			for i in range(0,indices.size(),3):
				var second: int=indices[i+1]
				indices[i+1]=indices[i+2]
				indices[i+2]=second
		result[float(levels[offset])*max_scale]=indices
	return result
