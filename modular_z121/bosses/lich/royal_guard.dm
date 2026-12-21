// 永生执念的两名禁卫使用地牢骷髅的齐佐板甲和长剑，副手配塔盾。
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

// 父类在生成一秒后重建双臂、骨化并穿戴装备，此前不允许原生 AI 自行接战。
/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/after_creation()
	if(QDELETED(src) || stat == DEAD || !lich_ref?.resolve() || !z121_native_npc())
		return
	var/list/prior_items = get_equipped_items(TRUE) | held_items
	. = ..()
	if(QDELETED(src) || stat == DEAD)
		return
	name_override = initial(name)
	real_name = name_override
	name = name_override
	faction = list("lich")
	// 只销毁本次配发的物品，保留其他来源的物品。
	for(var/obj/item/gear in (get_equipped_items(TRUE) | held_items) - prior_items)
		gear.item_flags |= DROPDEL
	if(istype(get_active_held_item(), /obj/item/rogueweapon/shield) && istype(get_inactive_held_item(), /obj/item/rogueweapon/sword))
		swap_hand()
	ADD_TRAIT(src, TRAIT_INFINITE_STAMINA, INNATE_TRAIT)
	ADD_TRAIT(src, TRAIT_INFINITE_ENERGY, INNATE_TRAIT)
	stamina_reset()
	update_energy()
	update_stamina()
	new /datum/z121_npc_pilot/lich_guard(src)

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
