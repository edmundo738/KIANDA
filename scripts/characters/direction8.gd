extends RefCounted
class_name Direction8

## Eight-way facing is camera-relative: NORTH means facing toward the camera.
## The sprite poses therefore stay meaningful when a region changes camera heading.

enum Facing {
	NORTH,
	NORTHEAST,
	EAST,
	SOUTHEAST,
	SOUTH,
	SOUTHWEST,
	WEST,
	NORTHWEST,
}

const NAMES: PackedStringArray = [
	"north", "northeast", "east", "southeast",
	"south", "southwest", "west", "northwest",
]
const SECTOR_DEGREES := 45.0
const HALF_SECTOR_DEGREES := SECTOR_DEGREES * 0.5


static func camera_relative_move(input: Vector2, camera_right: Vector3, camera_forward: Vector3) -> Vector3:
	## Input.get_vector() returns negative Y for the forward action.
	var right := _flatten(camera_right, Vector3.RIGHT)
	var forward := _flatten(camera_forward, Vector3.FORWARD)
	var result := right * input.x - forward * input.y
	if result.length_squared() > 1.0:
		result = result.normalized()
	return result


static func from_camera_relative(
	facing_world: Vector3,
	camera_right: Vector3,
	toward_camera: Vector3,
	current: int = -1,
	hysteresis_degrees: float = 4.0
) -> int:
	var facing := _flatten(facing_world, Vector3.FORWARD)
	var right := _flatten(camera_right, Vector3.RIGHT)
	var toward := _flatten(toward_camera, Vector3.BACK)
	var camera_space := Vector2(facing.dot(right), facing.dot(toward))
	return quantize(camera_space, current, hysteresis_degrees)


static func quantize(direction: Vector2, current: int = -1, hysteresis_degrees: float = 4.0) -> int:
	if direction.length_squared() < 0.000001:
		return current if current >= 0 else Facing.NORTH

	# atan2(x, y) makes NORTH the zero-angle sector and increases clockwise.
	var angle := fposmod(rad_to_deg(atan2(direction.x, direction.y)), 360.0)
	if current >= 0 and current < NAMES.size():
		var current_center := float(current) * SECTOR_DEGREES
		var signed_delta := fposmod(angle - current_center + 180.0, 360.0) - 180.0
		if absf(signed_delta) <= HALF_SECTOR_DEGREES + maxf(hysteresis_degrees, 0.0):
			return current

	return int(floor((angle + HALF_SECTOR_DEGREES) / SECTOR_DEGREES)) % NAMES.size()


static func _flatten(vector: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(vector.x, 0.0, vector.z)
	if flat.length_squared() < 0.000001:
		flat = Vector3(fallback.x, 0.0, fallback.z)
	return flat.normalized()
