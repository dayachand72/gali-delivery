class_name Scoring
extends RefCounted
## Pure score/economy functions (no nodes) so they can be unit-tested headless.

const STAR_BONUS_COINS := 10
const ENGINE_COSTS := [80, 160, 300]       # price of engine level 1,2,3
const BUMPER_COSTS := [60, 120, 200]
const BASE_SPEED := 3.0                    # tiles per second, no upgrades
const ENGINE_STEP := 0.4
const BASE_STALL := 1.0                    # seconds lost in a bump
const BUMPER_STEP := 0.25
const RAIN_SPEED_MULT := 0.85

## Coins for one delivery: halved when late, halved again if fragile cargo broke.
static func order_coins(base: int, on_time: bool, damaged: bool) -> int:
	var c := float(base)
	if not on_time:
		c *= 0.5
	if damaged:
		c *= 0.5
	return int(round(c))

## 0 = level not finished. 1 = all delivered. 2 = also all on time.
## 3 = also at/under par time, no bumps and nothing damaged.
static func stars(all_delivered: bool, all_on_time: bool, total_time: float,
		par_time: float, hits: int, any_damaged: bool) -> int:
	if not all_delivered:
		return 0
	if not all_on_time:
		return 1
	if total_time <= par_time and hits == 0 and not any_damaged:
		return 3
	return 2

## Order coins plus a bonus only for stars NEWLY earned (no farming by replaying).
static func level_reward(order_coin_sum: int, new_stars_gained: int) -> int:
	return order_coin_sum + maxi(new_stars_gained, 0) * STAR_BONUS_COINS

static func scooter_speed(engine_level: int, rain: bool) -> float:
	var s := BASE_SPEED + ENGINE_STEP * float(engine_level)
	return s * (RAIN_SPEED_MULT if rain else 1.0)

static func bump_stall(bumper_level: int) -> float:
	return BASE_STALL - BUMPER_STEP * float(bumper_level)

## Price of the next upgrade level, or -1 when already maxed.
static func upgrade_cost(kind: String, current_level: int) -> int:
	var costs: Array = ENGINE_COSTS if kind == "engine" else BUMPER_COSTS
	if current_level >= costs.size():
		return -1
	return int(costs[current_level])
