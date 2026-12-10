@abstract class_name libvector extends Object

## Maps a square to a circle in 2D using an elliptic map.
static func SquareToCircle_EllipticMap2D(input : Vector2) -> Vector2:
	
	return Vector2(input.x*sqrt(1-input.y*input.y/2), input.y*sqrt(1-input.x*input.x/2));
