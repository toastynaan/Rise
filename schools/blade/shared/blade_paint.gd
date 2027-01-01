class_name BladePaint
extends RefCounted
## The colours a Blade move is painted with.
##
## Steel has no colour of its own: white, silver and a dark outline. A Fusion
## gives it one. This is the only place that decides it, and every look takes
## the answer as `school`, so a whole move turns into fire or blood at once.
##
##   var school: int = BladePaint.of(self)               for an ability
##   var paint: ShaderMaterial = BladePaint.make(SHADER, school)
##
## The colours themselves are in scripts/feedback/school_paint.gd.

static var _materials: Dictionary = {}


## The school whose colours a move has now: that of its Fusion form, or plain
## steel.
static func of(ability: Ability) -> int:
	for form in ability.get_milestones():
		if form.fusion == &"":
			continue
		for school in Fusions.find_definition(form.fusion).schools:
			if school != Schools.School.BLADE:
				return school
	return Schools.School.BLADE


## One material for each shader and school. What differs from one copy to the
## next goes into instance uniforms.
static func make(shader: Shader, school: int) -> ShaderMaterial:
	var key: String = "%s:%d" % [shader.resource_path, school]
	if not _materials.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		SchoolPaint.fill(material, school)
		_materials[key] = material
	return _materials[key]
