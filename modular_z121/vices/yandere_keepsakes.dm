#define YANDERE_KEEPSAKE_LIMIT 3
#define YANDERE_KEEPSAKE_COOLDOWN (5 MINUTES)

/datum/charflaw/yandere
	var/datum/weakref/keepsake_giver
	/// 只记亲手收到或目睹遗落的原件，不根据名称、类型或指纹推断归属。
	var/list/keepsake_candidates = list()
	var/list/keepsakes = list()
	var/choosing_keepsake = FALSE
	var/next_keepsake_use = 0
	var/datum/action/yandere_keepsake/collect/collect_action
	var/datum/action/yandere_keepsake/reminisce/reminisce_action

/datum/charflaw/yandere/proc/start_keepsakes(mob/living/carbon/human/H, mob/living/carbon/human/crush)
	if(keepsake_giver || !is_current_owner(H) || !is_original_crush(crush))
		return
	keepsake_giver = WEAKREF(crush)
	RegisterSignal(crush, COMSIG_ITEM_DROPPED, PROC_REF(on_keepsake_drop))
	collect_action = new(src)
	collect_action.Grant(H)
	reminisce_action = new(src)
	reminisce_action.Grant(H)

/datum/charflaw/yandere/proc/clear_keepsakes()
	var/mob/living/carbon/human/crush = keepsake_giver?.resolve()
	if(crush)
		UnregisterSignal(crush, COMSIG_ITEM_DROPPED)
	keepsake_giver = null
	keepsake_candidates.Cut()
	keepsakes.Cut()
	choosing_keepsake = FALSE
	next_keepsake_use = 0
	QDEL_NULL(collect_action)
	QDEL_NULL(reminisce_action)

/datum/charflaw/yandere/proc/on_keepsake_drop(mob/living/carbon/human/crush, obj/item/item)
	SIGNAL_HANDLER
	remember_keepsake_source(owner_wref?.resolve(), crush, item)

/datum/charflaw/yandere/proc/remember_keepsake_source(mob/living/carbon/human/H, mob/living/carbon/human/crush, obj/item/item, gift = FALSE)
	if(!is_current_owner(H) || H.client?.mob != H || H.stat != CONSCIOUS || !is_original_crush(crush) || crush.stat == DEAD)
		return
	if(QDELETED(item) || (item.item_flags & (ABSTRACT | DROPDEL)))
		return
	if(gift)
		if(item.loc != H || !H.is_holding(item))
			return
	// 换手、收进包里也会发出掉落信号。普通放桌则已经落在桌子所在的地块。
	else if(!isturf(H.loc) || !isturf(item.loc) || !z121_visible_in_view(H, crush, H.client.view) || !z121_visible_in_view(H, item, H.client.view))
		return
	keepsake_candidates |= WEAKREF(item)

// 丢失的原件仍占一个名额，只有销毁才腾出位置。不要删除弱引用或它指向的物品。
/datum/charflaw/yandere/proc/prune_keepsakes(list/references)
	for(var/i = length(references), i > 0, i--)
		var/datum/weakref/entry = references[i]
		if(!entry.resolve())
			references.Cut(i, i + 1)

/datum/charflaw/yandere/proc/has_keepsake(mob/living/carbon/human/H)
	if(!length(keepsakes) || !is_current_owner(H) || in_breakdown())
		return FALSE
	prune_keepsakes(keepsakes)
	for(var/datum/weakref/entry in keepsakes)
		if(get_containing_mob(entry.resolve()) == H)
			return TRUE
	return FALSE

// 两手都有符合条件的物品时，优先使用当前手的原件。
/datum/charflaw/yandere/proc/held_keepsake(mob/living/carbon/human/H, collected)
	for(var/obj/item/item in H.get_held_items())
		if(QDELETED(item) || item.loc != H || !(item.weak_reference in keepsake_candidates))
			continue
		if((item.weak_reference in keepsakes) == collected)
			return item

/datum/charflaw/yandere/proc/can_handle_keepsakes(mob/living/carbon/human/H)
	return designated && is_current_owner(H) && H.client?.mob == H && H.stat == CONSCIOUS && !H.incapacitated() && !HAS_TRAIT(H, TRAIT_HANDS_BLOCKED)

/datum/charflaw/yandere/proc/collect_keepsake(mob/living/carbon/human/H)
	if(choosing_keepsake || !can_handle_keepsakes(H))
		return FALSE
	// 只在主动整理时检查候选物品，日常心情检查最多查看三件收藏。
	prune_keepsakes(keepsake_candidates)
	prune_keepsakes(keepsakes)
	var/obj/item/item = held_keepsake(H, FALSE)
	if(!item)
		if(held_keepsake(H, TRUE))
			to_chat(H, span_notice("这件纪念物我已经珍藏过了。"))
		else
			to_chat(H, span_warning("我得拿着心上人亲手递给我的东西，或是我亲眼看见对方留下的物品。"))
		return FALSE
	if(length(keepsakes) >= YANDERE_KEEPSAKE_LIMIT)
		var/list/options = list()
		for(var/datum/weakref/entry in keepsakes)
			var/obj/item/old_item = entry.resolve()
			var/label = old_item.name == initial(old_item.name) ? z121_game_catalog_display(old_item.type, old_item.name, TRUE) : old_item.name
			options["[length(options) + 1]．[label]"] = entry
		choosing_keepsake = TRUE
		var/choice = tgui_input_list(H, "我已珍藏了三件纪念物。要放弃哪一件的念想？物品本身会保留。", "珍藏", options, timeout = 30 SECONDS)
		if(QDELETED(src))
			return FALSE
		choosing_keepsake = FALSE
		if(isnull(choice) || !can_handle_keepsakes(H) || QDELETED(item) || item.loc != H || !H.is_holding(item))
			return FALSE
		var/datum/weakref/previous = options[choice]
		if(!previous?.resolve() || !(previous in keepsakes) || !(item.weak_reference in keepsake_candidates) || (item.weak_reference in keepsakes))
			return FALSE
		// 弹窗期间另一件可能已毁，空出名额就无须再撤下一件。
		prune_keepsakes(keepsakes)
		if(length(keepsakes) >= YANDERE_KEEPSAKE_LIMIT)
			keepsakes -= previous
	keepsakes += item.weak_reference
	to_chat(H, span_notice("我把这件东西当作纪念物珍藏起来。只要随身带着，就好像那个人还在我身边。"))
	return TRUE

/datum/charflaw/yandere/proc/reminisce(mob/living/carbon/human/H)
	if(!can_handle_keepsakes(H))
		return FALSE
	if(in_breakdown())
		to_chat(H, span_warning("我不敢看这些纪念物，只觉得心里一阵刺痛。"))
		return FALSE
	var/obj/item/item = held_keepsake(H, TRUE)
	if(!item)
		to_chat(H, span_warning("我得先把珍藏的纪念物拿在手里。"))
		return FALSE
	if(world.time < next_keepsake_use)
		to_chat(H, span_notice("余韵尚在。再等 [ceil((next_keepsake_use - world.time) / (1 SECONDS))] 秒，我才能再次睹物思人。"))
		return FALSE
	if(obsession <= 0)
		to_chat(H, span_notice("我此刻心绪平静，无须借它安慰自己。"))
		return FALSE
	next_keepsake_use = world.time + YANDERE_KEEPSAKE_COOLDOWN
	change_obsession(-18)
	var/gesture = "出神地摩挲着手里的东西。"
	if(istype(item, /obj/item/reagent_containers/glass/cup))
		gesture = "用指尖缓缓描过杯沿，唇角浮起一丝笑意。"
	else if(istype(item, /obj/item/natural/cloth))
		gesture = "把手里的布轻轻贴在脸颊上，闭上了眼。"
	H.visible_message(span_notice("[H][gesture]"), span_notice("我的手指抚过熟悉的纹路。那个人留下的温度，仿佛还在……"))
	return TRUE

/datum/action/yandere_keepsake
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED | AB_CHECK_IMMOBILE
	show_to_observers = FALSE

/datum/action/yandere_keepsake/collect
	name = "珍藏"
	desc = "拿着亲手接过或亲眼看见心上人留下的物品，将它珍藏为纪念物。最多三件，随身携带一件即可减缓思念。"
	button_icon_state = "book1"

/datum/action/yandere_keepsake/collect/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/datum/charflaw/yandere/flaw = target
	return flaw?.collect_keepsake(owner)

/datum/action/yandere_keepsake/reminisce
	name = "睹物思人"
	desc = "手持珍藏的纪念物，回想心上人的模样，消减 18 点执念。所有纪念物共用 5 分钟冷却。"
	button_icon_state = "love"

/datum/action/yandere_keepsake/reminisce/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/datum/charflaw/yandere/flaw = target
	return flaw?.reminisce(owner)

#undef YANDERE_KEEPSAKE_LIMIT
#undef YANDERE_KEEPSAKE_COOLDOWN
