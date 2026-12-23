// 高难度的王座禁卫使用地牢骷髅的齐佐板甲和长剑，副手配塔盾。
/datum/outfit/job/roguetown/npc/skeleton/dungeon/lich/z121_royal/pre_equip(mob/living/carbon/human/H)
	..()
	beltl = null
	beltr = null
	id = null
	l_hand = /obj/item/rogueweapon/shield/tower/metal/zizo
	H.adjust_skillrank_up_to(/datum/skill/combat/shields, 4, TRUE)

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal
	name = "王座禁卫"
	faction = list("lich")
	skel_outfit = /datum/outfit/job/roguetown/npc/skeleton/dungeon/lich/z121_royal
	aggressive = FALSE
	var/datum/weakref/lich_ref
	var/datum/z121_lich_guard_patrol/patrol = new
	var/list/issued_gear = list()
	var/guard_ready = FALSE

// 父类在生成一秒后重建双臂、骨化并穿戴装备，此前不允许原生 AI 自行接战。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/after_creation()
	if(QDELETED(src) || stat == DEAD || !lich_ref?.resolve() || !z121_native_npc())
		return
	var/list/prior_items = get_all_slots() | held_items
	. = ..()
	if(QDELETED(src) || stat == DEAD)
		return
	name_override = initial(name)
	real_name = name_override
	name = name_override
	faction = list("lich")
	// 只销毁本次配发的物品，保留其他来源的物品。
	for(var/obj/item/gear in (get_all_slots() | held_items) - prior_items)
		gear.item_flags |= DROPDEL
		issued_gear += gear
		RegisterSignal(gear, COMSIG_QDELETING, PROC_REF(release_guard_gear))
	if(istype(get_active_held_item(), /obj/item/rogueweapon/shield) && istype(get_inactive_held_item(), /obj/item/rogueweapon/sword))
		swap_hand()
	ADD_TRAIT(src, TRAIT_INFINITE_STAMINA, INNATE_TRAIT)
	ADD_TRAIT(src, TRAIT_INFINITE_ENERGY, INNATE_TRAIT)
	ADD_TRAIT(src, TRAIT_NOSLEEP, INNATE_TRAIT)
	stamina_reset()
	update_energy()
	update_stamina()
	guard_ready = TRUE

// 配发品可能在断肢、缴械或死亡落手时提前销毁。先把后来装入的物品留下。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/release_guard_gear(obj/item/gear)
	SIGNAL_HANDLER
	issued_gear -= gear
	if(!length(gear.contents))
		return
	var/turf/tile = get_turf(gear) || get_turf(src)
	if(!tile)
		return
	for(var/atom/movable/kept in gear.contents.Copy())
		if((isitem(kept) || ismob(kept)) && !QDELETED(kept) && !(kept in issued_gear))
			kept.forceMove(tile)

// 让原生死亡和战斗记录先完成，再从攻击调用栈外清掉遗体。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/death(gibbed, nocutscene = FALSE)
	if(stat == DEAD)
		return FALSE
	. = ..()
	if(!QDELETED(src) && stat == DEAD)
		addtimer(CALLBACK(src, PROC_REF(dissolve_guard)), 0, TIMER_DELETE_ME)

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/dissolve_guard()
	if(QDELETED(src) || stat != DEAD)
		return
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	encounter?.lich_fx(get_turf(src), "guard_fade", 64, 6)
	qdel(src)

// 碎尸或化灰也使用同一消散流程，避免额外抛出器官、残骸及灰烬。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/gib(no_brain, no_organs, no_bodyparts, safe_gib = FALSE)
	return death(TRUE)

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/dust(just_ash, drop_items, force)
	return death(TRUE)

// 战败重置、巫妖被杀以及单个禁卫死亡都从这里回收装备。只认配发实例。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/Destroy()
	var/turf/tile = get_turf(src)
	if(tile)
		spill_embedded_objects()
		for(var/obj/item/item in (get_all_slots() | held_items) - issued_gear)
			if(!QDELETED(item) && item.loc == src && !istype(item, /obj/item/grabbing))
				transferItemToLoc(item, tile, force = TRUE)
		for(var/mob/other in contents.Copy())
			other.forceMove(tile)
	for(var/obj/item/gear as anything in issued_gear.Copy())
		if(!QDELETED(gear))
			qdel(gear)
	return ..()

// 禁卫始终使用原生战斗，不接受管理员批量点化。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/z121_can_enlighten()
	return FALSE

// 由巫妖统一分配目标。原生追击也要遵守场地、阵营和清醒限制。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/should_target(mob/living/L)
	if(!guard_ready || !isturf(loc) || !z121_fight_enemy_awake(L) || L == src || L.looks_dead() || z121_fight_wound_paralysis(L) || HAS_TRAIT(src, TRAIT_PACIFISM))
		return FALSE
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	return encounter && encounter.active() && isnull(encounter.all_down_since) && encounter.in_arena(src) && encounter.can_hit(L) && !faction_check_mob(L)

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/retaliate(mob/living/L)
	return

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/has_guard_target()
	return mode == NPC_AI_HUNT && !rts_order && z121_native_npc() && should_target(target) && z121_visible_in_view(src, target, world.view)

// 原生 AI 在 handle_combat 之前就会走上次算出的路径。失去目标时先撤销旧路线。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/move_along_path()
	if(!rts_order && !has_guard_target())
		clear_path()
		return 0
	return ..()

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/handle_combat()
	if(mode != NPC_AI_HUNT)
		return TRUE
	if(!has_guard_target())
		stand_down()
		return TRUE
	return ..()

// 原生寻路让出执行权后会直接检查相邻性，此时停战或目标删除可能已清空 target。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/Adjacent(atom/neighbor)
	if(!neighbor)
		return FALSE
	return ..()

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/monkey_attack(mob/living/L)
	if(L != target || !has_guard_target())
		return FALSE
	return ..()

// 武器前摇期间也可能停战，不能让旧挥击命中已经失效的目标。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	if(!client && tool && !view_only && isliving(ultimate_target) && ultimate_target != src && (ultimate_target != target || !has_guard_target()))
		return FALSE
	return ..()

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/stand_down()
	patrol.patrol_route.Cut()
	patrol.next_patrol_plan = 0
	if(!z121_native_npc() || rts_order)
		return
	clear_path()
	if(mode == NPC_AI_HUNT || target)
		back_to_idle()

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/ready_to_patrol(datum/z121_lich_controller/encounter)
	if(!guard_ready || rts_order || !z121_native_npc() || !isturf(loc) || !encounter.in_arena(src))
		return FALSE
	// 原生 AI 的寻路和攻击可跨多个处理周期，期间不再下达巡逻和转火命令。
	if(ai_currently_active || incapacitated() || doing || resisting || is_swinging() || atkswinging || npc_should_resist())
		return FALSE
	var/mob/living/chosen = encounter.choose_guard_target(src, target, TRUE)
	if(!chosen)
		if(mode == NPC_AI_HUNT || target)
			stand_down()
		return TRUE
	patrol.patrol_route.Cut()
	if(chosen != target)
		clear_path()
		frustration = 0
		target = chosen
		watch_target(target)
	mode = NPC_AI_HUNT
	handle_ai()
	return FALSE
