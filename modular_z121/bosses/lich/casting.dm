// 新旧施法、选点、引导和接触法术共用此入口。束带限制也适用于法域放行的非魔法技能。
/proc/z121_casting_blocked(mob/caster, datum/spell, feedback = TRUE)
	if(z121_sling_blocks_ability(caster, feedback))
		return TRUE
	if(!z121_lich_silenced(caster) || QDELETED(spell))
		return FALSE
	if(!z121_lich_is_magic(caster, spell))
		return FALSE
	if(feedback)
		caster.balloon_alert(caster, "永寂法域压制了我的魔力！")
	return TRUE

// 新旧基类都默认关联奥术技能。按登记的法相、奥术、神术和额外的施法类型识别，
// 避免将职业按钮、徒手战技和种族动作一并禁用。无声与否不参与判定。
/proc/z121_lich_is_magic(mob/living/caster, datum/spell)
	if(istype(spell, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/action = spell
		if(istype(action, /datum/action/cooldown/spell/z121/self/dragon_wildshape) && istype(caster, /mob/living/carbon/human/species/wildshape))
			return FALSE
		var/static/list/allowed_actions = list(
			/datum/action/cooldown/spell/spirit_return,
			/datum/action/cooldown/spell/fly_up,
			/datum/action/cooldown/spell/fly_down,
			/datum/action/cooldown/spell/conjure_dismiss,
			/datum/action/cooldown/spell/projectile/vicious_mockery,
			/datum/action/cooldown/spell/z121/self/alpha_calibration,
			/datum/action/cooldown/spell/z121/self/dragontalons,
			/datum/action/cooldown/spell/z121/self/sensory_sharing_view,
			/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly,
		)
		if(is_type_in_list(action, allowed_actions))
			return FALSE
		if(action.source_aspect || action.zizo_spell || action.primary_resource_type == SPELL_COST_DEVOTION || action.secondary_resource_type == SPELL_COST_DEVOTION)
			return TRUE
		var/static/list/additional_magic = list(
			/datum/action/cooldown/spell/z121,
			/datum/action/cooldown/spell/projectile,
			/datum/action/cooldown/spell/touch,
			/datum/action/cooldown/spell/conjure_arcyne_ward,
			/datum/action/cooldown/spell/form_blade,
			/datum/action/cooldown/spell/zizo_beam,
			/datum/action/cooldown/spell/zizo_dominion,
		)
		return noc_is_arcane_spell(action) || !isnull(get_miracle_tier(action.type)) || is_type_in_list(action, additional_magic)

	var/obj/effect/proc_holder/spell/legacy = spell
	if(!istype(legacy))
		return FALSE
	if(istype(legacy, /obj/effect/proc_holder/spell/self/wildshape) && istype(caster, /mob/living/carbon/human/species/wildshape))
		return FALSE
	if(istype(legacy, /obj/effect/proc_holder/spell/targeted/shapeshift))
		return !(locate(/obj/shapeshift_holder) in caster)
	if(legacy.miracle || legacy.devotion_cost > 0 || legacy.zizo_spell || noc_is_arcane_spell(legacy) || !isnull(get_miracle_tier(legacy.type)))
		return TRUE
	// 部分亡灵术可以在原生抗魔下使用，未登记在可学习的奥术目录中。
	var/static/list/legacy_magic = list(
		/obj/effect/proc_holder/spell/aimed,
		/obj/effect/proc_holder/spell/aoe_turf/knock,
		/obj/effect/proc_holder/spell/invoked/projectile,
		/obj/effect/proc_holder/spell/invoked/firewalker,
		/obj/effect/proc_holder/spell/invoked/fire_cascade,
		/obj/effect/proc_holder/spell/invoked/eyebite,
		/obj/effect/proc_holder/spell/invoked/gravemark,
		/obj/effect/proc_holder/spell/invoked/raise_undead,
		/obj/effect/proc_holder/spell/invoked/raise_undead_guard,
		/obj/effect/proc_holder/spell/invoked/raise_undead_formation,
		/obj/effect/proc_holder/spell/invoked/tame_undead,
		/obj/effect/proc_holder/spell/invoked/command_undead,
		/obj/effect/proc_holder/spell/invoked/dark_grip,
		/obj/effect/proc_holder/spell/self/raise_skeleton,
		/obj/effect/proc_holder/spell/self/suicidebomb,
		/obj/effect/proc_holder/spell/self/basic_heal,
		/obj/effect/proc_holder/spell/targeted/touch,
		/obj/effect/proc_holder/spell/targeted/projectile,
		/obj/effect/proc_holder/spell/targeted/area_teleport,
		/obj/effect/proc_holder/spell/targeted/turf_teleport,
		/obj/effect/proc_holder/spell/targeted/ethereal_jaunt,
		/obj/effect/proc_holder/spell/targeted/forcewall,
		/obj/effect/proc_holder/spell/targeted/tesla,
	)
	return is_type_in_list(legacy, legacy_magic)

#define COMSIG_Z121_LICH_INTERRUPT_TOUCH "z121_lich_interrupt_touch"

// 只打断法术本身。通用 interrupt_spell_channel() 也会取消弓弩蓄力和其他 do_after。
/proc/z121_interrupt_blocked_magic(mob/living/caster)
	if(QDELETED(caster) || !caster.client)
		return
	SEND_SIGNAL(caster, COMSIG_Z121_LICH_INTERRUPT_TOUCH)
	var/interrupted = FALSE
	var/datum/action/cooldown/spell/selected = caster.click_intercept
	if(istype(selected) && selected.owner == caster && z121_casting_blocked(caster, selected))
		// 非主动取消。原生 unset 会结束鼠标蓄力并注销按下、松开和二次选点信号。
		interrupted = selected.currently_charging || selected.charged
		selected.unset_click_ability(caster, refund_cooldown = FALSE)
		if(caster.client)
			caster.client.click_intercept_time = 0
	var/datum/action/cooldown/spell/channel = caster.channeling_spell
	if(channel?.owner == caster && (channel.currently_charging || channel.charged) && z121_casting_blocked(caster, channel))
		interrupted = TRUE
		channel.cancel_casting()
	var/obj/effect/proc_holder/spell/legacy = caster.ranged_ability
	if(istype(legacy) && z121_casting_blocked(caster, legacy))
		if(caster.client?.charging && caster.used_intent == caster.mmb_intent && istype(caster.used_intent, /datum/intent/spell))
			interrupted = TRUE
			caster.stop_attack()
		legacy.deactivate(caster)
	// 强制取消不会走 on_end_charge 的视角还原分支。
	if(interrupted && !caster.client?.charging)
		caster.set_tempfixeye(FALSE)
		if(!caster.fixedeye)
			caster.nodirchange = FALSE

// MOD 自行引导的法术在 do_after 中复核，避免领域在等待期间结束后继续原来的施法。
/datum/action/cooldown/spell/proc/z121_lich_can_channel(mob/user)
	return !QDELETED(src) && !QDELETED(user) && !z121_casting_blocked(user, src)

// Activate 在子类 before_cast 的选点或弹窗结束后、释放和扣费前再检查一次资源。
/datum/action/cooldown/spell/check_cost(feedback = TRUE)
	if(z121_casting_blocked(owner, src, feedback))
		return FALSE
	return ..()

// 原生按手治疗等在接触后自行调用一次或多次 do_after，不经过施法动作的蓄力处理。
// 人形角色也可能在接触法术引导时被绑。只监听本次手掌调用，不接管已经开始的其他读条。
/proc/z121_lich_watch_touch(mob/living/caster, obj/item/hand, datum/spell)
	if(caster?.client && !caster.doing && !QDELETED(hand) && !QDELETED(spell) && (ishuman(caster) || istype(get_area(caster), /area/rogue/under/cave/licharena/bossroom)))
		return new /datum/z121_lich_touch(caster, hand, spell)

/datum/z121_lich_touch
	var/obj/item/hand
	var/datum/spell
	var/channeling = FALSE

/datum/z121_lich_touch/New(mob/living/caster, obj/item/held, datum/ability)
	..()
	hand = held
	spell = ability
	RegisterSignal(caster, COMSIG_DO_AFTER_BEGAN, PROC_REF(start_channel))
	RegisterSignal(caster, COMSIG_DO_AFTER_ENDED, PROC_REF(end_channel))
	RegisterSignal(caster, COMSIG_Z121_LICH_INTERRUPT_TOUCH, PROC_REF(interrupt))
	RegisterSignal(hand, COMSIG_QDELETING, PROC_REF(on_hand_deleted))

/datum/z121_lich_touch/proc/start_channel(mob/living/caster)
	SIGNAL_HANDLER
	channeling = caster.get_active_held_item() == hand
	// 符文结界可能在选完符文后才开始读条，此时法域已经展开。
	interrupt(caster)

/datum/z121_lich_touch/proc/end_channel()
	SIGNAL_HANDLER
	channeling = FALSE

/datum/z121_lich_touch/proc/interrupt(mob/living/caster)
	SIGNAL_HANDLER
	if(channeling && caster.doing && caster.get_active_held_item() == hand && z121_casting_blocked(caster, spell))
		caster.doing = FALSE

/datum/z121_lich_touch/proc/on_hand_deleted()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_lich_touch/Destroy()
	hand = null
	spell = null
	return ..()

#undef COMSIG_Z121_LICH_INTERRUPT_TOUCH

// 以下接触法术可以直接从手掌的 afterattack 释放，绕过动作按钮与标准的接触命中检查。
// 只拒绝本次施法，保留已经召出的手掌、剩余次数和主动收回的能力。
/datum/action/cooldown/spell/touch/rune_ward/cast_on_hand_hit(obj/item/melee/new_touch_attack/hand, atom/victim, mob/living/carbon/caster, list/modifiers)
	if(z121_casting_blocked(caster, src))
		return FALSE
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(caster, hand, src)
	. = ..()
	qdel(channel)

/datum/action/cooldown/spell/touch/prestidigitation/cast_on_hand_hit(obj/item/melee/touch_attack/hand, atom/victim, mob/living/carbon/caster, list/modifiers)
	if(z121_casting_blocked(caster, src))
		return FALSE
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(caster, hand, src)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/orison/afterattack(atom/target, mob/living/carbon/human/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/lacrima/afterattack(mob/living/carbon/human/target, mob/living/carbon/human/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/loversruin/afterattack(atom/target, mob/living/carbon/human/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/cleave/afterattack(atom/target, mob/living/carbon/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/ascended_heal/afterattack(atom/target, mob/living/carbon/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)

/obj/item/melee/touch_attack/true_resurrection/afterattack(atom/target, mob/living/carbon/user, proximity)
	if(z121_casting_blocked(user, attached_spell))
		return
	var/datum/z121_lich_touch/channel = z121_lich_watch_touch(user, src, attached_spell)
	. = ..()
	qdel(channel)
