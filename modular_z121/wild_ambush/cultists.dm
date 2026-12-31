/mob/living/carbon/human/species/human/northern/z121_cultist
	name = "邪教徒"
	mode = NPC_AI_IDLE
	aggressive = TRUE
	wander = FALSE
	ambushable = FALSE
	faction = list("z121_cultist")
	d_intent = INTENT_PARRY
	dodgetime = 3 SECONDS
	possible_rmb_intents = list()
	npc_jump_chance = 0
	var/cultist_role
	var/outfit_ready = FALSE
	var/next_retreat = 0

/mob/living/carbon/human/species/human/northern/z121_cultist/Initialize(mapload)
	. = ..()
	// 等待伏击方同步传入目标和编队位置。
	addtimer(CALLBACK(src, PROC_REF(after_creation)), 1)

/mob/living/carbon/human/species/human/northern/z121_cultist/after_creation()
	if(outfit_ready || QDELETED(src) || stat == DEAD)
		return
	..()
	if(!cultist_role)
		cultist_role = Z121_CULTIST_MELEE

	ADD_TRAIT(src, TRAIT_NOMOOD, TRAIT_GENERIC)
	ADD_TRAIT(src, TRAIT_NOHUNGER, TRAIT_GENERIC)
	var/datum/outfit/gear = new
	gear.armor = /obj/item/clothing/suit/roguetown/shirt/robe/black
	gear.head = /obj/item/clothing/head/roguetown/roguehood/red
	gear.pants = /obj/item/clothing/under/roguetown/tights/black
	gear.shoes = /obj/item/clothing/shoes/roguetown/boots/leather
	gear.belt = /obj/item/storage/belt/rogue/leather
	var/dagger = /obj/item/rogueweapon/huntingknife/idagger/steel/ancient/decrepit

	// 种族和年龄修正已完成，再按分工设定最终基础属性。
	var/list/ranks
	STAPER = 10
	STALUC = 10
	STAINT = 10
	STAWIL = 10
	STASPD = 10
	switch(cultist_role)
		if(Z121_CULTIST_ARCHER)
			name = "邪教徒射手"
			STASTR = 9
			STACON = 8
			ranks = list(/datum/skill/combat/bows = 2, /datum/skill/combat/knives = 1)
			gear.r_hand = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/short
			gear.beltl = dagger
			gear.beltr = /obj/item/quiver
		if(Z121_CULTIST_CASTER)
			name = "邪教徒施法者"
			STASTR = 8
			STACON = 8
			STASPD = 9
			STAINT = 12
			STAWIL = 11
			ranks = list(/datum/skill/magic/arcane = 2, /datum/skill/combat/staves = 1)
			gear.r_hand = /obj/item/rogueweapon/woodstaff
		else
			name = "邪教徒"
			STASTR = 10
			STACON = 10
			ranks = list(/datum/skill/combat/knives = 2, /datum/skill/combat/unarmed = 1, /datum/skill/combat/wrestling = 1)
			ADD_TRAIT(src, TRAIT_BREADY, TRAIT_GENERIC)
			gear.r_hand = dagger
	for(var/skill in ranks)
		adjust_skillrank(skill, ranks[skill] - get_skill_level(skill), TRUE)
	if(cultist_role != Z121_CULTIST_MELEE)
		maxStepsTick = 2

	real_name = name
	active_hand_index = 2
	var/obj/item/bodypart/head/head_part = get_bodypart(BODY_ZONE_HEAD)
	if(head_part)
		head_part.no_head_bounty = TRUE
	equipOutfit(gear)
	if(cultist_role == Z121_CULTIST_ARCHER && istype(beltr, /obj/item/quiver))
		var/obj/item/quiver/quiver = beltr
		for(var/i in 1 to 6)
			quiver.eatarrow(new /obj/item/ammo_casing/caseless/rogue/arrow/blunt(quiver))
	queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	outfit_ready = TRUE

/mob/living/carbon/human/species/human/northern/z121_cultist/process_ai()
	if(!outfit_ready)
		return stat == DEAD
	// 原生 AI 先沿旧路径移动再决策。给前排留一步绕侧，后排失去远程能力后仍能追击。
	if(mode == NPC_AI_HUNT && length(myPath) && !QDELETED(target) && target.z == z)
		var/distance = get_dist(src, target)
		if(cultist_role == Z121_CULTIST_MELEE)
			maxStepsTick = clamp(distance - 2, 1, initial(maxStepsTick))
		else if(z121_can_use_range() && ((distance <= 2 && world.time >= next_retreat) || z121_clear_shot(target)))
			clear_path()
	return ..()

/mob/living/carbon/human/species/human/northern/z121_cultist/should_target(mob/living/L)
	if(QDELETED(L) || L.stat != CONSCIOUS || faction_check_mob(L))
		return FALSE
	return ..()

/mob/living/carbon/human/species/human/northern/z121_cultist/equip_item(obj/item/I)
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_cultist/npc_try_backstep()
	// 后排只使用下方带冷却的后撤。近战留在前排。
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_cultist/do_best_melee_attack(mob/living/victim)
	if(!outfit_ready || !should_target(victim) || !get_num_arms())
		return FALSE
	if(!has_hand_for_held_index(active_hand_index))
		swap_hand()
	used_hand = active_hand_index
	if(check_arm_grabbed(used_hand))
		return FALSE
	var/obj/item/weapon = get_active_held_item()
	if(!weapon)
		rog_intent_change(4)
		used_intent = a_intent
		UnarmedAttack(victim, TRUE)
		changeNext_move(used_intent.clickcd)
		return TRUE
	if(!istype(weapon, /obj/item/rogueweapon/huntingknife/idagger) && !istype(weapon, /obj/item/rogueweapon/woodstaff))
		return FALSE
	// 匕首的第一个意图为直刺，单手木杖为敲击。
	rog_intent_change(1)
	used_intent = a_intent
	weapon.melee_attack_chain(src, victim)
	return TRUE

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_can_use_range()
	if(!has_active_hand() || check_arm_grabbed(active_hand_index))
		return FALSE
	if(cultist_role == Z121_CULTIST_CASTER)
		return istype(get_active_held_item(), /obj/item/rogueweapon/woodstaff)
	if(cultist_role != Z121_CULTIST_ARCHER || get_num_arms() < 2 || get_inactive_held_item() || check_arm_grabbed(get_inactive_hand_index()))
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/bow = get_active_held_item()
	if(!istype(bow))
		if(bow && (!belt || beltl))
			return FALSE
		bow = backr
	return z121_has_ammo(bow)

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_clear_shot(mob/living/victim)
	if(client || rts_order || IsDeadOrIncap() || mode != NPC_AI_HUNT || victim != target || !should_target(victim))
		return FALSE
	if(!isturf(loc) || !isturf(victim.loc) || z != victim.z || !z121_can_use_range())
		return FALSE
	return z121_clear_lane(loc, victim)

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_clear_lane(turf/origin, mob/living/victim)
	var/distance = get_dist(origin, victim)
	if(distance < 3 || distance > 6 || !can_see(origin, victim, 6))
		return FALSE
	for(var/turf/tile as anything in getline(origin, victim))
		if(tile.density || tile.opacity)
			return FALSE
		for(var/obj/obstacle in tile)
			if(obstacle.density || obstacle.opacity)
				return FALSE
		for(var/mob/living/other in tile)
			if(other != src && other != victim && other.stat != DEAD && faction_check_mob(other))
				return FALSE
	return TRUE

// 只走原生寻路可通行的相邻地格，避开其他角色，实际移动仍受抓握、碰撞等限制。
/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_step(mob/living/victim, retreat = FALSE, flank = FALSE)
	if(!(mobility_flags & MOBILITY_MOVE) || is_move_blocked_by_grab() || !isturf(loc))
		return FALSE
	var/turf/origin = loc
	var/distance = get_dist(src, victim)
	var/away = get_dir(victim, src) || dir
	var/side = pick(-45, 45)
	var/list/angles = retreat ? list(0, side, -side, 2 * side, -2 * side) : list(2 * side, -2 * side, 3 * side, -3 * side, side, -side)
	for(var/angle in angles)
		var/direction = turn(away, angle)
		var/turf/tile = get_step(src, direction)
		if(!tile || (locate(/mob/living) in tile) || !origin.reachableTurftest(src, tile))
			continue
		if(retreat)
			if(get_dist(tile, victim) <= distance)
				continue
		else if(flank)
			if(!tile.Adjacent(victim) || get_dir(victim, tile) == away)
				continue
		else if(!z121_clear_lane(tile, victim))
			continue
		if(step(src, direction, cached_multiplicative_slowdown))
			steps_moved_this_turn++
			return TRUE
	return FALSE

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_retreat(mob/living/victim)
	if(world.time < next_retreat)
		return FALSE
	next_retreat = world.time + 8 SECONDS
	var/steps = get_dist(src, victim) <= 1 ? 2 : 1
	for(var/i in 1 to steps)
		if(!z121_step(victim, retreat = TRUE))
			break
		if(i < steps)
			sleep(1)
			if(QDELETED(src) || client || IsDeadOrIncap() || mode != NPC_AI_HUNT || target != victim || !should_target(victim) || z != victim.z)
				return TRUE
			if(get_dist(src, victim) >= 3)
				break
	return get_dist(src, victim) > 1

/mob/living/carbon/human/species/human/northern/z121_cultist/handle_combat()
	if(!outfit_ready || client || IsDeadOrIncap())
		return TRUE
	if(mode != NPC_AI_HUNT)
		return ..()
	var/mob/living/victim = target
	if(QDELETED(victim))
		back_to_idle()
		return TRUE
	if(!should_target(victim) || z != victim.z || !isturf(victim.loc) || !isturf(loc))
		return ..()

	var/distance = get_dist(src, victim)
	if(cultist_role == Z121_CULTIST_MELEE)
		if(distance == 2 && z121_step(victim, flank = TRUE))
			clear_path()
		return ..()

	if(!z121_can_use_range())
		if(cultist_role == Z121_CULTIST_ARCHER)
			z121_switch_weapon(FALSE)
		return ..()
	if(distance > 6)
		return ..()

	if(distance >= 3)
		if(!z121_clear_lane(loc, victim))
			if(z121_step(victim))
				clear_path()
				return TRUE
			return ..()
		if(length(myPath) || pathfinding_target)
			clear_path()
		frustration = 0
		face_atom(victim)
		if(cultist_role == Z121_CULTIST_ARCHER)
			if(!z121_switch_weapon(TRUE))
				return ..()
			z121_try_shot(victim)
		else
			z121_try_wither(victim)
		// 蓄力时被贴身打断，在本轮立即处理退路。不能沿用已经丢失的目标。
		if(QDELETED(src) || client || rts_order || IsDeadOrIncap() || mode != NPC_AI_HUNT || target != victim || !should_target(victim))
			return TRUE
		if(z != victim.z || !isturf(victim.loc) || get_dist(src, victim) > 2)
			return TRUE

	clear_path()
	if(z121_can_use_range() && z121_retreat(victim))
		return TRUE
	if(cultist_role == Z121_CULTIST_ARCHER)
		z121_switch_weapon(FALSE)
	return ..()
