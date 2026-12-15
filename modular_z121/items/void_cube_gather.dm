#define Z121_CUBE_GATHER_LIMIT 25

/obj/item/void_cube
	var/gather_mode = "one"

/obj/item/void_cube/proc/gather_label()
	switch(gather_mode)
		if("same")
			return "同格同类"
		if("off")
			return "关闭"
	return "单件"

/obj/item/void_cube/examine(mob/user)
	. = ..()
	. += span_info("使用魔方或右键点击地上的魔方打开库存。拿物品点击手中或身旁的魔方可直接存入。")
	. += span_info("主手拿魔方，另一只手留空，左键点击脚下或邻格的物品即可收取。右键手中的魔方切换单件、同格同类或关闭。当前：[gather_label()]。离手后恢复单件。")
	. += span_warning("同类收取每次最多 [Z121_CUBE_GATHER_LIMIT] 件，封存物只收点中的那件。普通物资会合并计数，取出时恢复默认状态。")

/obj/item/void_cube/dropped(mob/user, silent = FALSE)
	gather_mode = initial(gather_mode)
	var/mob/living/holder = user
	if(istype(holder) && holder.z121_cube_pickup && holder.z121_cube_pickup["cube"] == src)
		holder.z121_cube_pickup["cancelled"] = TRUE
	return ..()

/obj/item/void_cube/proc/set_gather_mode(mob/user, mode)
	if(!can_use_cube(user) || !user.is_holding(src))
		return cube_result("请先将魔方拿在手中。")
	if(!(mode in list("one", "same", "off")))
		return cube_result("无法识别收取模式。")
	gather_mode = mode
	return cube_result("地面收取：[gather_label()]。", 0, "success")

/obj/item/void_cube/proc/quick_action(mob/user, action, list/params)
	add_fingerprint(user)
	var/list/result = run_cube_action(user, action, params)
	if(!QDELETED(user) && result)
		var/message = html_encode(result["message"])
		to_chat(user, result["tone"] == "success" ? span_notice(message) : span_warning(message))
	if(!QDELETED(src))
		SStgui.update_uis(src)
	return TRUE

/obj/item/void_cube/proc/quick_store_click(obj/item/I, mob/user)
	return isliving(user) && isitem(I) && user.is_holding(I) && (user.is_holding(src) || (isturf(loc) && user.Adjacent(src)))

// 部分麻袋会在目标的 attackby 之前自动收取整格。此时只放行本次魔方存入。
/datum/component/storage/concrete/preattack_intercept(datum/source, obj/O, mob/M, params)
	if(click_gather && istype(O, /obj/item/void_cube))
		var/obj/item/void_cube/cube = O
		if(cube.quick_store_click(source, M))
			return FALSE
	return ..()

/obj/item/void_cube/attackby(obj/item/I, mob/user, params)
	if(!quick_store_click(I, user))
		return ..()
	return quick_action(user, "store", list("item" = REF(I)))

/obj/item/void_cube/attack_right(mob/user)
	if(!isturf(loc) || !can_use_cube(user))
		return ..()
	add_fingerprint(user)
	ui_interact(user)
	return TRUE

/obj/item/void_cube/rmb_self(mob/user)
	var/next_mode = gather_mode == "one" ? "same" : (gather_mode == "same" ? "off" : "one")
	return quick_action(user, "gather", list("mode" = next_mode))

/obj/item/void_cube/pre_attack(atom/target, mob/living/user, params)
	if(..())
		return TRUE
	if(gather_mode == "off" || !isitem(target) || !isturf(target.loc) || user.get_active_held_item() != src || !params2list(params)["left"])
		return FALSE
	return quick_action(user, "gather_ground", list("target" = target))

/obj/item/void_cube/proc/gather_hand_ready(mob/living/user, hand, obj/item/expected)
	if(!can_use_cube(user) || gather_mode == "off" || !isturf(user.loc) || user.get_active_held_item() != src || !(user.mobility_flags & MOBILITY_PICKUP))
		return FALSE
	if(!hand || user.get_inactive_hand_index() != hand || user.get_item_for_held_index(hand) != expected)
		return FALSE
	return user.has_hand_for_held_index(hand, TRUE) && !user.check_arm_grabbed(hand) && !user.check_arm_grabbed(user.active_hand_index)

/obj/item/void_cube/proc/ground_reason(obj/item/I, mob/living/user, turf/origin)
	if(QDELETED(I) || !origin || I.loc != origin || !I.mouse_opacity || !z121_visible_in_view(user, I, 1) || !user.Adjacent(I) || !user.CanReach(I))
		return "只能收取脚下或邻格看得见、够得到的物品。"
	if(I.anchored || I.throwing || I.pulledby || I.move_resist == INFINITY || I.twohands_required || I.w_class == WEIGHT_CLASS_GIGANTIC || !(I.interaction_flags_item & INTERACT_ITEM_ATTACK_HAND_PICKUP))
		return "这件物品无法用一只空手收取。"
	if((I.resistance_flags & ON_FIRE) || I.acid_level > 20 || ((I.is_silver || I.smeltresult == /obj/item/ingot/silver) && HAS_TRAIT(user, TRAIT_SILVER_WEAK) && user.get_vampire_generation() < GENERATION_METHUSELAH))
		return "直接接触这件物品会有危险，无法收取。"
	if((istype(I, /obj/item/restraints/legcuffs/beartrap) && I:armed) || istype(I, /obj/item/clothing/mask/rogue/goblin_mask))
		return "直接接触这件物品会有危险，无法收取。"
	if(istype(I, /obj/item/natural/glass/heated))
		var/obj/item/natural/glass/heated/glass = I
		if(!ishuman(user) || !glass.has_heat_protection(user))
			return "玻璃太烫了，需要隔热手套。"
	// 避免让空手交互变成抽牌、拔出鞘中物品、拆卸或加工。
	if(istype(I, /obj/item/rogueweapon/light_spear) || istype(I, /obj/item/toy/cards/deck) || I.GetComponent(/datum/component/cursed_item) || I.GetComponent(/datum/component/martyrweapon))
		return "这件物品需要亲手处理。"
	if(istype(I, /obj/item/rogueweapon/scabbard))
		var/obj/item/rogueweapon/scabbard/sheath = I
		if(!sheath.hol_comp || (sheath.hol_comp.sheathed && !sheath.hol_comp.locked_sheath))
			return "请先把剑鞘拿在手中，再整件封存。"
	if((istype(I, /obj/item/bait) || istype(I, /obj/item/fishingcage)) && I:deployed)
		return "请先收起已布设的物品。"
	if((istype(I, /obj/item/reagent_containers/food/snacks/fish) || istype(I, /obj/item/reagent_containers/food/snacks/smallrat) || istype(I, /obj/item/reagent_containers/food/snacks/crow)) && !I:dead)
		return "无法直接收取活物。"
	if(istype(I, /obj/item/reagent_containers) && hasvar(I, "water_added") && I.vars["water_added"])
		return "这件物品当前需要亲手处理。"
	if((istype(I, /obj/item/mold) && I:attached_sprue) || (istype(I, /obj/item/natural/clay) && I:is_wet && I:needs_knead_after_wet))
		return "这件物品当前需要亲手处理。"
	return storage_reason(I, user, TRUE)

// 原生 attack_hand 只会尝试放进主手。仅将本次拾取的最后一步交给空手，
// 不切换主手、不绕过物品自身的拾取检查，也不影响其它来源的装备操作。
/mob/living/var/tmp/list/z121_cube_pickup

/mob/living/put_in_active_hand(obj/item/I, forced = FALSE, ignore_animation = TRUE)
	var/list/pending = z121_cube_pickup
	if(!pending || forced || ignore_animation || pending["item"] != I || pending["used"])
		return ..()
	pending["used"] = TRUE
	var/obj/item/void_cube/cube = pending["cube"]
	var/hand = pending["hand"]
	if(!QDELETED(cube) && cube.busy && !pending["cancelled"] && pending["time"] == world.time && cube.gather_hand_ready(src, hand) && !cube.ground_reason(I, src, pending["origin"]))
		if(put_in_hand(I, hand, FALSE, FALSE))
			pending["accepted"] = TRUE
			return TRUE
	// pickup 已标记物品在身上。取消时清理标记，并阻止 attack_hand 把它拖到玩家脚下。
	if(!QDELETED(I) && I.loc == pending["origin"] && (I.item_flags & IN_INVENTORY))
		I.dropped(src, TRUE)
	return TRUE

/obj/item/void_cube/proc/gather_one(obj/item/I, mob/living/user, turf/origin, hand)
	var/list/pending = list("item" = I, "cube" = src, "hand" = hand, "origin" = origin, "time" = world.time)
	user.z121_cube_pickup = pending
	try
		I.attack_hand(user)
	catch(var/exception/error)
		if(!QDELETED(user))
			user.z121_cube_pickup = null
		throw error
	if(!QDELETED(user))
		user.z121_cube_pickup = null
	if(!pending["accepted"] || pending["cancelled"] || pending["time"] != world.time || QDELETED(I) || I.loc != user || !gather_hand_ready(user, hand, I))
		return cube_result("未能安全拾起物品，已停止收取。")
	return store_item(I, user)

/obj/item/void_cube/proc/gather_ground(obj/item/target, mob/living/user)
	var/hand = user.get_inactive_hand_index()
	if(user.z121_cube_pickup || !gather_hand_ready(user, hand))
		return cube_result("请用主手拿着魔方，并腾出另一只可用的手。")
	if(QDELETED(target) || !isturf(target.loc))
		return cube_result("目标已不在地面上。")
	var/turf/origin = target.loc
	var/reason = ground_reason(target, user, origin)
	if(reason)
		return cube_result(reason)
	var/list/items = list(target)
	var/list/spec = gather_mode == "same" ? counted_spec(target) : null
	if(spec)
		for(var/obj/item/other in origin)
			if(other == target || QDELETED(other))
				continue
			var/list/other_spec = counted_spec(other)
			if(!other_spec || other_spec["type"] != spec["type"] || ground_reason(other, user, origin))
				continue
			items += other
			if(length(items) >= Z121_CUBE_GATHER_LIMIT)
				break
	var/count = 0
	var/objects = 0
	for(var/obj/item/I as anything in items)
		if(!gather_hand_ready(user, hand) || user.z121_cube_pickup || ground_reason(I, user, origin))
			break
		if(spec)
			var/list/current = counted_spec(I)
			if(!current || current["type"] != spec["type"])
				break
		var/list/result = gather_one(I, user, origin, hand)
		if(length(items) == 1 || result["tone"] != "success")
			if(objects)
				result["message"] = "已收取 [objects] 件，随后停止。[result["message"]]"
				result["count"] += count
			return result
		count += result["count"]
		objects++
	if(objects < length(items))
		return cube_result("已收取 [objects] 件，物品或手持状态发生变化，已停止。", count)
	return cube_result("已收取 [objects] 件[record_name(spec)]，合计 [count] 个单位。", count, "success")

#undef Z121_CUBE_GATHER_LIMIT
