/mob/living/carbon/human/species/human/northern/z121_cultist
	var/datum/action/cooldown/spell/z121_cultist_wither/z121_wither_spell

/mob/living/carbon/human/species/human/northern/z121_cultist/proc/z121_try_wither(mob/living/victim)
	if(client || doing || incapacitated() || !istype(get_active_held_item(), /obj/item/rogueweapon/woodstaff))
		return FALSE
	if(!z121_clear_shot(victim))
		return FALSE
	if(QDELETED(z121_wither_spell))
		// 以祭司本身作为动作目标，删除祭司时由动作系统一并回收。
		z121_wither_spell = new(src)
		z121_wither_spell.Grant(src)
	if(!z121_wither_spell.IsAvailable())
		return FALSE
	face_atom(victim)
	visible_message(span_warning("[src]举起木杖，开始吟唱枯萎术！"))
	z121_wither_spell.Trigger(target = victim)
	return TRUE

/datum/action/cooldown/spell/z121_cultist_wither
	name = "枯萎术"
	desc = "在地面标记一道直线，短暂延迟后削弱仍在标记内的目标。"
	button_icon = 'icons/mob/actions/mage_hex.dmi'
	button_icon_state = "wither"
	sound = 'sound/magic/shadowstep_destination.ogg'
	spell_color = GLOW_COLOR_HEX
	glow_intensity = GLOW_INTENSITY_MEDIUM
	click_to_activate = TRUE
	retrigger_after_cooldown = FALSE
	cast_range = 6
	primary_resource_type = SPELL_COST_STAMINA
	primary_resource_cost = SPELLCOST_MAJOR_AOE
	invocations = list("枯萎，蔓延！")
	invocation_type = INVOCATION_SHOUT
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	charge_sound = 'sound/magic/charging.ogg'
	cooldown_time = 20 SECONDS
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z | SPELL_REQUIRES_NO_MOVE

/datum/action/cooldown/spell/z121_cultist_wither/get_adjusted_cooldown()
	return cooldown_time

/datum/action/cooldown/spell/z121_cultist_wither/get_magedex_charge_time()
	return charge_time

/datum/action/cooldown/spell/z121_cultist_wither/is_valid_target(atom/cast_on)
	var/mob/living/carbon/human/species/human/northern/z121_cultist/caster = owner
	if(!istype(caster) || caster.client || caster.incapacitated() || !isliving(cast_on))
		return FALSE
	if(!istype(caster.get_active_held_item(), /obj/item/rogueweapon/woodstaff))
		return FALSE
	return ..() && caster.z121_clear_shot(cast_on)

/datum/action/cooldown/spell/z121_cultist_wither/cast(atom/cast_on)
	if(!is_valid_target(cast_on))
		return FALSE
	. = ..()
	var/turf/origin = get_turf(owner)
	var/list/line = getline(origin, get_turf(cast_on))
	line -= origin
	var/delay = 1 SECONDS
	for(var/turf/tile as anything in line)
		new /obj/effect/temp_visual/telegraph/wither_line(tile, delay)
	// 已释放的预警独立结算，祭司死亡或被清理也不会撤销。
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(z121_cultist_wither_strike), WEAKREF(owner), WEAKREF(cast_on), line), delay)
	return TRUE

/proc/z121_cultist_wither_strike(datum/weakref/caster_ref, datum/weakref/victim_ref, list/line)
	for(var/turf/tile as anything in line)
		new /obj/effect/temp_visual/wither_strike(tile)
	var/mob/living/victim = victim_ref.resolve()
	if(!victim || victim.stat == DEAD || !(victim.loc in line))
		return
	if(victim.anti_magic_check())
		victim.visible_message(span_warning("黑暗魔法在[victim]周围消散！"))
		playsound(victim, 'sound/magic/magic_nulled.ogg', 100)
		return
	if(victim.guard_deflect_spell("枯萎术", TRUE, caster_ref.resolve(), FALSE))
		victim.visible_message(span_warning("[victim]抵抗了凋零诅咒！"))
		return
	if(!victim.has_status_effect(/datum/status_effect/buff/witherd))
		victim.apply_status_effect(/datum/status_effect/buff/z121_cultist_wither)

/datum/status_effect/buff/z121_cultist_wither
	id = "z121_cultist_wither"
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_cultist_wither
	status_type = STATUS_EFFECT_UNIQUE
	duration = 8 SECONDS
	effectedstats = list(STATKEY_STR = -1, STATKEY_CON = -1, STATKEY_WIL = -1, STATKEY_SPD = -1)

/atom/movable/screen/alert/status_effect/buff/z121_cultist_wither
	name = "轻度衰朽"
	desc = "我的力量、体质、意志和速度各降低了1点。"
	icon_state = "debuff"
	color = "#b884f8"
