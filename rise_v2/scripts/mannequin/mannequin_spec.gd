class_name MannequinSpec
extends RefCounted
## The shape of the placeholder enemy body: seven parts and six seams.
##
## This is the single description of the mannequin. The batched horde mesh
## (MannequinMesh), the ragdolls (Ragdoll) and the slicing rules
## (SliceRules) all read from here, so they always match.
##
## All positions are in meters, measured from the feet, for a body of
## scale 1 standing upright and facing -Z.

## Seconds a body flashes white after a hit. The swarm, the army and the
## bosses all use it.
const FLASH_TIME: float = 0.12
enum Part { PELVIS, CHEST, HEAD, ARM_LEFT, ARM_RIGHT, LEG_LEFT, LEG_RIGHT }
enum Shape { BOX, SPHERE, CAPSULE }
enum Seam { WAIST, NECK, SHOULDER_LEFT, SHOULDER_RIGHT, HIP_LEFT, HIP_RIGHT }

const PART_COUNT: int = 7
const SEAM_COUNT: int = 6
## Height of the whole body. Cut heights are a fraction of this.
const BODY_HEIGHT: float = 1.82

const PART_SHAPES: Array[int] = [
	Shape.BOX, Shape.BOX, Shape.SPHERE, Shape.CAPSULE, Shape.CAPSULE, Shape.CAPSULE, Shape.CAPSULE,
]
## Box: full size. Sphere: x is the radius. Capsule: x is the radius, y the height.
const PART_SIZES: Array[Vector3] = [
	Vector3(0.40, 0.24, 0.24),
	Vector3(0.46, 0.46, 0.26),
	Vector3(0.15, 0.0, 0.0),
	Vector3(0.07, 0.70, 0.0),
	Vector3(0.07, 0.70, 0.0),
	Vector3(0.09, 0.80, 0.0),
	Vector3(0.09, 0.80, 0.0),
]
const PART_CENTERS: Array[Vector3] = [
	Vector3(0.0, 0.92, 0.0),
	Vector3(0.0, 1.27, 0.0),
	Vector3(0.0, 1.67, 0.0),
	Vector3(-0.31, 1.13, 0.0),
	Vector3(0.31, 1.13, 0.0),
	Vector3(-0.11, 0.40, 0.0),
	Vector3(0.11, 0.40, 0.0),
]

## The two parts each seam joins, and where the joint sits.
const SEAM_PARENTS: Array[int] = [
	Part.PELVIS, Part.CHEST, Part.CHEST, Part.CHEST, Part.PELVIS, Part.PELVIS,
]
const SEAM_CHILDREN: Array[int] = [
	Part.CHEST, Part.HEAD, Part.ARM_LEFT, Part.ARM_RIGHT, Part.LEG_LEFT, Part.LEG_RIGHT,
]
const SEAM_ANCHORS: Array[Vector3] = [
	Vector3(0.0, 1.04, 0.0),
	Vector3(0.0, 1.52, 0.0),
	Vector3(-0.31, 1.45, 0.0),
	Vector3(0.31, 1.45, 0.0),
	Vector3(-0.11, 0.80, 0.0),
	Vector3(0.11, 0.80, 0.0),
]

const ALL_PARTS: Array[int] = [
	Part.PELVIS, Part.CHEST, Part.HEAD, Part.ARM_LEFT, Part.ARM_RIGHT, Part.LEG_LEFT, Part.LEG_RIGHT,
]
const UPPER_PARTS: Array[int] = [Part.CHEST, Part.HEAD, Part.ARM_LEFT, Part.ARM_RIGHT]
const LOWER_PARTS: Array[int] = [Part.PELVIS, Part.LEG_LEFT, Part.LEG_RIGHT]


## A low-detail mesh for one part, centred on the part's own middle.
static func make_part_mesh(part: int) -> PrimitiveMesh:
	var size: Vector3 = PART_SIZES[part]
	match PART_SHAPES[part]:
		Shape.BOX:
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			return box
		Shape.SPHERE:
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = size.x
			sphere.height = size.x * 2.0
			sphere.radial_segments = 10
			sphere.rings = 5
			return sphere
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = size.x
	capsule.height = size.y
	capsule.radial_segments = 8
	capsule.rings = 2
	return capsule


## A collision shape for one part, for a body of the given scale.
static func make_part_shape(part: int, body_scale: float) -> Shape3D:
	var size: Vector3 = PART_SIZES[part] * body_scale
	match PART_SHAPES[part]:
		Shape.BOX:
			var box: BoxShape3D = BoxShape3D.new()
			box.size = size
			return box
		Shape.SPHERE:
			var sphere: SphereShape3D = SphereShape3D.new()
			sphere.radius = size.x
			return sphere
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = size.x
	capsule.height = size.y
	return capsule
