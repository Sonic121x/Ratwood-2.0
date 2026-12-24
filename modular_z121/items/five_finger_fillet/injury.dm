// 桌面展示左手手背，右手执刀。用同一组检查拦住缺手、伤残和无指状态。
/datum/fillet_match/proc/table_arm(mob/living/carbon/human/player)
	var/obj/item/bodypart/arm = player.has_hand_for_held_index(1, TRUE)
	if(!arm || arm.body_zone != BODY_ZONE_L_ARM || player.get_bodypart(BODY_ZONE_L_ARM) != arm)
		return null
	if(!player.has_hand_for_held_index(2, TRUE))
		return null
	return arm

/datum/fillet_match/proc/miss(mob/living/carbon/human/player)
	var/obj/item/bodypart/arm = table_arm(player)
	if(!arm)
		return
	// 保留手套防护。只传入已核实的手臂实体，避免缺肢时自动转伤其他部位。
	var/blocked = player.run_armor_check(BODY_ZONE_PRECISE_L_HAND, "stab", damage = 1, blade_dulling = BCLASS_STAB, no_debuff = TRUE)
	if(stage == "play" && seat_for(player) == active && can_play(player) && table_arm(player) == arm)
		player.apply_damage(1, BRUTE, arm, blocked)
