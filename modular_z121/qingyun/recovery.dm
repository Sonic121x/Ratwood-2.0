// 飞剑、分光和破虚在真正出手时解除保护，落空也算。召剑、护体和撤离不算攻击。
/datum/qingyun_covenant/proc/end_duel_protection(mob/living/fighter)
	var/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/dragon = foe
	if(istype(dragon))
		dragon.duel?.end_recovery(fighter)

/datum/qingyun_duel
	// 每次强制倒地只建立一条记录，主调度器和命中检查共用。
	var/list/recoveries = list()

/datum/qingyun_duel/proc/update_recoveries()
	// 离场不会重置本次倒地，避免来回越界反复取得保护。
	for(var/datum/weakref/key as anything in recoveries)
		var/mob/living/fighter = key.resolve()
		var/datum/qingyun_recovery/recovery = recoveries[key]
		if(!fighter || fighter.stat == DEAD || recovery.finished(fighter))
			recoveries -= key
			qdel(recovery)
	var/mob/living/swordmaster = contract.master.current
	if(isliving(swordmaster))
		is_protected(swordmaster)
	for(var/mob/living/fighter in contract.combatants)
		if(fighter != swordmaster)
			is_protected(fighter)

/datum/qingyun_duel/proc/is_protected(mob/living/victim)
	if(QDELETED(victim) || !victim.client || victim.stat == DEAD || !contract.in_arena(victim))
		return FALSE
	var/datum/weakref/key = WEAKREF(victim)
	var/datum/qingyun_recovery/recovery = recoveries[key]
	if(recovery)
		if(!recovery.finished(victim))
			return world.time < recovery.expires
		recoveries -= key
		qdel(recovery)
	// 施控信号发在判免之前。只看生效后的状态，主动趴下仍有 CANSTAND。
	if((victim.mobility_flags & (MOBILITY_CANSTAND | MOBILITY_STAND)) || !(victim.IsKnockdown() || victim.IsParalyzed() || victim.IsUnconscious() || victim.stat == SOFT_CRIT))
		return FALSE
	recoveries[key] = new /datum/qingyun_recovery(victim, victim == contract.master.current)
	return TRUE

/datum/qingyun_duel/proc/end_recovery(mob/living/fighter)
	var/datum/qingyun_recovery/recovery = recoveries[WEAKREF(fighter)]
	recovery?.on_attack(fighter)

/datum/qingyun_duel/proc/clear_recoveries()
	QDEL_LIST_ASSOC_VAL(recoveries)

/datum/qingyun_recovery
	var/expires
	var/control_released = FALSE
	var/steady_at = 0
	var/list/aura

/datum/qingyun_recovery/New(mob/living/fighter, swordmaster)
	..()
	expires = world.time + 8 SECONDS
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_weapon))
	RegisterSignal(fighter, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(on_unarmed))
	RegisterSignal(fighter, COMSIG_Z121_FULU_RANGED_HIT, PROC_REF(on_attack))
	RegisterSignal(fighter, COMSIG_MOB_THROW, PROC_REF(on_throw))
	RegisterSignal(fighter, COMSIG_MOB_CAST_SPELL, PROC_REF(on_spell))
	if(swordmaster)
		aura = list()
		for(var/angle in list(0, 120, 240))
			aura += new /obj/effect/temp_visual/qingyun_aura(fighter, angle, FALSE)
		var/line = pick("起来！趁现在！", "我替你撑一会儿。快些，我可撑不了太久！")
		to_chat(fighter, span_notice("<b>青云</b>「[line]」"))

/datum/qingyun_recovery/Destroy()
	QDEL_LIST(aura)
	return ..()

/datum/qingyun_recovery/proc/finished(mob/living/fighter)
	// 快速起身后，站稳满两秒再遭击倒也算新的一次。主动趴下不会重新计时。
	if(steady_at && world.time >= steady_at && (world.time >= expires || !(fighter.mobility_flags & MOBILITY_CANSTAND)))
		return TRUE
	// 解控时只收短最后期限一次。即使一直不肯起身，保护也会到期。
	if(!control_released && (fighter.mobility_flags & MOBILITY_CANSTAND) && !fighter.IsStun())
		control_released = TRUE
		expires = min(expires, world.time + 4 SECONDS)
	if(!(fighter.mobility_flags & MOBILITY_STAND))
		steady_at = 0
		return FALSE
	if(!steady_at)
		steady_at = world.time + 2 SECONDS
	return FALSE

/datum/qingyun_recovery/proc/on_attack(mob/living/fighter)
	SIGNAL_HANDLER
	if(fighter.mobility_flags & MOBILITY_STAND)
		expires = 0

/datum/qingyun_recovery/proc/on_weapon(mob/living/fighter, mob/living/target, mob/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon?.force > 0 && !(weapon.item_flags & NOBLUDGEON) && !fighter.used_intent?.no_attack)
		on_attack(fighter)

/datum/qingyun_recovery/proc/on_unarmed(mob/living/fighter, atom/target)
	SIGNAL_HANDLER
	if(fighter.cmode && fighter.used_intent?.type != INTENT_HELP && (isliving(target) || istype(target, /obj/structure/qingyun_pillar)))
		on_attack(fighter)

/datum/qingyun_recovery/proc/on_throw(mob/living/fighter, atom/target)
	SIGNAL_HANDLER
	if(isliving(target) || istype(target, /obj/structure/qingyun_pillar))
		on_attack(fighter)

/datum/qingyun_recovery/proc/on_spell(mob/living/fighter, datum/action/cooldown/spell/spell, atom/target)
	SIGNAL_HANDLER
	if(istype(target, /mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun) || istype(target, /obj/structure/qingyun_pillar))
		on_attack(fighter)

/obj/structure/qingyun_pillar/attacked_by(obj/item/weapon, mob/living/user)
	if(isliving(user) && weapon.force > 0 && !user.used_intent?.no_attack)
		duel?.end_recovery(user)
	return ..()

/obj/structure/qingyun_pillar/bullet_act(obj/projectile/projectile)
	if(isliving(projectile.firer) && !projectile.nodamage && projectile.damage > 0)
		duel?.end_recovery(projectile.firer)
	return ..()
