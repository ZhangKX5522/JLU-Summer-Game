extends RefCounted
## Central Library north stair, in metres along and out from its facade.
## See tools/align_central.py for the actual steps and vertical guard planes.
const ORIGIN := Vector2(-931.401534, 1053.002913)
const ANGLE := deg_to_rad(34.4)
const RUN := .343
const RISE := .168
const TOP := 5.43 + .055 + .012
const HALF := TOP - 16.0 * RISE
const TOE := .024 + .099 * .5 + .012

## Positive is a walkable height, zero delegates to the district survey,
## negative excludes a flower box or the tower interior from map travel.
static func level(p: Vector3) -> float:
	if absf(p.x + 931.) > 25. or absf(p.z + 1053.) > 27.:
		return 0.
	var uv := (Vector2(p.x, -p.z) - ORIGIN).rotated(ANGLE)
	var u := uv.x
	var v := -uv.y
	if v < 1.78 or v > 17.72:
		return 0.
	# Raised service landing next to the curved wall. Its inner parapet
	# separates the flat shoulder from the descending steps beside it.
	if u > 17.592 and u < 24.76 and v < 8.21:
		var t := (u - 19.46) / 25.24
		if v < 1.22 + 17.9*t - 5.9*t*t:
			return -1.
		return TOP + .0205
	if v < 5.056:
		return TOP + .0165 if u >= -3.08 and u <= 19.78 else 0.
	var side := absf(u - 8.35)
	if side > 2.866 and side < 3.973 and v < 17.55:
		return -1.
	if side > 9.242:
		return 0.
	# Interpolate through tread centres. A flat interval at the half-landing
	# avoids the short drop that one continuous ramp would introduce there.
	if v < 10.716:
		return TOP - RISE * clampf((v - 5.056) / RUN - .5, 0., 16.)
	if v < 11.9435:
		return HALF
	if v < 17.0885:
		return HALF - RISE * (v - 11.9435) / RUN
	return lerpf(HALF - 15. * RISE, TOE, clampf((v - 17.0885) / RUN, 0., 1.))
