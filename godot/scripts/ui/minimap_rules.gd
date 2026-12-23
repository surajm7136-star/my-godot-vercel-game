extends RefCounted
class_name MinimapRules
## Pure map maths for the minimap: world XZ to map pixels and back, facing direction and panel placement.
## Top-down view: world +X is map right, world +Z is map down, so a map pixel's y is the world z.


## Pixel position on a map of size px for a world XZ point. bounds is the world rectangle the map covers.
static func world_to_map(world: Vector2, bounds: Rect2, px: Vector2) -> Vector2:
	return (world - bounds.position) / bounds.size * px


## Inverse of world_to_map.
static func map_to_world(p: Vector2, bounds: Rect2, px: Vector2) -> Vector2:
	return bounds.position + (p / px) * bounds.size


## Unit direction on the map for a model's yaw. The model faces +Z at yaw 0, and rotation.y = yaw turns +Z into (sin, cos).
static func facing_dir(yaw: float) -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


## Small square panel in the top-right corner, margin pixels from the edges.
static func corner_rect(view: Vector2, side: float, margin: float) -> Rect2:
	return Rect2(Vector2(view.x - side - margin, margin), Vector2(side, side))


## Large centred square for the full-size map, with a margin around it.
static func expanded_rect(view: Vector2, margin: float) -> Rect2:
	var side := maxf(minf(view.x, view.y) - margin * 2.0, 64.0)
	return Rect2((view - Vector2(side, side)) * 0.5, Vector2(side, side))


## Fills the world rectangle (x0, z0) to (x1, z1) of an image that covers bounds with colour. Clipped to the image.
static func fill_world_rect(img: Image, bounds: Rect2, px: int, x0: float, z0: float, x1: float, z1: float, colour: Color) -> void:
	var size := Vector2(px, px)
	var a := world_to_map(Vector2(minf(x0, x1), minf(z0, z1)), bounds, size)
	var b := world_to_map(Vector2(maxf(x0, x1), maxf(z0, z1)), bounds, size)
	var left := floori(a.x)
	var top := floori(a.y)
	var area := Rect2i(left, top, ceili(b.x) - left, ceili(b.y) - top)
	area = area.intersection(Rect2i(0, 0, px, px))
	if area.size.x > 0 and area.size.y > 0:
		img.fill_rect(area, colour)
