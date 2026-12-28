extends RefCounted
## Material kulit player dan siswa: atlas yang sama juga memuat pakaian dan aksesori.
const SKIN_MAP = preload("res://assets/models/InvestaKidz-Skin-Map.png")

static func uniform_material(source: StandardMaterial3D) -> StandardMaterial3D:
	var mat := source.duplicate() as StandardMaterial3D
	# Kanal biru: roughness .49 di kulit, .77 pada pakaian/rambut.
	mat.roughness = 1.0
	mat.roughness_texture = SKIN_MAP
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.metallic = 0.0
	mat.metallic_specular = .30
	# Kanal merah membatasi rim dan SSS ke texel kulit, bukan seluruh seragam.
	mat.rim_enabled = true
	mat.rim = .18
	mat.rim_tint = .68
	mat.rim_texture = SKIN_MAP
	mat.subsurf_scatter_skin_mode = true
	mat.subsurf_scatter_strength = .35
	mat.subsurf_scatter_texture = SKIN_MAP
	# SSS asli memerlukan Forward+; Compatibility tetap memakai PBR dan rim.
	mat.subsurf_scatter_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	return mat
