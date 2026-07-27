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


static func in_bounds(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y
