class_name PowerUps extends RefCounted

## The power-ups you get from item boxes: names, how likely each one is
## depending on your place in the race (the further back, the better), and
## how their icons are drawn.

const PEEL = "peel"
const SHIELD = "shield"
const TURBO = "turbo"
const STAR = "star"
const LIGHTNING = "lightning"
const PORTAL = "portal"
const WINGS = "wings"
const ROCKET = "rocket"
const INK = "ink"

const NAMES = {
	PEEL: "Cáscara", SHIELD: "Escudo", TURBO: "Turbo",
	STAR: "Estrella", LIGHTNING: "Rayo", PORTAL: "Portal",
	WINGS: "Alas", ROCKET: "Cohete", INK: "Tinta",
}
const HINTS = {
	PEEL: "la dejás atrás y el que la pisa resbala",
	SHIELD: "te salva de una trampa o un enemigo",
	TURBO: "corrés mucho más rápido un rato",
	STAR: "nada te lastima y corrés más rápido",
	LIGHTNING: "frena a todos los que van adelante tuyo",
	PORTAL: "te lleva a la próxima bandera",
	WINGS: "podés saltar otra vez en el aire",
	ROCKET: "marea al que va justo adelante tuyo",
	INK: "les mancha la pantalla a los que van adelante",
}
## Chances [when you're first, when you're last]; in between they blend
const WEIGHTS = {
	PEEL: [40.0, 0.0],
	SHIELD: [35.0, 5.0],
	TURBO: [20.0, 30.0],
	STAR: [5.0, 25.0],
	LIGHTNING: [0.0, 20.0],
	PORTAL: [0.0, 20.0],
	WINGS: [15.0, 10.0],
	ROCKET: [5.0, 20.0],
	INK: [5.0, 15.0],
}

## Effects (seconds) and how much faster or slower they make you
const TURBO_TIME = 2.5
const TURBO_SPEED = 1.6
const STAR_TIME = 5.0
const STAR_SPEED = 1.25
const LIGHTNING_TIME = 3.0
const LIGHTNING_SPEED = 0.65
const STUN_TIME = 1.2
const WINGS_TIME = 8.0
const INK_TIME = 4.0

## place: 0 = first, 1 = last
static func pick(place: float, rng: RandomNumberGenerator = null) -> String:
	var total := 0.0
	var weights = {}
	for item in WEIGHTS:
		var w = lerpf(WEIGHTS[item][0], WEIGHTS[item][1], clampf(place, 0.0, 1.0))
		weights[item] = w
		total += w
	var roll = (rng.randf() if rng else randf()) * total
	for item in weights:
		roll -= weights[item]
		if roll <= 0.0:
			return item
	return TURBO

static func draw_icon(canvas: CanvasItem, item: String, center: Vector2, size: float) -> void:
	var index = [PEEL, SHIELD, TURBO, STAR, LIGHTNING, PORTAL, WINGS, ROCKET, INK].find(item)
	if index != -1:
		Nes.stamp(canvas, "icons", index, center + Vector2(0, size / 2.0), false, Vector2.ONE * size / 16.0)
