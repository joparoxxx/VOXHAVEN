extends RefCounted
## Original VOXHAVEN shallow faceted relief. Worker-safe, visual only.
## Maximum 16 patches x 4 triangles per chunk; no GLB or collision geometry.
const World = preload("res://world/voxel_world.gd")
const MAX_PATCHES := 16
const TRIANGLES_PER_PATCH := 4

static func append_patch(vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, colors: PackedColorArray, p: Vector3i, d: Vector3i, global_p: Vector3i, corners: PackedVector2Array, block: int) -> void:
	if vertices.size() >= MAX_PATCHES * TRIANGLES_PER_PATCH * 3 or corners.size() != 4 or d.y < 0:
		return
	# Avoid plank seams; the oak grain is handled by the terrain shader.
	if block == World.Block.OAK_PLANK:
		return
	var hash_value: int = ((global_p.x * 73856093) ^ (global_p.y * 19349663) ^ (global_p.z * 83492791) ^ (d.x * 2713 + d.y * 3571 + d.z * 4357)) & 0x7fffffff
	if hash_value % 17 != 0:
		return
	var n := Vector3(d)
	var u := Vector3.UP if d.y == 0 else Vector3.RIGHT
	var v := n.cross(u)
	var center := Vector3(p) + Vector3.ONE * 0.5 + n * 0.5
	var cx := 0.32 + float((hash_value >> 8) & 7) * 0.05
	var cy := 0.32 + float((hash_value >> 12) & 7) * 0.05
	var w := 0.09 + float((hash_value >> 16) & 3) * 0.025
	var h := 0.07 + float((hash_value >> 20) & 3) * 0.025
	var rise := 0.018 if block in [World.Block.GRASS, World.Block.SAND, World.Block.SNOW] else 0.038
	var coords := [Vector2(cx-w,cy-h),Vector2(cx+w,cy-h*0.7),Vector2(cx+w*0.65,cy+h),Vector2(cx-w*0.8,cy+h*0.8),Vector2(cx,cy)]
	var points := PackedVector3Array()
	var texcoords := PackedVector2Array()
	for i in range(5):
		var t: Vector2 = coords[i]
		points.append(center + u * (t.x-0.5) + v * (t.y-0.5) + n * (rise if i == 4 else 0.002))
		texcoords.append(corners[0].lerp(corners[1],t.x).lerp(corners[3].lerp(corners[2],t.x),t.y))
	for i in range(4):
		# Godot uses clockwise front faces; derive outward normal accordingly.
		var next := (i+1) % 4
		var normal := (points[4]-points[i]).cross(points[next]-points[i]).normalized() * -1.0
		for j in [i,4,next]:
			vertices.append(points[j])
			normals.append(normal)
			uvs.append(texcoords[j])
			colors.append(Color.WHITE)

static func pack(vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, colors: PackedColorArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	return arrays
