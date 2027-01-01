/datum/status_effect/buff/z121_spatial_barrier
	id = "z121_spatial_barrier"
	duration = 2 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_spatial_barrier

/atom/movable/screen/alert/status_effect/buff/z121_spatial_barrier
	name = "空间屏障"
	desc = "空间将我的身体与伤害隔开。屏障消散前，攻击与伤势都无法夺走我的性命。"
	icon = 'modular_z121/spells/arcane/spatial_magic.dmi'
	icon_state = "spatial_barrier_self"

// 按到期时间判定，使伤害结算无需等待状态子系统的下一次处理。
/mob/living/proc/z121_has_spatial_barrier()
	var/datum/status_effect/barrier = has_status_effect(/datum/status_effect/buff/z121_spatial_barrier)
	return (barrier && world.time < barrier.duration) || z121_in_star_ward()

// 直接设置伤害的效果也要区分新增损伤和治疗。
/mob/living/carbon/human/setOxyLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > getOxyLoss() && z121_has_spatial_barrier())
		return FALSE
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(OXY)
	. = ..()
	z121_dummy_safety?.after_loss(OXY, training, absolute = TRUE)

/mob/living/carbon/human/setToxLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > getToxLoss() && z121_has_spatial_barrier())
		return FALSE
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(TOX)
	. = ..()
	z121_dummy_safety?.after_loss(TOX, training, absolute = TRUE)

/mob/living/carbon/human/setCloneLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > getCloneLoss() && z121_has_spatial_barrier())
		return FALSE
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(CLONE)
	. = ..()
	z121_dummy_safety?.after_loss(CLONE, training, absolute = TRUE)

/mob/living/carbon/human/adjustToxLoss(amount, updating_health = TRUE, forced = FALSE)
	// 嗜毒种族将解毒反转为毒伤时，会在进入通用毒伤结算之前先失血。
	if(amount < 0 && !forced && HAS_TRAIT(src, TRAIT_TOXINLOVER) && z121_has_spatial_barrier())
		return FALSE
	return ..()

/obj/item/organ/ears/adjustEarDamage(ddmg, ddeaf)
	if(ddmg > 0 && owner?.z121_has_spatial_barrier())
		ddmg = 0
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record)
		return ..()
	var/training = record.training_damage()
	var/datum/z121_dummy_damage/entry = record.track_organ(src, training)
	. = ..()
	entry?.observe_organ(src, training)

// 旧伤仍保留，出血不扣血。主动付出的血量或耐力沿用各自的资源接口。
/mob/living/carbon/human/bleed(amt)
	if(amt > 0 && z121_has_spatial_barrier())
		return FALSE
	if(!z121_dummy_safety || amt <= 0)
		return ..()
	z121_dummy_safety.before_bleed(amt)
	var/old_volume = get_blood_volume()
	. = ..()
	z121_dummy_safety?.after_bleed(old_volume)

/mob/living/carbon/human/can_be_blood_drunk()
	return !z121_has_spatial_barrier() && ..()

/obj/item/organ/heart/cursed/on_life()
	if(owner?.z121_has_spatial_barrier())
		return
	return ..()

// 已经附着的水蛭直接抽取血量，护体期间仍可以正常解毒或输血。
/obj/item/natural/worms/leech/process()
	if(is_embedded && !giving && host?.z121_has_spatial_barrier())
		blood_storage = max(blood_storage - drainage, 0)
		host.adjustToxLoss(toxin_healing)
		return FALSE
	return ..()

/obj/item/natural/worms/leech/on_embed_life(mob/living/user, obj/item/bodypart/bodypart)
	if(!giving && user?.z121_has_spatial_barrier())
		user.adjustToxLoss(toxin_healing)
		return FALSE
	return ..()

/obj/projectile/magic/bloodsteal/on_hit(atom/target, blocked = FALSE)
	var/mob/living/victim = target
	if(istype(victim) && victim.z121_has_spatial_barrier())
		qdel(src)
		return BULLET_ACT_BLOCK
	return ..()

/obj/item/bodypart/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, obj/item/weapon, pen_info, no_debuff)
	if(owner?.z121_has_spatial_barrier())
		return null
	var/datum/z121_dummy_safety/foreign_hit = owner?.z121_dummy_safety?.exclude_attack(user)
	owner?.z121_combat_ai?.observe_shield_contact(src, user, zone_precise, weapon)
	. = ..()
	foreign_hit?.end_exclusion()
	if(user?.z121_combat_ai?.pilot_choices && istype(., /datum/wound) && !istype(., /datum/wound/dynamic))
		user.z121_combat_ai.confirm_pilot_critical(owner, weapon, zone_precise)

/datum/wound/apply_to_bodypart(obj/item/bodypart/affected, silent = FALSE, crit_message = FALSE)
	if(affected?.owner?.z121_has_spatial_barrier())
		return FALSE
	affected?.owner?.z121_dummy_safety?.before_wound(src, affected)
	return ..()

/obj/item/bodypart/add_embedded_object(obj/item/embedder, silent = FALSE, crit_message = FALSE, entry_side = EMBED_ENTRY_FRONT)
	if(owner?.z121_has_spatial_barrier())
		return FALSE
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	var/training = record?.training_damage()
	. = ..(embedder, silent, crit_message, entry_side)
	if(. && !QDELETED(record) && (embedder in embedded_objects))
		if(training)
			record.embedded[embedder] = src
		else
			record.embedded -= embedder

/obj/item/bodypart/dismember(dam_type = BRUTE, bclass = BCLASS_CUT, mob/living/user, zone_precise = src.body_zone, damage = 0, vorpal = FALSE)
	if(owner?.z121_has_spatial_barrier())
		return FALSE
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record)
		return ..()
	var/datum/z121_dummy_safety/foreign_hit = record.exclude_attack(user)
	// 原生重爆炸写满肢体伤害后直接调用 dismember，即使抵抗成功也不能回退这次覆盖。
	if(record.external_depth && !user && brute_dam == max_damage)
		var/datum/z121_dummy_damage/entry = record.part_damage[src]
		if(entry)
			entry.refundable -= BRUTE
			entry.observe(BRUTE, brute_dam)
	var/obj/item/bodypart/previous = record.detaching_part
	var/list/prior_stress = record.capture_limb_stress(src)
	record.detaching_part = src
	. = ..()
	foreign_hit?.end_exclusion()
	if(!QDELETED(record))
		record.detaching_part = previous
		if(. && prior_stress)
			record.note_limb_stress(src, prior_stress)

// 胸部和无头骑士的头各有不经过普通断肢判定的实现。
/obj/item/bodypart/chest/dismember(dam_type = BRUTE, bclass = BCLASS_CUT, mob/living/user, zone_precise = src.body_zone, damage = 0, vorpal = FALSE)
	if(owner?.z121_has_spatial_barrier())
		return FALSE
	var/datum/z121_dummy_safety/foreign_hit = owner?.z121_dummy_safety?.exclude_attack(user)
	. = ..()
	foreign_hit?.end_exclusion()

/obj/item/bodypart/head/dullahan/dismember(dam_type = BRUTE, bclass = BCLASS_CUT, mob/living/user, zone_precise = src.body_zone, damage = 0, vorpal = FALSE)
	if(owner?.z121_has_spatial_barrier())
		return FALSE
	var/datum/z121_dummy_safety/foreign_hit = owner?.z121_dummy_safety?.exclude_attack(user)
	. = ..()
	foreign_hit?.end_exclusion()

/mob/living/carbon/human/death(gibbed, nocutscene = FALSE)
	if(z121_has_spatial_barrier())
		return FALSE
	var/datum/z121_dummy_safety/record = z121_dummy_safety
	if(!record || stat == DEAD)
		return ..()
	// 种族和护命效果仍可能拒绝死亡。实际死亡信号会先于本次原生调用返回。
	record.training_death = !gibbed && (record.training_damage() || record.training_blood_death())
	. = ..()
	if(!QDELETED(record) && stat != DEAD)
		record.training_death = FALSE

/mob/living/carbon/human/gib(no_brain, no_organs, no_bodyparts, safe_gib = FALSE)
	if(z121_has_spatial_barrier())
		return
	return ..()

/mob/living/carbon/human/dust(just_ash, drop_items, force)
	if(z121_has_spatial_barrier())
		return
	return ..()

/mob/living/carbon/human/check_cremation()
	if(z121_has_spatial_barrier())
		return
	return ..()

/mob/living/carbon/human/ex_act(severity, target, epicenter, devastation_range, heavy_impact_range, light_impact_range, flame_range)
	if((severity != EXPLODE_DEVASTATE && severity != EXPLODE_HEAVY) || !z121_has_spatial_barrier())
		var/datum/z121_dummy_safety/record = z121_dummy_safety
		if(!record)
			return ..()
		record.external_depth++
		. = ..()
		record.end_exclusion()
		return
	// 重爆炸会把 limb.brute_dam 直接写满。保留冲击控制、火焰和内容物的爆炸事件。
	contents_explosion(severity, target, epicenter, devastation_range, heavy_impact_range, light_impact_range, flame_range)
	SEND_SIGNAL(src, COMSIG_ATOM_EX_ACT, severity, target, epicenter, devastation_range, heavy_impact_range, light_impact_range, flame_range)
	var/distance = get_dist(src, epicenter)
	if(flame_range)
		fire_act((flame_range - distance) * 2)
	if(severity == EXPLODE_DEVASTATE)
		Unconscious(50 * devastation_range - 15 * distance)
		Knockdown(30 * devastation_range - 15 * distance)
	else
		Unconscious(10 * heavy_impact_range - 5 * distance)
		Knockdown(30 * heavy_impact_range - 5 * distance)

// 奥术护甲在人体结算之前承受耐久损失。
/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration)
	if(damage_amount > 0 && ward_owner?.z121_has_spatial_barrier())
		return 0
	return ..()
