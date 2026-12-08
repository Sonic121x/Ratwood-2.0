// modular_z121 自定义奥术法术：清洁术（Cleaning Spell）
// 仅在 modular_z121 内实现，复用主线的清洁辅助函数，不改动主线清洁系统。
// 背景：一位足不出户的法师在被自家垃圾活埋之前，捣鼓出的居家小法术。

/datum/action/cooldown/spell/z121/invoked/cleaning
	name = "清洁术"
	desc = "一位濒临被垃圾活埋的宅居法师所创的居家法术。泡沫会洗净落点及周围一圈地面、人物和物品上的污渍，包括穿戴和手持的物品。"
	point_cost = 1
	xp_gain = TRUE
	primary_resource_cost = 1
	hold_drain = 0
	charge_time = 0			// 即时施法，无需蓄力。
	cooldown_time = 1 SECONDS	// 冷却 1 秒。
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	spell_tier = 1
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "cleaning"
	invocations = list("泡泡清洁!")	// 咒文（喊出）。
	invocation_type = "shout"
	spell_color = GLOW_COLOR_ARCANE
	glow_intensity = GLOW_INTENSITY_LOW
	associated_skill = /datum/skill/magic/arcane
	cast_range = 7		// 施法者可选定的目标地块距离。
	miracle = FALSE
	gesture_required = TRUE
	// 以选定地块为中心的清洁半径。半径 1 即选定地块加其周围一圈（共 3x3 = 9 格）。
	var/clean_radius = 1

/datum/action/cooldown/spell/z121/invoked/cleaning/z121_apply(atom/cast_on)
	var/mob/living/user = owner
	var/turf/center = get_turf(cast_on)
	if(!center)
		to_chat(user, span_warning("这里没有可供清洁的落点。"))
		z121_cancel()
		return FALSE

	var/filth_count = 0
	for(var/turf/spot in range(clean_radius, center))
		filth_count += clean_surface(spot)
		for(var/obj/item/item in spot)
			filth_count += clean_surface(item)
		for(var/mob/living/occupant in spot)
			var/list/gear = occupant.held_items | occupant.get_equipped_items()
			for(var/obj/item/item in gear)
				filth_count += clean_surface(item)
			filth_count += clean_surface(occupant)

	if(!filth_count)
		// 区域内一尘不染，没有需要清理的污物，撤销施法以退还消耗。
		to_chat(user, span_warning("这片地方本就干净，没有需要清理的污物。"))
		z121_cancel()
		return FALSE

	playsound(center, pick('sound/foley/waterwash (1).ogg', 'sound/foley/waterwash (2).ogg'), 60, TRUE)
	user.visible_message(span_notice("[user] 念出咒文，一阵晶莹的肥皂泡涌起，将四周的污秽涤荡一空！"))
	to_chat(user, span_notice("我唤出一片清洁的泡沫，洗净了这片区域里的 [filth_count] 处污物。"))
	return TRUE

/datum/action/cooldown/spell/z121/invoked/cleaning/proc/clean_surface(atom/target)
	. = 0
	for(var/obj/effect/decal/cleanable/filth in target)
		qdel(filth)
		.++
	if(LAZYACCESS(target.atom_colours, WASHABLE_COLOUR_PRIORITY))
		target.remove_atom_colour(WASHABLE_COLOUR_PRIORITY)
		.++
	if(has_washable_stain(target))
		.++
	if(!.)
		return

	SEND_SIGNAL(target, COMSIG_COMPONENT_CLEAN_ACT, CLEAN_MEDIUM)
	if(ishuman(target))
		var/mob/living/carbon/human/person = target
		// 常规清洁信号在戴手套时只清洗手套，泡沫也要洗掉手套下原有的血迹。
		if(person.bloody_hands)
			person.bloody_hands = 0
			person.update_inv_gloves()
	else if(isitem(target))
		var/obj/item/item = target
		item.update_slot_icon()

/datum/action/cooldown/spell/z121/invoked/cleaning/proc/has_washable_stain(atom/target)
	if(HAS_BLOOD_DNA(target) || target.GetComponent(/datum/component/creamed))
		return TRUE
	for(var/datum/component/decal/stain in target.GetComponents(/datum/component/decal))
		if(stain.cleanable && stain.cleanable <= CLEAN_MEDIUM)
			return TRUE
	if(ishuman(target))
		var/mob/living/carbon/human/person = target
		if(person.bloody_hands)
			return TRUE
	if(isliving(target))
		var/mob/living/occupant = target
		return occupant.has_status_effect(/datum/status_effect/facial) || occupant.has_status_effect(/datum/status_effect/creampie_leak)
	if(istype(target, /obj/item/clothing/gloves))
		var/obj/item/clothing/gloves/gloves = target
		return gloves.transfer_blood > 0
	if(istype(target, /obj/item/clothing/shoes))
		var/obj/item/clothing/shoes/shoes = target
		for(var/blood_state in shoes.bloody_shoes)
			if(shoes.bloody_shoes[blood_state] > 0)
				return TRUE
	return FALSE
