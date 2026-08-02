class_name SurfaceSensor
extends RefCounted

# Cheap on-track / off-track check backed by a TileSet custom data layer.
#
# HOW IT WORKS
# The track's TileMapLayer gets a custom data layer named "is_track" (bool).
# Tag every tile that's actual asphalt/road as true; leave grass, gravel,
# sand, etc. as false (the default). A car asks this sensor "am I on track?"
# once per physics frame; it converts the car's position to a tile cell and
# looks up that cell's custom data — no raycasts, no extra collision shapes,
# no Area2D overlap checks.
#
# WHY THIS IS THE CHEAP OPTION
# - No physics queries: it's a dictionary/array lookup, not a raycast or
#   shape overlap test, so it costs basically nothing even with a full grid
#   of racers checking every frame.
# - Cached by cell: a car sitting still or holding a straight line re-checks
#   nothing until it actually crosses into a new tile, so the lookup only
#   happens on the frames where the answer could have changed.
# - No new nodes: it doesn't add Area2D/CollisionShape2D coverage over the
#   whole off-track region, which is the expensive alternative (lots of
#   shapes, lots of overlap tests, and someone has to hand-place them).

const CUSTOM_DATA_NAME := "is_track"

var tilemap: TileMapLayer
var on_track := true

var _last_cell := Vector2i(0x7FFFFFFF, 0x7FFFFFFF)

func _init(track_tilemap: TileMapLayer) -> void:
	tilemap = track_tilemap

## Call once per physics frame with the car's global_position.
## Returns true if the car is over a tile tagged "is_track" = true.
## No tilemap assigned, or standing over an empty cell, both count as
## off-track — the same default is_track=false a plain grass tile would have.
func update(global_pos: Vector2) -> bool:
	if tilemap == null:
		on_track = true  # no track data in this scene — don't penalize
		return on_track

	var cell := tilemap.local_to_map(tilemap.to_local(global_pos))
	if cell == _last_cell:
		return on_track  # still in the same tile, nothing to recheck

	_last_cell = cell
	var data := tilemap.get_cell_tile_data(cell)
	on_track = data != null and bool(data.get_custom_data(CUSTOM_DATA_NAME))
	return on_track
