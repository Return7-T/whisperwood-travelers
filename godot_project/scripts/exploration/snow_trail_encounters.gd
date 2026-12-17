extends RefCounted
## This chapter's local formation catalog; forest training never uses these IDs.

const FILES := [
	"res://data/snow/snow_trail_encounter.json",
	"res://data/snow/snow_trail_boar.json",
	"res://data/snow/snow_trail_hare.json",
]

# Keep both new contacts off the spine; the original wolf stays by the bridge.
const SIDE_PATROLS := [
	{"index": 1, "node": "FrostBoarPatrol", "start": Vector2(-7.65, -19.45),
		"end": Vector2(-7.65, -19.45), "speed": 0.0, "radius": 1.12, "stride": 0.66},
	{"index": 2, "node": "SnowHarePatrol", "start": Vector2(5.35, -3.65),
		"end": Vector2(7.05, -4.35), "speed": 1.60, "radius": 0.86, "stride": 0.75},
]


static func file_for(index: int) -> JSON:
	return load(FILES[index] if index >= 0 and index < FILES.size() else FILES[0]) as JSON
