/obj/effect/ink_trail/healing
	name = "疗愈墨汁"
	desc = "一滩泛着柔和微光的颜料，能为踏上去的人恢复生机。"
	icon_state = "paint_gray"
	color = "#b6e6b6"
	buff_payload = /datum/status_effect/buff/umbral_recovery
	debuff_payload = /datum/status_effect/buff/umbral_recovery
	consume_buff = TRUE
	deny_buff = TRUE
	apply_to_pulled = TRUE
	duration = 15 SECONDS

/obj/effect/ink_trail/invigorating
	name = "振奋墨汁"
	desc = "一道充满活力的发光墨迹，能补充消耗的精力。"
	icon_state = "paint_gray"
	color = "#3a86ff"
	buff_payload = /datum/status_effect/buff/invigoration/ink_trail
	debuff_payload = /datum/status_effect/buff/invigoration/ink_trail
	consume_buff = TRUE
	deny_buff = TRUE
	apply_to_pulled = TRUE

/datum/status_effect/buff/invigoration/ink_trail
	duration = 20 SECONDS
	energy_per_tick = 15

/obj/effect/ink_trail/evil
	name = "尖刺墨汁"
	desc = "一滩透着凶险的暗红颜料，随时可能刺穿踏上去的人。"
	icon_state = "paint_gray"
	color = "#580000"
	buff_payload = /datum/status_effect/debuff/ink_spike/weak
	debuff_payload = /datum/status_effect/debuff/ink_spike
	consume_buff = FALSE
	deny_buff = FALSE
	apply_to_pulled = FALSE
	duration = 20 SECONDS
