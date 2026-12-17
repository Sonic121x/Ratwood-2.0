// 四足携带者倒地时，由束带同步乘客姿势，普通骑乘仍按原版落马。
/mob/living/carbon/human/dismount_on_forced_fall()
	if(sling_rack)
		return
	return ..()

// 原版以附魔类型为来源。两条束带可以同时附上同种魔法，按附魔实例分别授予和撤销。
/datum/magic_item/superior/nightvision/on_equip(obj/item/i, mob/living/user, slot)
	if(!istype(i, /obj/item/carry_sling))
		return ..()
	if(slot == ITEM_SLOT_HANDS || active_item)
		return
	ADD_TRAIT(user, TRAIT_DARKVISION, REF(src))
	active_item = TRUE
	to_chat(user, span_notice("我能看得清楚多了！"))

/datum/magic_item/superior/nightvision/on_drop(obj/item/i, mob/living/user)
	if(!istype(i, /obj/item/carry_sling))
		return ..()
	if(active_item)
		REMOVE_TRAIT(user, TRAIT_DARKVISION, REF(src))
		active_item = FALSE
		to_chat(user, span_notice("我又恢复平凡了。"))

/datum/magic_item/superior/fireresist/on_equip(obj/item/i, mob/living/user, slot)
	if(!istype(i, /obj/item/carry_sling))
		return ..()
	if(slot == ITEM_SLOT_HANDS || active_item)
		return
	active_item = TRUE
	ADD_TRAIT(user, TRAIT_NOFIRE, REF(src))
	to_chat(user, span_notice("我感觉自己更耐火了！"))

/datum/magic_item/superior/fireresist/on_drop(obj/item/i, mob/living/user)
	if(!istype(i, /obj/item/carry_sling))
		return ..()
	if(active_item)
		active_item = FALSE
		REMOVE_TRAIT(user, TRAIT_NOFIRE, REF(src))
		to_chat(user, span_notice("我又恢复平凡了。"))

// 每次穿戴重新记录蛛行提升的级数，转交时不沿用上一名佩戴者的技能等级。
/datum/magic_item/superior/climbing/on_equip(obj/item/i, mob/living/user, slot)
	if(istype(i, /obj/item/carry_sling) && !active_item && slot != ITEM_SLOT_HANDS)
		masterclimber = FALSE
	return ..()
