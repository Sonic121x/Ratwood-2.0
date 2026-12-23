// 已知来源在防御、伤口与附加效果之前过滤。无来源的普通扣血仍需房内有挑战者。
/datum/z121_lich_controller/proc/admit_attack(atom/attacker)
	if(!automatic())
		return TRUE
	var/mob/living/opener
	if(attacker && attacker != boss)
		if(!in_arena(attacker))
			return FALSE
		if(isliving(attacker))
			if(is_ally(attacker))
				return FALSE
			var/mob/living/master = player_owner(attacker)
			if(master && !in_arena(master))
				return FALSE
			opener = master ? master : attacker
	if(!continue_battle())
		set_ward(TRUE)
		return FALSE
	engage(opener)
	return !QDELETED(src) && !QDELETED(boss)

/datum/z121_lich_controller
	var/mob/living/damage_source
	// 比较命中前后的实扣次数，避免狂暴回满血时漏掉触发转阶段的近战。
	var/body_hits = 0
	var/unclaimed_damage = 0
	var/damage_time = -1
	var/datum/weakref/pillar_caster
	var/pillar_time = -1

/datum/z121_lich_controller/proc/clear_damage_source()
	damage_source = null
	body_hits = 0
	unclaimed_damage = 0
	damage_time = -1
	pillar_caster = null
	pillar_time = -1

// arcyne_strike、虚空光束等在实际扣血后才报告攻击者。只有一次性、同拍的实扣数可被认领。
/datum/z121_lich_controller/proc/on_damage_report(datum/source, atom/attacker, damage)
	SIGNAL_HANDLER
	if(!isliving(attacker) || damage <= 0 || damage_time != world.time || unclaimed_damage <= 0)
		return
	var/loss = unclaimed_damage
	unclaimed_damage = 0
	credit_damage(attacker, loss)

/mob/living/simple_animal/hostile/boss/lich/adjustHealth(amount, updating_health = TRUE, forced = FALSE)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	if(fight.locked())
		fight.unclaimed_damage = 0
		return FALSE
	if(amount <= 0 || !fight.automatic())
		return ..()
	fight.unclaimed_damage = 0
	if((status_flags & GODMODE) || z121_in_star_ward() || !fight.admit_attack(fight.damage_source))
		return FALSE
	fight.refresh_contact()
	var/incoming = fight.absorb_bones(amount)
	if(incoming <= 0)
		return FALSE
	amount = fight.share_damage(incoming)
	// 原生可能将多段扣血合并到最后才 updatehealth。以实时损失量截断，不能用上次刷新后的 health。
	var/before = bruteloss
	amount = fight.cap_body_loss(amount)
	if(fight.locked())
		updating_health = TRUE
	var/was_raging = fight.raging
	var/old_max = maxHealth
	. = ..(amount, updating_health, forced)
	if(QDELETED(fight))
		return
	var/loss = bruteloss - before
	// 父级在扣血后立即 update_stat，狂暴会在返回前清除损失。沿用原生截断和舍入。
	if(!was_raging && fight.raging)
		loss = round(min(old_max, before + amount), DAMAGE_PRECISION) - before
	if(loss <= 0)
		return
	fight.body_hits++
	fight.charge_bones(incoming)
	if(!fight.focus)
		fight.begin_search()
	if(fight.damage_source)
		fight.credit_damage(fight.damage_source, loss)
	else
		fight.damage_time = world.time
		fight.unclaimed_damage = loss

// 所有损失分量共用一个剩余额度，父级更新生命之前就要把溢出部分舍去。
/datum/z121_lich_controller/proc/cap_body_loss(amount)
	if(lock_until)
		return amount
	var/remaining = boss.maxHealth * (1 - immortal_fraction) - boss.getBruteLoss() - boss.getOxyLoss() - boss.getToxLoss() - boss.getFireLoss() - boss.getCloneLoss()
	if(round(amount, DAMAGE_PRECISION) < round(remaining, DAMAGE_PRECISION))
		return amount
	start_immortality()
	return max(0, remaining)

// set*Loss 写的是独立分量的绝对值。只处理增加量，治疗和完整重置仍交给原生入口。
/datum/z121_lich_controller/proc/direct_loss(amount, old_loss)
	if(amount <= old_loss || !automatic())
		return amount
	unclaimed_damage = 0
	if((boss.status_flags & GODMODE) || boss.z121_in_star_ward() || !admit_attack(damage_source))
		return old_loss
	refresh_contact()
	var/incoming = absorb_bones(amount - old_loss)
	if(incoming <= 0)
		return old_loss
	var/loss = cap_body_loss(share_damage(incoming))
	charge_bones(incoming)
	return old_loss + loss

/mob/living/simple_animal/hostile/boss/lich/setOxyLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!z121_lich)
		return ..()
	if(z121_lich.locked())
		return 0
	amount = z121_lich.direct_loss(amount, getOxyLoss())
	return ..(amount, updating_health || z121_lich.locked(), forced)

/mob/living/simple_animal/hostile/boss/lich/setToxLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!z121_lich)
		return ..()
	if(z121_lich.locked())
		return 0
	amount = z121_lich.direct_loss(amount, getToxLoss())
	return ..(amount, updating_health || z121_lich.locked(), forced)

/mob/living/simple_animal/hostile/boss/lich/setCloneLoss(amount, updating_health = TRUE, forced = FALSE)
	if(!z121_lich)
		return ..()
	if(z121_lich.locked())
		return 0
	amount = z121_lich.direct_loss(amount, getCloneLoss())
	return ..(amount, updating_health || z121_lich.locked(), forced)

// 处理绕开 adjustHealth 的直接损失和失血判定。直接调用 death 或 qdel 的管理操作仍走原版流程。
/mob/living/simple_animal/hostile/boss/lich/update_stat()
	var/datum/z121_lich_controller/fight = z121_lich
	if(fight && fight.started && stat != DEAD)
		var/floor_health = maxHealth * fight.immortal_fraction
		if(!fight.lock_until && health <= floor_health && fight.automatic())
			fight.start_immortality()
		if(fight.locked())
			health = floor_health
		else if(fight.automatic())
			if(health <= 0 && fight.try_enrage())
				return
			fight.phase = max(fight.phase, fight.health_phase())
	return ..()

/mob/living/simple_animal/hostile/boss/lich/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	// 完全格挡的攻击可能不会进入 adjustHealth，不能认领上次伤害。
	fight.unclaimed_damage = 0
	if(fight.locked())
		return 0
	if(!forced && damage > 0 && !fight.admit_attack(fight.damage_source))
		return 0
	var/warded = fight.bone_ward && world.time < fight.bone_until && fight.automatic()
	var/hits_before = fight.body_hits
	// 火柱检查防御、结算直伤、叠层引爆在同一调用链。第四层仅在引爆时短暂存在。
	if(!fight.damage_source && fight.pillar_time == world.time && fight.pillar_caster && damagetype == BURN && has_status_effect(/datum/status_effect/debuff/scorched4))
		fight.damage_source = fight.pillar_caster.resolve()
		fight.pillar_caster = null
		. = ..()
		fight.damage_source = null
	else
		. = ..()
	// 原生 apply_damage 即使 adjustHealth 完全吸收也返回成功。
	if(warded && !QDELETED(fight) && hits_before == fight.body_hits)
		return 0

/mob/living/simple_animal/hostile/boss/lich/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight || !fight.automatic())
		return ..()
	if((P.starting && !fight.in_arena(P.starting)) || !fight.admit_attack(P.firer))
		return BULLET_ACT_BLOCK
	var/mob/living/previous = fight.damage_source
	var/previous_silver = fight.silver_source
	fight.silver_source = z121_lich_silver_projectile(P)
	fight.damage_source = isliving(P.firer) ? P.firer : null
	// 首击也要先确定难度。普通弹丸在 on_hit 乘算，魔导枪在 prehit 已加成，高难度须在查甲前还原光束伤害。
	var/previous_multiplier = P.npc_simple_damage_mult
	if(fight.hard_mode())
		P.npc_simple_damage_mult = 1
		var/obj/projectile/z121_alpha/beam = P
		if(istype(beam) && beam.shot)
			beam.damage = beam.shot.damage
	. = ..()
	if(!QDELETED(P))
		P.npc_simple_damage_mult = previous_multiplier
	if(QDELETED(fight))
		return
	fight.damage_source = previous
	fight.silver_source = previous_silver

/mob/living/simple_animal/hostile/boss/lich/attacked_by(obj/item/I, mob/living/user)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	if(!fight.admit_attack(user))
		return FALSE
	var/mob/living/previous = fight.damage_source
	var/previous_silver = fight.silver_source
	fight.silver_source = I.is_silver
	fight.damage_source = user
	var/hits_before = fight.body_hits
	. = ..()
	if(QDELETED(fight))
		return
	fight.damage_source = previous
	fight.silver_source = previous_silver
	if(fight.body_hits > hits_before)
		fight.react_to_melee(user)

/mob/living/simple_animal/hostile/boss/lich/attack_hand(mob/living/carbon/human/user)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	if(!fight.admit_attack(user))
		return TRUE
	var/mob/living/previous = fight.damage_source
	fight.damage_source = user
	var/hits_before = fight.body_hits
	. = ..()
	if(QDELETED(fight))
		return
	fight.damage_source = previous
	if(fight.body_hits > hits_before)
		fight.react_to_melee(user)

// 狼人和尸鬼等啃咬直接进入简单动物的 onbite。无主尸鬼仍须先经过敌我判断。
/mob/living/simple_animal/hostile/boss/lich/onbite(mob/living/carbon/human/user)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight || (!user?.client && !user?.is_risen_deadite()))
		return ..()
	if(!fight.admit_attack(user))
		return
	var/mob/living/previous = fight.damage_source
	fight.damage_source = user
	var/hits_before = fight.body_hits
	. = ..()
	if(!QDELETED(fight))
		fight.damage_source = previous
		if(fight.body_hits > hits_before)
			fight.react_to_melee(user)

/mob/living/simple_animal/hostile/boss/lich/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum, damage_flag = "blunt")
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	var/atom/thrower = throwingdatum?.get_thrower()
	if(!thrower && isitem(AM))
		var/obj/item/thrown_item = AM
		thrower = thrown_item.get_thrownby()
	if(!fight.admit_attack(thrower))
		return TRUE
	var/mob/living/previous = fight.damage_source
	var/previous_silver = fight.silver_source
	var/obj/item/weapon = AM
	fight.silver_source = istype(weapon) && weapon.is_silver
	fight.damage_source = isliving(thrower) ? thrower : null
	. = ..()
	fight.damage_source = previous
	fight.silver_source = previous_silver

/mob/living/simple_animal/hostile/boss/lich/attack_threshold_check(damage, bodypart = null, damagetype = BRUTE, armorcheck = 0)
	// 未过伤害阈值的挥击不会进入 apply_damage。
	if(z121_lich)
		z121_lich.unclaimed_damage = 0
	return ..()

/mob/living/simple_animal/hostile/boss/lich/attack_animal(mob/living/simple_animal/attacker)
	var/datum/z121_lich_controller/fight = z121_lich
	if(!fight)
		return ..()
	if(!fight.admit_attack(attacker))
		return FALSE
	// 原生挥击会休眠，不能跨越挥击时间把其他人的伤害算给召唤物。
	. = ..()
	if(. && !QDELETED(fight) && fight.damage_time == world.time && fight.unclaimed_damage > 0)
		fight.credit_damage(attacker, fight.unclaimed_damage)
		fight.unclaimed_damage = 0
		fight.react_to_melee(attacker)

/mob/living/simple_animal/hostile/boss/lich/guard_deflect_spell(spell_name = "法术", no_message = FALSE, mob/living/attacker, punish_caster = TRUE)
	if(!z121_lich || !z121_lich.automatic())
		return ..()
	z121_lich.pillar_caster = null
	var/is_pillar = spell_name == "烈焰之柱"
	if(is_pillar && QDELETED(attacker))
		return TRUE
	if(!z121_lich.admit_attack(attacker))
		return TRUE
	. = ..()
	// 火柱只增加两层，未到引爆阈值时不能将同拍其他法术造成的灼烧归给它。
	if(!. && is_pillar && get_scorch_stacks(src) >= 2)
		z121_lich.pillar_caster = WEAKREF(attacker)
		z121_lich.pillar_time = world.time

/obj/effect/curtain_fire
	var/z121_ignition_time

/obj/effect/curtain_fire/ComponentInitialize()
	. = ..()
	z121_ignition_time = world.time

// 原版火柱先对格内所有物体执行 fire_act，再进行防御检查。挡住场外火柱的额外点燃。
/mob/living/simple_animal/hostile/boss/lich/fire_act(added, maxstacks)
	if(z121_lich && z121_lich.automatic())
		if(!z121_lich.admit_attack(null))
			return
		if(!added && !maxstacks)
			var/obj/effect/curtain_fire/latest
			for(var/obj/effect/curtain_fire/fire in loc)
				if(fire.z121_ignition_time == world.time)
					latest = fire
			if(latest)
				var/mob/living/caster = latest.caster_ref?.resolve()
				if(!caster || !z121_lich.in_arena(caster))
					return
	return ..()

// 只包裹王座巫妖这一名受击者。保留原火幕的冷却、强制位移宽限、伤害和灼烧结算。
/obj/effect/curtain_fire/burn_occupant(mob/living/L, involuntary = FALSE)
	if(!istype(L, /mob/living/simple_animal/hostile/boss/lich))
		return ..()
	var/mob/living/simple_animal/hostile/boss/lich/lich = L
	var/datum/z121_lich_controller/fight = lich.z121_lich
	if(!fight || !fight.automatic())
		return ..()
	var/mob/living/caster = caster_ref?.resolve()
	if(!caster || !fight.admit_attack(caster))
		return
	var/mob/living/previous = fight.damage_source
	fight.damage_source = caster
	. = ..()
	fight.damage_source = previous
