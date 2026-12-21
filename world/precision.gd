extends RefCounted
class_name PrecisionCoordinates

## Vector3 is a 32-bit storage type in Godot. Scientific positions stay in
## scalar doubles until the final camera-relative conversion.
class Coordinate:
    var x: float
    var y: float
    var z: float
    func _init(px: float = 0.0, py: float = 0.0, pz: float = 0.0) -> void:
        x = px; y = py; z = pz
    func add(other: Coordinate) -> Coordinate:
        return Coordinate.new(x + other.x, y + other.y, z + other.z)
    func subtract(other: Coordinate) -> Coordinate:
        return Coordinate.new(x - other.x, y - other.y, z - other.z)
    func length() -> float:
        return sqrt(x*x + y*y + z*z)
    func to_vector3() -> Vector3:
        return Vector3(x, y, z)

static func camera_relative(world: Coordinate, origin: Coordinate) -> Vector3:
    return world.subtract(origin).to_vector3()
