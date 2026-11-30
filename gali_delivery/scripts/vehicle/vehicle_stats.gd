class_name VehicleStats
extends Resource
## Tunable physical parameters for a top-down vehicle.
## All values use SI units: metres, seconds and radians. Keeping them in one
## Resource lets future vehicles (auto-rickshaw, hatchback, mini-truck) reuse
## VehicleModel without duplicating the physics code.

@export var max_forward_speed: float = 16.67      # 60 km/h
@export var max_reverse_speed: float = 3.5        # 12.6 km/h
@export var engine_acceleration: float = 4.0      # m/s^2
@export var reverse_acceleration: float = 2.5     # m/s^2
@export var brake_deceleration: float = 9.0       # m/s^2
@export var rolling_resistance: float = 0.9       # m/s^2 while coasting
@export var aerodynamic_drag: float = 0.08        # 1/s, proportional to speed
@export var wheelbase: float = 1.25               # metres
@export var max_steer_angle: float = 0.58         # radians at low speed
@export var high_speed_steer_angle: float = 0.14  # radians near top speed
@export var steer_rate: float = 3.0               # rad/s toward target angle
@export var steer_return_rate: float = 4.0        # rad/s back to centre
@export var lateral_grip: float = 8.0             # 1/s, normal tyre grip
@export var handbrake_lateral_grip: float = 1.5   # 1/s, sliding grip
@export var handbrake_deceleration: float = 6.0   # m/s^2
@export var handbrake_steer_multiplier: float = 1.2
@export var min_turning_speed: float = 0.15       # m/s
@export var collision_restitution: float = 0.12
@export var collision_friction: float = 0.6       # tangential speed kept
@export var max_physics_step: float = 0.05        # s, frame-hitch safety clamp

## Default delivery scooter used until vehicle selection arrives in a later
## milestone.
static func scooter() -> VehicleStats:
	return VehicleStats.new()
