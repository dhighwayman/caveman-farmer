class_name Grid
extends RefCounted

## Conversion helpers between grid cells and world positions.
## The world origin sits at the centre of cell (0, 0).

const TILE_SIZE := Vector2(32, 32)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE_SIZE


static func world_to_cell(world: Vector2) -> Vector2i:
	# Tiles are centred on their cell, so shift by half before flooring.
	return Vector2i(
		floori(world.x / TILE_SIZE.x + 0.5),
		floori(world.y / TILE_SIZE.y + 0.5))


## A collision box over a rectangle of the world, ready to add to a body. Every
## wall in the game is one of these or `disc`: the river's runs, a building's
## walls, a room's furniture, a fire's ring of stones.
static func box(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = rect.get_center()
	return hold


## A round one, for a trunk.
static func disc(at: Vector2, radius: float) -> CollisionShape2D:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var hold := CollisionShape2D.new()
	hold.shape = shape
	hold.position = at
	return hold


static func in_bounds(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y
