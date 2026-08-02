extends Node
var name_pool: Array[String] = [
	"Big Cow Energy",
	"Dunder Mifflin Paper Racing",
	"Taco Diablo Racing",
	"Big Chungus Racing Team",
	"Discount Tire Fire Racing",
	"Supercenter Speed Racing",
	"OnlyLaps Racing",
	"Fried Chicken Fury Racing",
	"Flatpack Speed Team",
	"Spam Energy Racing",
	"Shadow Legends Racing",
	"Monster Overlords Racing",
	"Bargain Bin Racing",
	"Chill Mode Racing",
	"Dollar Store Dash Racing",
	"Delivery Dash Racing",
	"Fast Fashion Fury Racing",
	"Pop Culture Racing",
	"Ragequit Racing",
	"Cat Meme Racing",
	"Baconator Racing",

	# ── New Made-Up Spoof Puns ──
	"Turbo Taco Racing",
	"Blazin' Burger Racing",
	"Thunder Nugget Racing",
	"Pixel Pizza Racing",
	"Mega Meatball Racing",
	"Cosmic Crunch Racing",
	"Neon Nacho Racing",
	"Hyper Hotdog Racing",
	"Galaxy Gravy Racing",
	"Quantum Queso Racing",
	"Lightning Lasagna Racing",
	"Supersonic Sushi Racing",
	"Electric Enchilada Racing",
	"Blaster Burrito Racing",
	"Fusion Falafel Racing",
	"Rocket Ramen Racing",
	"Plasma Pancake Racing",
	"Vortex Veggie Racing",
	"Nitro Nachos Racing",
	"Turbo Tater Racing",

	# ── More Creative Spoofs ──
	"Maximum Mayhem Racing",
	"Chaos Crunch Racing",
	"Legendary Loaf Racing",
	"Speedy Spud Racing",
	"Phantom Pretzel Racing",
	"Wild Waffle Racing",
	"Blitz Biscuit Racing",
	"Zoomer Ziti Racing",
	"Drift Donut Racing",
	"Pure Chaos Racing",
	"Victory Vortex Racing",
	"Glory Glaze Racing",
	"Supreme Sauce Racing",
	"Peak Performance Pretzel Racing",
]
var _shuffled_pool: Array[String] = []
var _next_index := 0
func get_unique_names(count: int) -> Array[String]:
	var result: Array[String] = []
	for i in count:
		result.append(_draw_name())
	return result
func _draw_name() -> String:
	if _next_index >= _shuffled_pool.size():
		_reshuffle()
	var picked := _shuffled_pool[_next_index]
	_next_index += 1
	return picked
func _reshuffle() -> void:
	_shuffled_pool = name_pool.duplicate()
	_shuffled_pool.shuffle()
	_next_index = 0
