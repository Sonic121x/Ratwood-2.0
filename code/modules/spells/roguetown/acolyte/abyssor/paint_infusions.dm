/datum/status_effect/infusion/intelligence
	id = "Intelligence Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/intelligence_infusion
	effectedstats = list(STATKEY_INT = 2)
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，仿佛正陷入沉思。"

/atom/movable/screen/alert/status_effect/buff/intelligence_infusion
	name = "智力灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生，让我能想出种种新的可能。"

/datum/status_effect/infusion/perception
	id = "Perception Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/perception_infusion
	effectedstats = list(STATKEY_PER = 2)
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，感官似乎更加敏锐。"

/atom/movable/screen/alert/status_effect/buff/perception_infusion
	name = "感知灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生。颜料勾勒出远处人和物的轮廓，让我看得更加真切。"

/datum/status_effect/infusion/fortune
	id = "Fortuitous Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/fortune_infusion
	effectedstats = list(STATKEY_LCK = 3)
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，仿佛有好运相伴。"

/atom/movable/screen/alert/status_effect/buff/fortune_infusion
	name = "幸运灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生。颜料沉入附近的水域，引来最罕见的鱼儿。"

/datum/status_effect/infusion/strength
	id = "Strength Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/strength_infusion
	effectedstats = list(STATKEY_STR = 2)
	// 30 seconds out of range
	decay_multiplier = 40
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，肌肉似乎更加结实。"

/atom/movable/screen/alert/status_effect/buff/strength_infusion
	name = "力量灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生。我不断看见自己举起重物，甚至把人举过头顶。"

/datum/status_effect/infusion/speed
	id = "Speed Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/speed_infusion
	effectedstats = list(STATKEY_SPD = 1)
	decay_multiplier = 40
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，脚步似乎轻快了许多。"

/atom/movable/screen/alert/status_effect/buff/speed_infusion
	name = "速度灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生。我不断看见野兔飞奔，把乌龟远远甩在身后。"

/datum/status_effect/infusion/ambush_trait
	id = "Sneaky Infusion"
	alert_type = /atom/movable/screen/alert/status_effect/buff/sneak_infusion
	effectedstats = list()
	examine_text = "SUBJECTPRONOUN周身萦绕着微微发亮的幽暗颜料，身形若隐若现。"

/datum/status_effect/infusion/ambush_trait/on_apply()
	. = ..()
	ADD_TRAIT(owner, TRAIT_AZURENATIVE, TRAIT_MIRACLE)

/datum/status_effect/infusion/ambush_trait/on_remove()
	. = ..()
	REMOVE_TRAIT(owner, TRAIT_AZURENATIVE, TRAIT_MIRACLE)

/atom/movable/screen/alert/status_effect/buff/sneak_infusion
	name = "潜行灌注"
	desc = "阿比索尔的梦境在我脑海中栩栩如生。我隐约看见沙沙作响的灌木和潜伏的食人草。"
