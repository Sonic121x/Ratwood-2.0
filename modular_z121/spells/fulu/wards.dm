/datum/action/cooldown/spell/z121_fulu/proc/can_attach(mob/living/carbon/human/user, mob/living/carbon/human/patient)
	if(!istype(patient) || patient.stat == DEAD || !(user == patient || user.Adjacent(patient)))
		to_chat(user, span_warning("须把此符贴在自己或身旁活人的身上。"))
		return FALSE
	if(patient != user && patient.anti_magic_check())
		to_chat(user, span_warning("符上的朱文在触及对方时黯淡下来。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/z121_fulu/horse
	name = "甲马符"
	desc = "贴于身上，速度 +3，动作冷却乘以 0.85，持续 20 秒。"
	button_icon_state = "horse"
	edict = "甲马着足，神行如风。急急如律令！"

/datum/action/cooldown/spell/z121_fulu/horse/release(mob/living/carbon/human/user, atom/target)
	var/mob/living/carbon/human/runner = target
	if(!can_attach(user, runner))
		return FALSE
	runner.apply_status_effect(/datum/status_effect/buff/z121_fulu_horse)
	return TRUE

/datum/status_effect/buff/z121_fulu_horse
	id = "z121_fulu_horse"
	duration = 20 SECONDS
	effectedstats = list(STATKEY_SPD = 3)
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_fulu_horse

/datum/status_effect/buff/z121_fulu_horse/nextmove_modifier()
	return 0.85

/atom/movable/screen/alert/status_effect/buff/z121_fulu_horse
	name = "甲马符"
	desc = "足下生风，速度 +3，动作冷却乘以 0.85。"
	icon = 'modular_z121/spells/fulu/fulu.dmi'
	icon_state = "horse"

/datum/action/cooldown/spell/z121_fulu/ward
	name = "护体灵符"
	desc = "贴于身上，20 秒内吸收最多 120 点伤害。再次贴符会补满护盾并刷新持续时间。"
	button_icon_state = "ward"
	edict = "金光卫体，百邪辟易。敕！"

/datum/action/cooldown/spell/z121_fulu/ward/release(mob/living/carbon/human/user, atom/target)
	var/mob/living/carbon/human/protected = target
	if(!can_attach(user, protected))
		return FALSE
	protected.apply_status_effect(/datum/status_effect/buff/z121_fulu_ward)
	return TRUE

/atom/movable/screen/alert/status_effect/buff/z121_fulu_ward
	name = "护体灵符"
	desc = "朱印护身，护盾破碎时余伤仍会及身。"
	icon = 'modular_z121/spells/fulu/fulu.dmi'
	icon_state = "ward"

/datum/status_effect/buff/z121_fulu_ward
	id = "z121_fulu_ward"
	duration = 20 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_fulu_ward
	var/remaining = 120

/mob/living/var/datum/status_effect/buff/z121_fulu_ward/z121_fulu_ward

/datum/status_effect/buff/z121_fulu_ward/on_apply()
	. = ..()
	if(.)
		owner.z121_fulu_ward = src

/datum/status_effect/buff/z121_fulu_ward/refresh()
	..()
	remaining = initial(remaining)

/datum/status_effect/buff/z121_fulu_ward/on_remove()
	if(owner?.z121_fulu_ward == src)
		owner.z121_fulu_ward = null
	return ..()

// 返回此次可抵消的伤害。只要还有余伤，护盾在进入下一个伤害入口前便已耗尽。
/datum/status_effect/buff/z121_fulu_ward/proc/absorb(amount)
	var/absorbed = min(max(amount, 0), remaining)
	remaining -= absorbed
	if(remaining <= 0)
		owner.visible_message(span_warning("[owner]身上的朱印碎成了金光！"))
		qdel(src)
	return absorbed

// 有些近战攻击通过物种直接结算，并以此处的返回值判断能否造成创伤。
/datum/species/apply_damage(damage, damagetype = BRUTE, def_zone = null, blocked, mob/living/carbon/human/H, forced = FALSE, spread_damage = FALSE)
	var/datum/z121_melee_attempt/attempt = H?.z121_begin_strike_damage(damage, damagetype, def_zone, blocked)
	if(damage > 0 && damagetype != TOX && H?.z121_has_spatial_barrier())
		return 0
	if(H?.z121_fulu_ward && damage > blocked && !(H.status_flags & GODMODE) && (damagetype == BRUTE || damagetype == BURN))
		var/mult = 1
		if(!forced)
			mult = (1 - H.physiology.damage_resistance / 100) * (damagetype == BRUTE ? brutemod * H.physiology.brute_mod : burnmod * H.physiology.burn_mod)
		mult *= CONFIG_GET(number/damage_multiplier)
		if(mult > 0)
			var/effective = (damage - blocked) * mult
			var/absorbed = H.z121_fulu_ward.absorb(effective)
			if(absorbed >= effective)
				return 0
			blocked += absorbed / mult
	var/datum/z121_dummy_safety/foreign_hit
	if(attempt && H.z121_dummy_safety)
		foreign_hit = H.z121_dummy_safety.exclude_attack(null, attempt)
	var/datum/z121_ai_fight/defender = H?.z121_combat_ai
	var/obj/item/bodypart/hit_part
	var/damage_before
	var/damage_generation
	if(defender && !spread_damage && def_zone && damage > blocked && (damagetype == BRUTE || damagetype == BURN))
		hit_part = isbodypart(def_zone) ? def_zone : H.get_bodypart(def_zone)
		if(hit_part?.owner == H)
			damage_before = hit_part.brute_dam + hit_part.burn_dam
			damage_generation = H.z121_damage_generation
	if(attempt)
		attempt.applying_damage = TRUE
	. = ..()
	foreign_hit?.end_exclusion()
	if(attempt)
		attempt.applying_damage = FALSE
	if(. && attempt && !QDELETED(H))
		attempt.confirm_damage(H)
	if(. && !isnull(damage_before) && !QDELETED(hit_part) && hit_part.owner == H && H?.z121_combat_ai == defender && H.z121_damage_generation == damage_generation && hit_part.brute_dam + hit_part.burn_dam > damage_before)
		defender.shield_hit_part = WEAKREF(hit_part)
		defender.shield_hit_generation = damage_generation
		defender.shield_hit_time = world.time

// 电击、坠落等也可直接损伤肢体，绕开物种的 apply_damage。
/obj/item/bodypart/receive_damage(brute = 0, burn = 0, stamina = 0, blocked = 0, updating_health = TRUE, required_status = null, list/burn_result = null)
	if(owner?.z121_has_spatial_barrier())
		return FALSE
	if(owner?.z121_fulu_ward && !(owner.status_flags & GODMODE) && (!required_status || status == required_status))
		var/mult = CONFIG_GET(number/damage_multiplier) * (1 - blocked / 100)
		if(mult > 0)
			if(brute > 0)
				brute -= owner.z121_fulu_ward.absorb(max(0, brute * mult - brute_reduction)) / mult
			if(burn > 0 && owner.z121_fulu_ward)
				burn -= owner.z121_fulu_ward.absorb(max(0, burn * mult - burn_reduction)) / mult
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record)
		return ..()
	var/training = record.training_damage()
	var/datum/z121_dummy_damage/entry = record.track_part(src, training)
	. = ..()
	if(!QDELETED(src))
		entry?.observe_part(src, training)

// 跨部位时为当前肢体分配刚好够用的一份。只读剩余护盾，不预扣也不试打。
/obj/item/bodypart/proc/z121_serpent_burn_budget(remaining)
	var/mult = CONFIG_GET(number/damage_multiplier)
	if(mult <= 0)
		return 0
	return CEILING((remaining + burn_reduction + owner?.z121_fulu_ward?.remaining) / mult, DAMAGE_PRECISION)

// 每次灼烧独立记录。若屏障或免疫提前拦截，结果保留为零。
/obj/item/bodypart/proc/z121_serpent_burn(amount)
	if(amount <= 0 || QDELETED(src) || QDELETED(owner))
		return 0
	var/list/burn_result = list(BURN = 0)
	receive_damage(burn = amount, required_status = BODYPART_ORGANIC, burn_result = burn_result)
	return burn_result[BURN]

// 此处已过种族的毒性反转和免疫判定，同样保留治疗与直接设置生命状态的语义。
/datum/status_effect/buff/z121_fulu_ward/proc/remaining_loss(amount)
	var/mult = CONFIG_GET(number/damage_multiplier)
	if(mult <= 0)
		return amount
	return amount - absorb(amount * mult) / mult

/mob/living/adjustToxLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && z121_has_spatial_barrier())
		return FALSE
	if(z121_fulu_ward && amount > 0 && !(status_flags & GODMODE))
		amount = z121_fulu_ward.remaining_loss(amount)
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(TOX)
	. = ..()
	z121_dummy_safety?.after_loss(TOX, training)

/mob/living/adjustOxyLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && z121_has_spatial_barrier())
		return FALSE
	if(z121_fulu_ward && amount > 0 && !(status_flags & GODMODE))
		amount = z121_fulu_ward.remaining_loss(amount)
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(OXY)
	. = ..()
	z121_dummy_safety?.after_loss(OXY, training)

/mob/living/adjustCloneLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && z121_has_spatial_barrier())
		return FALSE
	if(z121_fulu_ward && amount > 0 && !(status_flags & GODMODE))
		amount = z121_fulu_ward.remaining_loss(amount)
	if(!z121_dummy_safety)
		return ..()
	var/training = z121_dummy_safety.before_loss(CLONE)
	. = ..()
	z121_dummy_safety?.after_loss(CLONE, training)

/obj/item/organ/applyOrganDamage(d, maximum = maxHealth)
	if(d > 0 && owner?.z121_has_spatial_barrier())
		return
	if(owner?.z121_fulu_ward && d > 0 && maximum > damage && !(owner.status_flags & GODMODE))
		d = min(d, maximum - damage)
		d -= owner.z121_fulu_ward.absorb(d)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	var/training = record?.training_damage()
	var/datum/z121_dummy_damage/entry = record?.track_organ(src, training)
	var/old_damage = damage
	. = ..()
	if(!QDELETED(src))
		entry?.observe_organ(src, training)
	// 单独的内伤不会刷新宿主的生命值。
	if(owner && damage > old_damage)
		var/datum/status_effect/buff/z121_fulu_wood/effect = owner.has_status_effect(/datum/status_effect/buff/z121_fulu_wood)
		effect?.begin_healing()

/datum/action/cooldown/spell/z121_fulu/bone
	name = "续骨符"
	desc = "贴于选定部位，接合一处骨折，治疗该处最多 30 点蛮力伤及 30 点烧伤。"
	button_icon_state = "bone"
	edict = "断骨相续，筋脉归元。敕！"

/datum/action/cooldown/spell/z121_fulu/bone/release(mob/living/carbon/human/user, atom/target)
	var/mob/living/carbon/human/patient = target
	if(!can_attach(user, patient))
		return FALSE
	var/obj/item/bodypart/limb = patient.get_bodypart(check_zone(user.zone_selected))
	var/datum/wound/fracture/fracture = limb?.has_wound(/datum/wound/fracture)
	if(!limb || (!fracture && !limb.brute_dam && !limb.burn_dam))
		to_chat(user, span_warning("此处无伤骨可续。"))
		return FALSE
	if(fracture)
		limb.remove_wound(fracture)
	limb.heal_damage(30, 30)
	patient.update_damage_overlays()
	patient.visible_message(span_notice("[patient]的[limb.name]上泛起一圈暖光。"))
	return TRUE

/datum/action/cooldown/spell/z121_fulu/wood
	name = "木生符"
	desc = "贴于身上，六十秒内首次受伤时立刻回春，此后每五秒再回春一次，共四次。每次治疗 5 点蛮力伤和 5 点烧伤。"
	button_icon_state = "wood"
	edict = "东方青木，荣脉回春。敕！"

/datum/action/cooldown/spell/z121_fulu/wood/release(mob/living/carbon/human/user, atom/target)
	var/mob/living/carbon/human/patient = target
	if(!can_attach(user, patient))
		return FALSE
	var/datum/status_effect/buff/z121_fulu_wood/effect = patient.has_status_effect(/datum/status_effect/buff/z121_fulu_wood)
	if(effect?.healing)
		to_chat(user, span_warning("木气正在疗伤，此时无需重贴。"))
		return FALSE
	patient.apply_status_effect(/datum/status_effect/buff/z121_fulu_wood)
	return TRUE

/atom/movable/screen/alert/status_effect/buff/z121_fulu_wood
	name = "木生符"
	desc = "木气护身，受伤时将分四次回春。"
	icon = 'modular_z121/spells/fulu/fulu.dmi'
	icon_state = "wood"

/datum/status_effect/buff/z121_fulu_wood
	id = "z121_fulu_wood"
	duration = 60 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_fulu_wood
	var/list/previous_losses
	var/healing = FALSE
	var/pulses_left = 4

/datum/status_effect/buff/z121_fulu_wood/on_apply()
	. = ..()
	if(!.)
		return
	previous_losses = list(BRUTE = 0, BURN = 0, TOX = 0, OXY = 0, CLONE = 0)
	for(var/kind in previous_losses)
		previous_losses[kind] = owner.get_damage_amount(kind)
	RegisterSignal(owner, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_update))
	RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(on_death))

/datum/status_effect/buff/z121_fulu_wood/proc/on_health_update()
	SIGNAL_HANDLER
	for(var/kind in previous_losses)
		var/loss = owner.get_damage_amount(kind)
		if(loss > previous_losses[kind])
			begin_healing()
			return
		previous_losses[kind] = loss

/datum/status_effect/buff/z121_fulu_wood/proc/begin_healing()
	if(healing || owner.stat == DEAD || world.time >= duration)
		return
	healing = TRUE
	duration = -1
	UnregisterSignal(owner, COMSIG_LIVING_HEALTH_UPDATE)
	linked_alert?.update_countdown(0)
	to_chat(owner, span_notice("木生符上的枝纹舒展开来，一股暖意流向伤处。"))
	// 待本次伤害结算完毕再回春，以免在更新生命状态时递归治疗。
	addtimer(CALLBACK(src, PROC_REF(heal_once)), 0)

/datum/status_effect/buff/z121_fulu_wood/proc/heal_once()
	if(QDELETED(owner) || owner.stat == DEAD)
		qdel(src)
		return
	owner.heal_overall_damage(5, 5)
	if(--pulses_left <= 0)
		qdel(src)
	else
		addtimer(CALLBACK(src, PROC_REF(heal_once)), 5 SECONDS)

/datum/status_effect/buff/z121_fulu_wood/proc/on_death()
	SIGNAL_HANDLER
	qdel(src)

/datum/status_effect/buff/z121_fulu_wood/on_remove()
	UnregisterSignal(owner, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_DEATH))
	previous_losses = null
	return ..()
