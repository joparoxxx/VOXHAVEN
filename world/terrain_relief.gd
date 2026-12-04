extends RefCounted
## Shallow rectangular voxel relief, separate visual-only chunk pass.
const World = preload("res://world/voxel_world.gd")
const MAX_PATCHES := 96
const RESERVED_GRASS_TOP := 64
const TRIANGLES_PER_PATCH := 10

static func _quad(vertices: PackedVector3Array,normals: PackedVector3Array,uvs: PackedVector2Array,colors: PackedColorArray,points: Array,tex: Array,normal: Vector3,tint: Color) -> void:
	for j in [0,2,1,0,3,2]:
		vertices.append(points[j])
		normals.append(normal)
		uvs.append(tex[j])
		colors.append(tint)

static func append_patch(vertices: PackedVector3Array,normals: PackedVector3Array,uvs: PackedVector2Array,colors: PackedColorArray,p: Vector3i,d: Vector3i,global_p: Vector3i,corners: PackedVector2Array,block: int,ao: PackedFloat32Array = PackedFloat32Array()) -> void:
	if vertices.size() >= MAX_PATCHES * TRIANGLES_PER_PATCH * 3 or corners.size() != 4 or d.y < 0:
		return
	var grass_top := block == World.Block.GRASS and d.y > 0
	# Leave budget for grass tops even if cave faces are traversed first.
	if not grass_top and vertices.size() >= (MAX_PATCHES-RESERVED_GRASS_TOP)*TRIANGLES_PER_PATCH*3: return
	var hash_value: int = ((global_p.x * 73856093) ^ (global_p.y * 19349663) ^ (global_p.z * 83492791) ^ (d.x * 2713 + d.y * 3571 + d.z * 4357)) & 0x7fffffff
	var frequency := 3 if grass_top else (5 if d.y > 0 else 13)
	if hash_value % frequency != 0: return
	var n := Vector3(d)
	var u := Vector3.UP if d.y == 0 else Vector3.RIGHT
	var v := n.cross(u)
	var center := Vector3(p)+Vector3.ONE*0.5+n*0.5
	# Align the relief with the 16-cell atlas and keep all edges inside the face.
	var x := 2+((hash_value>>8)&7)
	var y := 2+((hash_value>>12)&7)
	if d.y == 0 and block == World.Block.GRASS: x = 11
	var width := 2+((hash_value>>16)&1)
	var height := 2+((hash_value>>20)&1)
	if block == World.Block.OAK_PLANK: width = 2
	var rise := 0.020 if block in [World.Block.GRASS,World.Block.SAND,World.Block.SNOW] else 0.032
	var coords: Array[Vector2] = [Vector2(x,y)/16.0,Vector2(x+width,y)/16.0,Vector2(x+width,y+height)/16.0,Vector2(x,y+height)/16.0]
	var bottom: Array = []
	var top: Array = []
	var tex: Array = []
	var shade := 1.0
	if ao.size() == 4: shade = (ao[0]+ao[1]+ao[2]+ao[3])*0.25
	var tint := Color(shade,shade,shade,1.0)
	for t in coords:
		var point: Vector3 = center+u*(t.x-0.5)+v*(t.y-0.5)
		bottom.append(point+n*0.001)
		top.append(point+n*rise)
		tex.append(corners[0].lerp(corners[1],t.x).lerp(corners[3].lerp(corners[2],t.x),t.y))
	_quad(vertices,normals,uvs,colors,top,tex,n,tint)
	for i in range(4):
		var j := (i+1)%4
		var edge_normal: Vector3 = (bottom[j]-bottom[i]).cross(n).normalized()
		_quad(vertices,normals,uvs,colors,[bottom[i],bottom[j],top[j],top[i]],[tex[i],tex[j],tex[j],tex[i]],edge_normal,tint.darkened(0.09))

static func pack(vertices: PackedVector3Array,normals: PackedVector3Array,uvs: PackedVector2Array,colors: PackedColorArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	return arrays
