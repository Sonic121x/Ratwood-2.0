// 四波王座禁卫均使用地牢骷髅的齐佐板甲和长剑，副手配塔盾。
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
	new /datum/z121_npc_pilot/lich_guard(src)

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

// 让原生死亡、战斗记录和点化解绑先完成，再从攻击调用栈外清掉遗体。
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

// 禁卫的控制权跟随遭遇，不接受管理员批量点化或解除。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/z121_can_enlighten()
	return FALSE

/datum/z121_npc_pilot/lich_guard/assign_pilot(mob/living/carbon/human/body, client/admin)
	var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/guard = body
	if(admin || !istype(guard) || !guard.lich_ref?.resolve() || !guard.z121_native_npc() || guard.z121_npc_pilot || guard.z121_combat_ai)
		return FALSE
	assigned_by = "大巫妖"
	return TRUE

/datum/z121_npc_pilot/lich_guard/valid()
	if(!..())
		return FALSE
	var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/guard = fighter
	var/datum/z121_lich_controller/encounter = guard.lich_ref?.resolve()
	return encounter && encounter.active() && isnull(encounter.all_down_since) && encounter.in_arena(guard)

// 由遭遇下达首次接战命令。点化 AI 之后的多人索敌也必须遵守相同的敌我、场地和清醒条件。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/should_target(mob/living/L)
	if(!z121_fight_enemy_awake(L) || L == src || L.looks_dead() || z121_fight_wound_paralysis(L) || HAS_TRAIT(src, TRAIT_PACIFISM))
		return FALSE
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	return encounter && encounter.active() && isnull(encounter.all_down_since) && encounter.in_arena(src) && encounter.can_hit(L) && !faction_check_mob(L)

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/retaliate(mob/living/L)
	return

// 保留原生起身、挣脱和灭火，禁止原生寻路与近战在点化 AI 之外出手。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/handle_combat()
	return TRUE

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/stand_down()
	patrol.patrol_route.Cut()
	patrol.next_patrol_plan = 0
	if(!z121_npc_pilot)
		return
	if(mode == NPC_AI_HUNT)
		back_to_idle()
	z121_npc_pilot.fight?.finish("王座禁卫停止追击。")

/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/proc/ready_to_patrol(datum/z121_lich_controller/encounter)
	if(!z121_npc_pilot || !z121_native_npc() || !isturf(loc) || !encounter.in_arena(src))
		return FALSE
	// 一场点化战斗只有一个移动调度器，包括失去视野后的搜索。
	if(z121_npc_pilot.fight || incapacitated() || doing || resisting || is_swinging() || atkswinging || npc_should_resist())
		return FALSE
	var/mob/living/chosen = encounter.choose_guard_target(src, target, TRUE)
	if(!chosen)
		if(mode == NPC_AI_HUNT)
			back_to_idle()
		return TRUE
	patrol.patrol_route.Cut()
	target = chosen
	watch_target(target)
	mode = NPC_AI_HUNT
	handle_ai()
	return FALSE
