// 法诀随剑主学习，独立于剑招的持剑、好感和修剑冷却加成。
/datum/action/cooldown/spell/z121/qingyun
	abstract_type = /datum/action/cooldown/spell/z121/qingyun
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	primary_resource_type = SPELL_COST_STAMINA
	weapon_cast_penalized = FALSE
	charge_required = FALSE
	click_to_activate = FALSE
	button_icon = 'modular_z121/qingyun/spell_icons.dmi'
	button_icon_state = null
	has_visual_effects = FALSE // 各诀自带演出，保留公共头顶法印，不再叠加通用符阵和升波。
	spell_color = GLOW_COLOR_BUFF

/datum/action/cooldown/spell/z121/qingyun/can_cast_spell(feedback = TRUE)
	var/datum/qingyun_covenant/contract = GLOB.qingyun_covenant
	if(QDELETED(contract) || !contract.ready(owner) || contract.cultivation_suspended || !(type in contract.learned_spells))
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121/qingyun/is_valid_target(atom/cast_on)
	if(!..())
		return FALSE
	if(!click_to_activate || cast_on == owner)
		return TRUE
	var/turf/tile = get_turf(cast_on)
	if(!tile || tile.z != owner.z || !(tile in view(cast_range, owner)))
		to_chat(owner, span_warning("那处超出了法诀所及的视野。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/z121/qingyun/breath
	name = "调息诀"
	desc = "静立调息 1.5 秒，恢复 50 点体力。移动或受击会打断调息。"
	button_icon_state = "breath"
	primary_resource_cost = 0
	cooldown_time = 25 SECONDS
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	hold_drain = 0
	charge_swingdelay_type = SWINGDELAY_CANCEL
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z | SPELL_REQUIRES_NO_MOVE
	var/obj/effect/qingyun_spell/breath_aura

/datum/action/cooldown/spell/z121/qingyun/breath/show_cast_effect(mob/caster)
	. = ..()
	if(!QDELETED(caster) && QDELETED(breath_aura))
		breath_aura = new(null, caster, "breath", get_magedex_charge_time())

/datum/action/cooldown/spell/z121/qingyun/breath/clear_cast_effect(mob/caster)
	QDEL_NULL(breath_aura)
	return ..()

/datum/action/cooldown/spell/z121/qingyun/breath/cancel_casting(voluntary = FALSE, cost_mult_override = 0)
	// 受击取消会直接调用 end_charging，跳过正常收功时的转向恢复。
	if(currently_charging && owner)
		owner.set_tempfixeye(FALSE)
		if(!owner.fixedeye)
			owner.nodirchange = FALSE
	return ..()

/datum/action/cooldown/spell/z121/qingyun/breath/Remove(mob/living/remove_from)
	// 换身前在原身体上结束引导，清除受击监听和施法中的转向限制。
	if(currently_charging && owner == remove_from)
		on_end_charge(FALSE, TRUE)
	return ..()

/datum/action/cooldown/spell/z121/qingyun/breath/z121_apply(atom/cast_on)
	if(cast_on != owner || !can_cast_spell())
		return FALSE
	var/mob/living/caster = owner
	caster.stamina_add(-50)
	new /obj/effect/qingyun_spell(null, caster, "breath_finish", 0.5 SECONDS)
	to_chat(caster, span_notice("一息吐纳，胸中浊气尽散，四肢又有了力气。"))
	return TRUE

/datum/action/cooldown/spell/z121/qingyun/sight
	name = "灵目诀"
	desc = "凝神开目，使自己在黑暗中看得更清楚，持续 5 分钟。"
	button_icon_state = "sight"
	primary_resource_cost = 15
	cooldown_time = 90 SECONDS

/datum/action/cooldown/spell/z121/qingyun/sight/z121_apply(atom/cast_on)
	var/mob/living/caster = owner
	caster.apply_status_effect(/datum/status_effect/qingyun_sight)
	new /obj/effect/qingyun_spell(null, caster, "sight", 0.6 SECONDS)
	to_chat(caster, span_notice("一线清光掠过双眼，暗处的轮廓渐渐分明。"))
	return TRUE

/datum/action/cooldown/spell/z121/qingyun/sight/Remove(mob/living/remove_from)
	// 灵目仅对剑主本人有效，换身或暂离时不把夜视留给接管者。
	remove_from?.remove_status_effect(/datum/status_effect/qingyun_sight)
	return ..()

/atom/movable/screen/alert/status_effect/qingyun_sight
	name = "灵目诀"
	desc = "我在暗处也能辨清周围的景物。"
	icon = 'modular_z121/qingyun/spell_icons.dmi'
	icon_state = "sight"

/datum/status_effect/qingyun_sight
	id = "qingyun_sight"
	alert_type = /atom/movable/screen/alert/status_effect/qingyun_sight
	duration = 5 MINUTES
	status_type = STATUS_EFFECT_REFRESH

/datum/status_effect/qingyun_sight/on_apply()
	ADD_TRAIT(owner, TRAIT_DARKVISION, TRAIT_STATUS_EFFECT(id))
	owner.update_sight()
	return TRUE

/datum/status_effect/qingyun_sight/on_remove()
	REMOVE_TRAIT(owner, TRAIT_DARKVISION, TRAIT_STATUS_EFFECT(id))
	owner.update_sight()
	return ..()

/datum/action/cooldown/spell/z121/qingyun/bind_wind
	name = "缚风诀"
	desc = "以风缠住 5 格内的一个目标，使其移动间隔延长 25%，持续 5 秒。同类减速不叠加。"
	button_icon_state = "bind_wind"
	click_to_activate = TRUE
	self_cast_possible = FALSE
	cast_range = 5
	primary_resource_cost = 20
	cooldown_time = 20 SECONDS
	spell_tier = 2

/datum/action/cooldown/spell/z121/qingyun/bind_wind/z121_apply(atom/cast_on)
	var/mob/living/victim = cast_on
	if(!istype(victim) || victim.stat == DEAD || !isturf(victim.loc) || (victim.status_flags & GODMODE))
		to_chat(owner, span_warning("须对仍活着的目标施展缚风诀。"))
		return FALSE
	if(victim.anti_magic_check() || spell_guard_check(victim))
		to_chat(owner, span_warning("[victim]挡下了缚风诀。"))
		return TRUE
	victim.apply_status_effect(/datum/status_effect/z121_arrow_frost/qingyun_wind)
	SEND_SIGNAL(owner, COMSIG_Z121_FULU_RANGED_HIT, victim)
	victim.visible_message(span_warning("几缕疾风缠住了[victim]的双足。"), span_warning("风缠住了我的脚步！"))
	return TRUE

// 与霜缚等共用移速修正，保留各自的来源和持续时间，只取最强的倍率。
/datum/status_effect/z121_arrow_frost/qingyun_wind
	id = "qingyun_wind"
	slow_factor = 1.25
	duration = 5 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/qingyun_wind

// 复用状态自带的 mob_effect 清理。刷新只延长原状态，不叠第二条风带。
/datum/status_effect/z121_arrow_frost/qingyun_wind/on_apply()
	. = ..()
	if(.)
		mob_effect = new /obj/effect/qingyun_spell(null, owner, "bind_wind")

/atom/movable/screen/alert/status_effect/qingyun_wind
	name = "缚风诀"
	desc = "疾风束足，我的移动间隔延长了 25%。"
	icon = 'modular_z121/qingyun/spell_icons.dmi'
	icon_state = "bind_wind"

/datum/action/cooldown/spell/z121/qingyun/repel
	name = "回风掌"
	desc = "运掌掀起回风，将周围 1 格内的交战者和敌对怪物推开至多 2 格。遇阻即停，不直接造成伤害。"
	button_icon_state = "repel"
	sound = 'sound/magic/repulse.ogg'
	primary_resource_cost = 20
	cooldown_time = 25 SECONDS
	spell_tier = 2
	var/list/opponents = list()

// 选到回风掌时剑阵可能尚未解锁，独立记录与剑阵相同的交战信号。
/datum/action/cooldown/spell/z121/qingyun/repel/Grant(mob/grant_to)
	if(owner == grant_to)
		return
	. = ..()
	if(!isliving(owner))
		return
	var/mob/living/fighter = owner
	fighter.request_attack_relay()
	RegisterSignal(fighter, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT), PROC_REF(remember))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_weapon))
	RegisterSignal(fighter, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(on_unarmed))

/datum/action/cooldown/spell/z121/qingyun/repel/Remove(mob/living/remove_from)
	if(isliving(owner))
		var/mob/living/fighter = owner
		UnregisterSignal(fighter, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK))
		fighter.release_attack_relay()
	opponents.Cut()
	return ..()

/datum/action/cooldown/spell/z121/qingyun/repel/proc/remember(datum/source, mob/living/foe)
	SIGNAL_HANDLER
	if(!isliving(foe) || foe == owner)
		return
	for(var/datum/weakref/ref as anything in opponents)
		if(opponents[ref] <= world.time || !ref.resolve())
			opponents -= ref
	opponents[WEAKREF(foe)] = world.time + 15 SECONDS

/datum/action/cooldown/spell/z121/qingyun/repel/proc/on_weapon(datum/source, mob/living/foe, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon?.force > 0)
		remember(source, foe)

/datum/action/cooldown/spell/z121/qingyun/repel/proc/on_unarmed(mob/living/fighter, atom/foe)
	SIGNAL_HANDLER
	if(fighter.cmode && fighter.used_intent?.type != INTENT_HELP)
		remember(fighter, foe)

/datum/action/cooldown/spell/z121/qingyun/repel/z121_apply(atom/cast_on)
	var/mob/living/caster = owner
	var/turf/origin = get_turf(caster)
	new /obj/effect/temp_visual/qingyun_repel(origin)
	caster.visible_message(span_warning("[caster]一掌挥出，劲风向四面卷去！"), span_notice("我翻掌推出一道回风。"))
	for(var/mob/living/foe in view(1, origin))
		if(!isturf(foe.loc) || !z121_flying_weapon_enemy(caster, foe, opponents))
			continue
		if(foe.anchored || foe.buckled || !(foe.status_flags & CANPUSH) || HAS_TRAIT(foe, TRAIT_PUSHIMMUNE))
			continue
		if(foe.anti_magic_check() || spell_guard_check(foe, FALSE, caster, FALSE))
			continue
		var/direction = get_dir(origin, foe) || caster.dir
		// 逐格移动，不启动投掷流程，以免撞墙或撞人产生二次伤害。
		for(var/i in 1 to 2)
			var/turf/next = get_step(foe, direction)
			if(!next || next.is_blocked_turf(source_atom = foe) || !foe.Move(next, direction))
				break
			if(QDELETED(foe) || foe.loc != next)
				break
			new /obj/effect/temp_visual/dir_setting/qingyun_repel_trail(next, direction)
			if(foe.anchored || foe.buckled)
				break
	return TRUE

/datum/action/cooldown/spell/z121/qingyun/thunder
	name = "九霄引雷诀"
	desc = "选定 6 格内可见的地面或脚下，在 5×5 格内预警 1.6 秒后落雷，造成 60 点基础伤害。仅施法者免伤，同伴也会中雷。"
	button_icon_state = "thunder"
	spell_color = GLOW_COLOR_LIGHTNING
	sound = 'sound/magic/charging.ogg'
	click_to_activate = TRUE
	aim_assist = FALSE
	cast_range = 6
	primary_resource_cost = 40
	cooldown_time = 45 SECONDS
	spell_tier = 3
	displayed_damage = 60
	expose_caster_on_deflect = FALSE

/datum/action/cooldown/spell/z121/qingyun/thunder/z121_apply(atom/cast_on)
	var/turf/center = get_turf(cast_on)
	if(!isopenturf(center) || center.density)
		to_chat(owner, span_warning("须选定一处可见的地面才能引雷。"))
		return FALSE
	GLOB.qingyun_covenant.end_duel_protection(owner)
	var/delay = 1.6 SECONDS
	var/list/tiles = list()
	var/list/markers = list()
	for(var/turf/tile in range(2, center))
		if(!isopenturf(tile) || tile.density || telegraph_path_blocked(center, tile))
			continue
		tiles += tile
		markers += new /obj/effect/temp_visual/telegraph/thunderstrike/qingyun(tile, delay)
	var/datum/z121_fight_wave/wave = z121_mark_spell_delay(markers, name, owner, delay, exempts_caster = TRUE, guardable = TRUE)
	addtimer(CALLBACK(src, PROC_REF(strike), owner, center, tiles, wave), delay)
	return TRUE

/datum/action/cooldown/spell/z121/qingyun/thunder/proc/strike(mob/living/caster, turf/center, list/tiles, datum/z121_fight_wave/wave)
	if(QDELETED(caster) || !center)
		wave?.z121_cancel_impact()
		return
	playsound(center, 'sound/magic/lightning.ogg', 80, TRUE)
	var/list/struck = list()
	// 仅在预警过的格子结算生物伤害。地面、建筑和物品不走 fire_act。
	for(var/turf/tile in tiles)
		new /obj/effect/temp_visual/thunderstrike_actual/qingyun(tile)
		var/arc_shown = FALSE
		for(var/mob/living/victim in tile)
			if(victim == caster || victim.stat == DEAD || (victim.status_flags & GODMODE) || (victim in struck))
				continue
			struck += victim
			if(victim.anti_magic_check() || spell_guard_check(victim, FALSE, caster, FALSE))
				continue
			SEND_SIGNAL(caster, COMSIG_Z121_FULU_RANGED_HIT, victim)
			var/watching = wave?.watch_spell_hit(victim)
			var/damage
			if(iscarbon(victim))
				damage = arcyne_strike(caster, victim, null, displayed_damage, BODY_ZONE_CHEST, BCLASS_BURN, spell_name = name, skip_animation = TRUE, damage_type = BURN)
			else
				damage = victim.electrocute_act(displayed_damage, caster, 1, SHOCK_NOSTUN)
			if(watching)
				wave.UnregisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED)
			// 护体格挡、护甲全吸收或电击免疫时只有雷柱。同格多人受伤只闪一次电弧。
			if(damage > 0 && !arc_shown)
				new /obj/effect/temp_visual/qingyun_thunder_arc(tile)
				arc_shown = TRUE
	wave?.z121_finish_impact()

/datum/action/cooldown/spell/z121/qingyun/renew
	name = "青木回春诀"
	desc = "为自己或 4 格内的一个活体目标疗伤，10 秒内每 2 秒治疗 5 点物理伤害与 5 点烧伤，共 5 次。效果不叠加，目标死亡时停止。"
	button_icon_state = "renew"
	click_to_activate = TRUE
	cast_range = 4
	primary_resource_cost = 35
	cooldown_time = 45 SECONDS
	spell_tier = 3

/datum/action/cooldown/spell/z121/qingyun/renew/z121_apply(atom/cast_on)
	var/mob/living/patient = cast_on
	if(!istype(patient) || patient.stat == DEAD || !isturf(patient.loc))
		to_chat(owner, span_warning("回春诀只能对活物施放。"))
		return FALSE
	if(patient.anti_magic_check())
		to_chat(owner, span_warning("反魔法驱散了回春诀的生机。"))
		return FALSE
	if(patient.has_status_effect(/datum/status_effect/qingyun_renew))
		to_chat(owner, span_warning("回春诀尚在生效。"))
		return FALSE
	patient.apply_status_effect(/datum/status_effect/qingyun_renew)
	to_chat(patient, span_notice("一股温润的木气顺着经脉流向伤处。"))
	return TRUE

/atom/movable/screen/alert/status_effect/qingyun_renew
	name = "青木回春诀"
	desc = "木气正在疗伤，每 2 秒恢复 5 点物理伤害与 5 点烧伤。"
	icon = 'modular_z121/qingyun/spell_icons.dmi'
	icon_state = "renew"

/datum/status_effect/qingyun_renew
	id = "qingyun_renew"
	alert_type = /atom/movable/screen/alert/status_effect/qingyun_renew
	duration = 10 SECONDS
	needs_processing = FALSE

/datum/status_effect/qingyun_renew/on_apply()
	RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(on_death))
	new /obj/effect/qingyun_spell(null, owner, "renew", 0.6 SECONDS)
	// 各次治疗从施法时刻独立计时，避免状态轮询的累计延迟吞掉最后一次。
	for(var/i in 1 to 5)
		addtimer(CALLBACK(src, PROC_REF(heal_once), i), i * 2 SECONDS)
	return TRUE

/datum/status_effect/qingyun_renew/proc/heal_once(pulse)
	if(QDELETED(owner) || owner.stat == DEAD)
		qdel(src)
		return
	owner.heal_overall_damage(5, 5)
	new /obj/effect/qingyun_spell(null, owner, "renew_pulse", 0.6 SECONDS)
	if(pulse == 5)
		qdel(src)

/datum/status_effect/qingyun_renew/proc/on_death()
	SIGNAL_HANDLER
	qdel(src)

/datum/status_effect/qingyun_renew/on_remove()
	UnregisterSignal(owner, COMSIG_LIVING_DEATH)
	return ..()
