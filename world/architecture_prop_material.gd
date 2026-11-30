extends RefCounted
## BL-R8.2: identical BL-R7 architecture and prop material settings.
## The expanded atlas retains all 20 original padded architecture cells.
## Lazy loading avoids clean-import failures through the asset registry.
const ATLAS_PATH := "res://assets/block_library/shared/textures/bl_r7_props_atlas.png"
static var _material: StandardMaterial3D

static func material_for() -> StandardMaterial3D:
	if _material != null:
		return _material
	var atlas: Texture2D = load(ATLAS_PATH) as Texture2D
	if atlas == null:
		push_error("BL-R7 shared atlas unavailable: " + ATLAS_PATH)
		return null
	_material = StandardMaterial3D.new()
	_material.albedo_texture = atlas
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_material.roughness = 1.0
	_material.metallic = 0.0
	return _material
