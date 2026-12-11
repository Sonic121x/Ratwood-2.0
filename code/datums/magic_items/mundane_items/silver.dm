/datum/magic_item/mundane/silver
	name = "银"
	description = "它由银制成，闪亮而纯净。"
	var/last_used

/datum/magic_item/mundane/silver/on_hit(obj/item/source, atom/target, mob/user, proximity_flag, click_parameters)
	if(world.time < src.last_used + 100)
		return
	. = ..()
	if(ishuman(target))
		var/mob/living/H = target
		if(HAS_TRAIT(H, TRAIT_SILVER_WEAK))
			H.visible_message(span_silver("这不洁的一击暂时削弱了诅咒！"))
			to_chat(H, span_silver("银器排斥着我的存在！我的血髓正在灼烧，我的力量也在衰退！"))
			H.adjust_fire_stacks(2, /datum/status_effect/fire_handler/fire_stacks/sunder)

/datum/magic_item/mundane/silver/on_equip(obj/item/i, mob/living/user)
	. = ..()
	scorch(user)

/datum/magic_item/mundane/silver/on_pickup(obj/item/i, mob/living/user)
	scorch(user)

/datum/magic_item/mundane/silver/proc/scorch(mob/living/user)
	if(!isliving(user) || !HAS_TRAIT(user, TRAIT_SILVER_WEAK))
		return
	if(user.get_vampire_generation() >= GENERATION_METHUSELAH)
		return
	to_chat(user, span_silver("我拿不了这银器，它是我的克星！"))
	user.Knockdown(10)
	user.Paralyze(10)
	user.adjustFireLoss(25)
	user.adjust_fire_stacks(3, /datum/status_effect/fire_handler/fire_stacks/sunder)
	user.ignite_mob()
