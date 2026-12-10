/datum/z121_ai_fight
	var/original_zone
	var/original_aimheight
	var/ai_zone
	var/previous_rmb
	var/next_special_check = 0
	var/special_recovery_until = 0
	var/datum/special_intent/started_special
	var/datum/component/z121_highwayman_weapon/prepared_technique
	var/datum/status_effect/buff/clash/limbguard/prepared_guard

// 与原生护甲结算取同一套覆盖层。只读取防护等级，避免试算时损耗护甲或消耗破绽。
/datum/z121_ai_fight/proc/armor_rating(mob/living/carbon/human/opponent, zone, damage_type)
	if(!(damage_type in ARMOR_DR_TYPES))
		var/obj/item/clothing/armor = opponent.get_best_worn_armor(zone, damage_type)
		return armor ? armor.armor.getRating(damage_type) : 0
	var/list/layers = (damage_type in ARMOR_DR_ABSORB_TYPES) ? opponent.get_ordered_coverage_layers(zone, damage_type) : opponent.get_best_worn_armor_layered(zone, damage_type)
	var/rating = 0
	for(var/obj/item/clothing/layer as anything in layers)
		rating = max(rating, layers[layer])
	if(length(layers) && (damage_type in ARMOR_DR_RESIST_TYPES))
		rating = max(1, rating)
	return rating

/datum/z121_ai_fight/proc/aim_at_weak_armor()
	if(!ishuman(enemy))
		return
	var/mob/living/carbon/human/opponent = enemy
	var/obj/item/weapon = fighter.get_active_held_item()
	var/damage_type = weapon?.d_type || "blunt"
	var/best_rating = INFINITY
	var/best_priority = -1
	var/best_zone
	for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
		var/list/zones = list(part.body_zone) | part.subtargets
		for(var/zone in zones)
			// 兽形下身的左右腿已在 subtargets 中，直接瞄准下身会随机选腿。
			if(zone == BODY_ZONE_TAUR)
				continue
			var/rating = armor_rating(opponent, zone, damage_type)
			// 同等级优先胸口，其次是原生命中判定较宽松的大部位。
			var/priority = (zone == BODY_ZONE_CHEST) ? 2 : (check_zone(zone) == zone)
			if(rating < best_rating || (rating == best_rating && priority > best_priority))
				best_rating = rating
				best_priority = priority
				best_zone = zone
	if(best_zone && best_zone != fighter.zone_selected)
		ai_zone = best_zone
		fighter.select_zone(best_zone)
		fighter.update_zone_selector_hud()

/datum/z121_ai_fight/proc/try_weapon_special()
	if(world.time < next_special_check || HAS_TRAIT(fighter, TRAIT_PACIFISM) || !fighter.rmb_intent)
		return FALSE
	next_special_check = world.time + 1 SECONDS
	if(!(/datum/rmb_intent/strong in fighter.possible_rmb_intents) || fighter.has_status_effect(/datum/status_effect/debuff/specialcd) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/special_intent/special
	if(istype(weapon, /obj/item/rogueweapon))
		var/obj/item/rogueweapon/melee_weapon = weapon
		special = melee_weapon.special
	else if(istype(weapon, /obj/item/gun/ballistic/revolver/rune))
		var/obj/item/gun/ballistic/revolver/rune/runelock = weapon
		special = runelock.special
	else if(!weapon)
		special = fighter.unarmed_special
	if(!special || (special.requires_wielding && !weapon?.wielded))
		return FALSE
	var/skill = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(skill && fighter.get_skill_level(skill) < SKILL_LEVEL_JOURNEYMAN)
		return FALSE
	var/cost = special.stamcost < 1 ? special.stamcost * fighter.max_stamina : special.stamcost
	if(!HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && fighter.max_stamina - fighter.stamina <= cost)
		return FALSE
	if(!special_fits(special))
		return FALSE
	aim_at_weak_armor()
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		previous_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/strong)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		return FALSE
	// 由玩家右键入口支付体力、部署招式并结算冷却。持续动作中仍可手动结束代打。
	started_special = special
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src) || fleeing)
		return TRUE
	restore_rmb()
	prepared_guard = fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard)
	if(!prepared_guard && !fighter.has_status_effect(/datum/status_effect/debuff/specialcd))
		started_special = null
		return FALSE
	special_recovery_until = world.time + special.delay
	counter_ready = FALSE
	return TRUE

/datum/z121_ai_fight/proc/special_fits(datum/special_intent/special)
	var/turf/target = get_turf(enemy)
	if(special.range && get_dist(fighter, enemy) > special.range)
		return FALSE
	var/backstep = istype(special, /datum/special_intent/polearm_backstep)
	if(backstep && (!fighter.Adjacent(enemy) || !can_step(get_step(fighter, turn(fighter.dir, 180)))))
		return FALSE
	if(!length(special.tile_coordinates))
		return fighter.Adjacent(enemy)
	var/turf/origin = special.use_clickloc ? target : get_step(fighter, fighter.dir)
	var/list/offsets = special.tile_coordinates
	if(istype(special, /datum/special_intent/side_sweep))
		var/side = fighter.used_hand == 1 ? -1 : 1
		offsets = list(list(0, 0), list(side, 0), list(side, -1))
	var/list/pattern = telegraph_resolve_turfs(origin, special.respect_dir ? fighter.dir : NORTH, offsets, FALSE)
	if(!(target in pattern) || telegraph_path_blocked(get_turf(fighter), target))
		return FALSE
	for(var/turf/tile as anything in pattern)
		for(var/mob/living/bystander in tile)
			if(bystander != enemy && bystander != fighter && bystander.stat != DEAD)
				return FALSE
	return TRUE

// 行动栏中的近战武技只使用角色已经学会的招式。枪械终结技与学习菜单不参与代打。
/datum/z121_ai_fight/proc/prepare_melee_technique()
	var/datum/component/z121_highwayman/training = fighter.z121_highwayman
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!training?.selection_complete || !training.valid_melee_weapon(weapon) || weapon.z121_highwayman_weapon)
		return
	if(!fighter.used_intent || fighter.used_intent.tranged || fighter.used_intent.unarmed || fighter.used_intent.no_attack)
		return
	for(var/datum/action/z121_highwayman/technique as anything in training.techniques)
		if(istype(technique, /datum/action/z121_highwayman/duel) && !fighter.Adjacent(enemy))
			continue
		if(!technique.finisher && technique.owner == fighter && technique.IsAvailable() && technique.Trigger())
			prepared_technique = weapon.z121_highwayman_weapon
			return

/datum/z121_ai_fight/proc/restore_rmb()
	if(previous_rmb && istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		fighter.swap_rmb_intent(previous_rmb)
	previous_rmb = null

/datum/z121_ai_fight/proc/restore_tactics()
	if(started_special?.howner == fighter)
		started_special.cancelled = TRUE
	started_special = null
	restore_rmb()
	if(ai_zone && fighter.zone_selected == ai_zone)
		fighter.select_zone(original_zone)
		fighter.aimheight = original_aimheight
		fighter.update_zone_selector_hud()
	ai_zone = null
	if(!QDELETED(prepared_technique))
		qdel(prepared_technique)
	if(!QDELETED(prepared_guard))
		prepared_guard.remove_self()
