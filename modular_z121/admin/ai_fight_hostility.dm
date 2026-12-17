// 待命与交战共用同一组监听。这里只认本人的直接交手，入场资格、可见性和去重由名单统一检查。
// 不监听通用受伤回执。它也包含顺势劈的旁人、投射物误伤和未确认来源的伤害。
/datum/z121_fight_watch
	var/turf/firing_tile

/datum/z121_fight_watch/proc/watch_attacks()
	RegisterSignal(fighter, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_MOB_ITEM_BEING_ATTACKED), PROC_REF(weapon_attack))
	RegisterSignal(fighter, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(hand_sent))
	RegisterSignal(fighter, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(hand_received))
	RegisterSignal(fighter, COMSIG_MOB_ATTACKED_BY_BITE, PROC_REF(bitten))
	RegisterSignal(fighter, COMSIG_ATOM_BULLET_ACT, PROC_REF(shot_received))
	RegisterSignal(fighter, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(shot_sent))
	RegisterSignal(fighter, COMSIG_MOVABLE_MOVED, PROC_REF(watch_firing_tile))
	RegisterSignal(fighter, COMSIG_ITEM_EQUIPPED, PROC_REF(watch_weapon))
	RegisterSignal(fighter, COMSIG_ITEM_DROPPED, PROC_REF(unwatch_weapon))
	watch_firing_tile()
	for(var/obj/item/weapon in fighter.held_items)
		watch_weapon(fighter, weapon, ITEM_SLOT_HANDS)

// AI 的 ClickOn、追加击及延迟战技不能将已移出名单的目标重新认作管理员的选择。
/datum/z121_fight_watch/proc/manual_attack()
	var/datum/z121_ai_fight/session = fighter.z121_combat_ai
	return !fighter.dualwield_processing && !session?.releasing && !session?.guard_kick && !session?.cast_pending

/datum/z121_fight_watch/proc/weapon_attack(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	if(!isliving(victim) || !isliving(attacker) || attacker == victim || !attacker.cmode || HAS_TRAIT(attacker, TRAIT_PACIFISM))
		return
	var/datum/intent/intent = attacker.used_intent
	if(!intent || intent.no_attack || intent.tranged || intent.tshield || intent.masteritem != weapon || !weapon || weapon.force <= 0 || (weapon.item_flags & NOBLUDGEON))
		return
	// 原生顺势劈次目标只收到接收方信号，结算期间的锋利度倍率为半值。
	if(source == victim && weapon.cleave_sharpness_mult == 1)
		notice_opponent(attacker, "遭到持械攻击")
	else if(source == attacker && manual_attack())
		notice_opponent(victim, "主动持械攻击", TRUE)

/datum/z121_fight_watch/proc/hand_sent(mob/living/source, atom/target, proximity)
	SIGNAL_HANDLER
	if(proximity && isliving(target) && manual_attack())
		hand_attack(source, target)

/datum/z121_fight_watch/proc/hand_received(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(isliving(attacker))
		hand_attack(attacker, source)

/datum/z121_fight_watch/proc/hand_attack(mob/living/attacker, mob/living/victim)
	if(!attacker.cmode || attacker == victim || HAS_TRAIT(attacker, TRAIT_PACIFISM))
		return
	if(!istype(attacker.used_intent, /datum/intent/unarmed/punch) && !istype(attacker.used_intent, /datum/intent/unarmed/claw))
		return
	if(attacker == fighter)
		notice_opponent(victim, "主动徒手攻击", TRUE)
	else
		notice_opponent(attacker, "遭到徒手攻击")

/datum/z121_fight_watch/proc/bitten(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(isliving(attacker) && attacker.cmode && !HAS_TRAIT(attacker, TRAIT_PACIFISM))
		notice_opponent(attacker, "遭到啃咬")

/datum/z121_fight_watch/proc/animal_attack(mob/living/simple_animal/attacker)
	notice_opponent(attacker, "遭到生物攻击")

// 弓弩和火器将发射物挂在枪身，法术通常挂在施法者脚下的格子。只跟踪当前格和本人的持物。
/datum/z121_fight_watch/proc/watch_firing_tile()
	SIGNAL_HANDLER
	if(firing_tile == fighter.loc)
		return
	if(firing_tile)
		UnregisterSignal(firing_tile, COMSIG_PROJECTILE_BEFORE_FIRE)
	firing_tile = isturf(fighter.loc) ? fighter.loc : null
	if(firing_tile)
		RegisterSignal(firing_tile, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(shot_sent))

/datum/z121_fight_watch/proc/watch_weapon(mob/living/source, obj/item/weapon, slot)
	SIGNAL_HANDLER
	if(slot == ITEM_SLOT_HANDS)
		RegisterSignal(weapon, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(shot_sent), override = TRUE)
	else
		unwatch_weapon(source, weapon)

/datum/z121_fight_watch/proc/unwatch_weapon(mob/living/source, obj/item/weapon)
	SIGNAL_HANDLER
	UnregisterSignal(weapon, COMSIG_PROJECTILE_BEFORE_FIRE)

/datum/z121_fight_watch/proc/shot_sent(atom/source, obj/projectile/shot, atom/target)
	SIGNAL_HANDLER
	if(shot?.firer == fighter && isliving(target) && !shot.nodamage && shot.damage > 0 && manual_attack())
		notice_opponent(target, "主动远程攻击", TRUE)

/datum/z121_fight_watch/proc/shot_received(mob/living/source, obj/projectile/shot)
	SIGNAL_HANDLER
	if(isliving(shot?.firer) && shot.original == source && !shot.nodamage && shot.damage > 0)
		notice_opponent(shot.firer, "遭到直接射击")

// 原生 setGrabState 只更新数值，不派发抓握信号。仅在强力抓握真正成立时记录，普通拉动不算。
/mob/living/setGrabState(newstate)
	var/previous = grab_state
	. = ..()
	if(previous > GRAB_PASSIVE || grab_state <= GRAB_PASSIVE || !isliving(pulling) || pulling.pulledby != src)
		return
	var/mob/living/victim = pulling
	victim.client?.z121_fight_watch?.notice_opponent(src, "遭到强力抓握")
	client?.z121_fight_watch?.notice_opponent(victim, "主动强力抓握", TRUE)

// 原生踢击信号在目标侧没有攻击者参数。等待原生确认动作完成，不能将被取消的踢击算入名单。
/mob/living/carbon/human/try_kick(atom/A, datum/intent/kick/kick_intent)
	var/mob/living/victim = isliving(A) ? A : null
	var/datum/z121_fight_watch/sender = client?.z121_fight_watch
	var/datum/z121_fight_watch/receiver = victim?.client?.z121_fight_watch
	var/manual = sender?.manual_attack()
	. = ..()
	if(!. || QDELETED(src) || QDELETED(victim))
		return
	if(!QDELETED(receiver) && receiver == victim.client?.z121_fight_watch)
		receiver.notice_opponent(src, "遭到踢击")
	if(manual && !QDELETED(sender) && sender == client?.z121_fight_watch)
		sender.notice_opponent(victim, "主动踢击", TRUE)
