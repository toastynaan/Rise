class_name SliceRules
extends RefCounted
## Decides where a cut splits a body.
##
## Bodies split at fixed seams (see MannequinSpec.Seam). The height of the
## cut picks the seam:
##   high   -> the neck
##   middle -> the waist, plus one arm if the cut is diagonal
##   low    -> both hips
##
## Used by Ragdoll (full deaths) and DeathDirector (cheap deaths).

const NECK_HEIGHT: float = 0.8
const WAIST_HEIGHT: float = 0.45

## Cut heights an attack can pick from. They land safely inside each band.
const CUT_AT_NECK: float = 0.9
const CUT_AT_WAIST: float = 0.6
const CUT_AT_HIPS: float = 0.3


## The seams (MannequinSpec.Seam values) that a cut at this height opens.
static func seams_for(cut_height: float, diagonal: bool) -> Array[int]:
	var seams: Array[int] = []
	if cut_height >= NECK_HEIGHT:
		seams.append(MannequinSpec.Seam.NECK)
	elif cut_height >= WAIST_HEIGHT:
		seams.append(MannequinSpec.Seam.WAIST)
		if diagonal:
			if randf() < 0.5:
				seams.append(MannequinSpec.Seam.SHOULDER_LEFT)
			else:
				seams.append(MannequinSpec.Seam.SHOULDER_RIGHT)
	else:
		seams.append(MannequinSpec.Seam.HIP_LEFT)
		seams.append(MannequinSpec.Seam.HIP_RIGHT)
	return seams


## True when a body part sits above the cut. Parts above are thrown off.
## Parts below mostly drop where they stand.
static func is_above_cut(part: int, cut_height: float, kind: BodyKind) -> bool:
	return kind.get_center(part).y / MannequinSpec.BODY_HEIGHT > cut_height


## A random cut height for an attack that does not aim its cuts.
static func random_cut_height() -> float:
	var roll: float = randf()
	if roll < 0.55:
		return CUT_AT_WAIST
	if roll < 0.85:
		return CUT_AT_NECK
	return CUT_AT_HIPS
