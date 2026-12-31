/mob/living/carbon/human/species/human/northern/z121_cultist
	var/z121_next_shot = 0

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_quiver_arrow()
	var/obj/item/quiver/quiver = beltr
	if(!istype(quiver))
		return null
	for(var/obj/item/ammo_casing/caseless/rogue/arrow/blunt/arrow in quiver.arrows)
		if(arrow.loc == quiver && arrow.BB)
			return arrow
	return null

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_has_ammo(obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/bow)
	if(!istype(bow))
		return FALSE
	if(bow.chambered?.BB)
		return istype(bow.chambered, /obj/item/ammo_casing/caseless/rogue/arrow/blunt)
	return !isnull(z121_quiver_arrow())

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_drawing_bow(mob/living/victim, datum/intent/shoot/bow/shot)
	if(QDELETED(shot) || used_intent != shot || get_active_held_item() != shot.masteritem || incapacitated())
		return FALSE
	return shot.can_charge(victim) && z121_clear_shot(victim)

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_try_shot(mob/living/victim)
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/bow = get_active_held_item()
	if(client || doing || world.time < z121_next_shot || incapacitated() || !z121_has_ammo(bow))
		return FALSE
	if(!z121_clear_shot(victim) || !bow.can_trigger_gun(src))
		return FALSE
	var/datum/intent/shoot/bow/shot = locate(/datum/intent/shoot/bow) in possible_a_intents
	if(!shot || !shot.can_charge(victim))
		return FALSE
	rog_intent_change(possible_a_intents.Find(shot))
	face_atom(victim)
	shot.prewarning()
	shot.z121_observe_ranged_start()
	changeNext_move(1.6 SECONDS)
	if(!do_after(src, 1.6 SECONDS, progress = FALSE, extra_checks = CALLBACK(src, PROC_REF(z121_drawing_bow), victim, shot)))
		return TRUE
	if(QDELETED(src) || QDELETED(bow) || !z121_drawing_bow(victim, shot) || !bow.can_trigger_gun(src) || !z121_has_ammo(bow))
		return TRUE
	if(!stamina_add(shot.get_releasedrain()))
		return TRUE

	// 通过全部蓄力检查后才装箭，未能射出的真箭仍留在弓中。
	if(!bow.chambered?.BB)
		var/obj/item/quiver/quiver = beltr
		var/obj/item/ammo_casing/caseless/rogue/arrow/blunt/arrow = z121_quiver_arrow()
		bow.attackby(arrow, src, null)
		if(bow.chambered != arrow)
			return TRUE
		quiver.arrows -= arrow
		quiver.update_icon()
	// 原生装填会通过 transferItemToLoc 刷新手部意图，旧的 shot 已失效。
	if(istype(used_intent, /datum/intent/shoot/bow) && bow.can_shoot() && bow.chambered?.BB)
		changeNext_move(used_intent.clickcd)
		if(bow.afterattack(victim, src, FALSE, null))
			z121_next_shot = world.time + 6 SECONDS
	return TRUE

// 只移动身上实际存在的武器。失弓、断臂、箭尽和退路受阻都走同一换刀流程。
/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_switch_weapon(use_bow)
	if(!get_num_arms())
		return FALSE
	if(!has_hand_for_held_index(active_hand_index))
		swap_hand()
	var/obj/item/current = get_active_held_item()
	var/desired_type = use_bow ? /obj/item/gun/ballistic/revolver/grenadelauncher/bow/short : /obj/item/rogueweapon/huntingknife/idagger
	if(istype(current, desired_type))
		return TRUE
	var/obj/item/replacement = use_bow ? backr : beltl
	if(use_bow && !istype(replacement, desired_type))
		return FALSE
	if(current)
		var/stow_slot = use_bow ? SLOT_BELT_L : SLOT_BACK_R
		if(!equip_to_slot_if_possible(current, stow_slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
			return FALSE
		update_inv_hands()
		// 短弓的 dropped() 会卸箭，收弓时先把未射出的同一支箭放回箭袋。
		var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/short/bow = current
		var/obj/item/quiver/quiver = beltr
		if(istype(bow) && bow.chambered?.BB && istype(quiver) && quiver.eatarrow(bow.chambered))
			bow.chambered = null
			bow.get_ammo_list(FALSE, TRUE)
			bow.update_icon()
	if(!istype(replacement, desired_type) || !can_put_in_hand(replacement, active_hand_index))
		return FALSE
	if(!temporarilyRemoveItemFromInventory(replacement))
		return FALSE
	if(put_in_active_hand(replacement))
		return TRUE
	if(!QDELETED(replacement))
		replacement.forceMove(drop_location())
	return FALSE
