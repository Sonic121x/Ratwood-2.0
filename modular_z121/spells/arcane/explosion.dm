// 每日额度属于角色心智，重新获得法术不能刷新。
/datum/mind
	var/z121_explosion_day = -1

/datum/action/cooldown/spell/z121/self/explosion
	button_icon = 'modular_z121/icon/explosionicon.dmi'
	name = "爆裂魔法"
	expose_caster_on_deflect = FALSE
	desc = "在吟唱中召唤最强的攻击魔法，彻底摧毁 7x7 区域内一切，爆裂会吞噬一切。你也无法免疫自己的火焰。"
	button_icon_state = "explosionicon"
	sound = 'sound/magic/fireball.ogg'
	spell_color = GLOW_COLOR_FIRE
	glow_intensity = GLOW_INTENSITY_HIGH
	attunement_school = ASPECT_NAME_PYROMANCY

	click_to_activate = TRUE
	cast_range = SPELL_RANGE_PROJECTILE

	primary_resource_type = SPELL_COST_ENERGY
	primary_resource_cost = 0

	invocations = list()
	invocation_type = INVOCATION_NONE

	charge_required = TRUE
	weapon_cast_penalized = TRUE
	charge_time = 20 SECONDS
	charge_swingdelay_type = SWINGDELAY_CANCEL
	hold_drain = 1
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	charge_sound = 'modular_z121/sound/magic/explosioncharge.ogg'
	cooldown_time = 600 SECONDS

	associated_skill = /datum/skill/magic/arcane
	spell_impact_intensity = SPELL_IMPACT_HIGH

	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z

	var/blast_radius = 3
	var/list/explosion_chant_timers
	var/list/explosion_chant_lines = list(
		"比黑色更黑 比黑暗更暗的漆黑",
		"在此寄托吾真红的金光吧",
		"觉醒之时已到",
		"荒谬教会的堕落章理",
		"成为无形的扭曲而显现吧",
		"起舞吧 起舞吧 起舞吧",
		"吾之力量本源之愿的崩坏",
		"无人可及的崩坏",
		"将天地万象焚烧殆尽",
		"自深渊降临吧",
		"这就是人类最强威力的攻击手段",
		"这正是究极的攻击魔法",
		"Explosion！！！"
	)
	var/impact_delay = 2 SECONDS
	var/structural_damage = 1200
	var/mob_damage = 800
	displayed_damage = 800
	var/curtain_life = 20 SECONDS

/datum/action/cooldown/spell/z121/self/explosion/on_start_charge()
	. = ..()
	start_explosion_chant()

/datum/action/cooldown/spell/z121/self/explosion/on_end_charge(success, quiet = FALSE)
	if(success)
		say_explosion_chant_line(explosion_chant_lines[length(explosion_chant_lines)])
	stop_explosion_chant()
	return ..()

/datum/action/cooldown/spell/z121/self/explosion/can_cast_spell(feedback = TRUE)
	var/mob/living/carbon/human/caster = owner
	if(QDELETED(caster) || !caster.mind)
		return FALSE
	if(caster.mind.z121_explosion_day >= GLOB.dayspassed)
		if(feedback)
			caster.balloon_alert(caster, "今日已经施展过爆裂魔法！")
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121/self/explosion/after_cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(QDELETED(caster) || !caster.mind)
		return
	caster.mind.z121_explosion_day = GLOB.dayspassed
	caster.energy_add(-caster.energy)
	to_chat(caster, span_warning("体内法力已被爆裂魔法烧空。"))

/datum/action/cooldown/spell/z121/self/explosion/proc/start_explosion_chant()
	stop_explosion_chant()
	var/line_count = length(explosion_chant_lines)
	explosion_chant_timers = list()
	say_explosion_chant_line(explosion_chant_lines[1])
	for(var/i in 2 to line_count - 1)
		var/delay = (i - 1) * charge_time / (line_count - 1)
		explosion_chant_timers += addtimer(CALLBACK(src, PROC_REF(say_explosion_chant_line), explosion_chant_lines[i]), delay, TIMER_STOPPABLE)

/datum/action/cooldown/spell/z121/self/explosion/proc/stop_explosion_chant()
	for(var/timer_id in explosion_chant_timers)
		if(timer_id)
			deltimer(timer_id)
	explosion_chant_timers = null

/datum/action/cooldown/spell/z121/self/explosion/proc/say_explosion_chant_line(line)
	if(QDELETED(src) || QDELETED(owner) || !line)
		return
	owner.say(line, forced = "spell ([src])", language = /datum/language/common)

/datum/action/cooldown/spell/z121/self/explosion/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/H = owner
	if(!istype(H))
		return FALSE
	var/turf/center = get_turf(cast_on)
	if(!center)
		return FALSE
	if(!(center in get_hear(cast_range, get_turf(H))))
		to_chat(H, span_warning("我无法向看不见的地方施法！"))
		return FALSE

	for(var/turf/T in range(blast_radius, center))
		new /obj/effect/temp_visual/telegraph/wall/fire(T)
	center.visible_message(span_boldwarning("上方空气燃烧起来天地万象焚烧殆尽！"))
	new /obj/effect/temp_visual/explosioneffet(center)
	addtimer(CALLBACK(src, PROC_REF(fire_impact), center), impact_delay)
	return TRUE

/datum/action/cooldown/spell/z121/self/explosion/proc/fire_impact(turf/center)
	if(QDELETED(src) || QDELETED(owner))
		return
	var/mob/living/carbon/human/caster = owner
	playsound(center, 'sound/magic/fireball.ogg', 100, TRUE, 6)
	new /obj/effect/temp_visual/spell_impact(center, spell_color, spell_impact_intensity)

	for(var/turf/T in range(blast_radius, center))
		for(var/obj/structure/S in T.contents)
			S.take_damage_from(caster, structural_damage * 2, BRUTE, "blunt", cause = "with [name]")
		T.take_damage(structural_damage * 2, BRUTE, "blunt")
		for(var/mob/living/L in T.contents)
			if(L.anti_magic_check())
				continue
			if(spell_guard_check(L, TRUE))
				continue
			if(istype(caster) && ishuman(L))
				if(arcyne_strike(caster, L, null, mob_damage, BODY_ZONE_CHEST, BCLASS_BURN, spell_name = "爆裂魔法", damage_type = BURN, skip_animation = TRUE) == ARCYNE_STRIKE_WARDED)
					continue
			else
				L.adjustFireLoss(mob_damage)
			apply_scorch_stack(L, 2)
			L.Knockdown(3)

	for(var/turf/T in range(blast_radius, center))
		new /obj/effect/curtain_fire(T, curtain_life, owner)

	var/datum/effect_system/smoke_spread/smoke = new
	smoke.set_up(6, center)
	smoke.start()

/obj/effect/temp_visual/explosioneffet
	icon = 'modular_z121/icon/explosioneffet.dmi'
	icon_state = "explosioneffet"
	name = "爆裂"
	color = "#ff7722"
	randomdir = FALSE
	duration = 3 SECONDS

/obj/effect/temp_visual/explosioneffet/Initialize(mapload)
	. = ..()
	transform = matrix() * 3

/obj/item/book/granter/spell/explosion
	name = "爆裂魔法卷轴"
	desc = "教你施展爆裂魔法。"
	spell = /datum/action/cooldown/spell/z121/self/explosion
	spellname = "爆裂魔法"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "scrolldarkred"
	oneuse = TRUE
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	pickup_sound = 'sound/blank.ogg'
	remarks = list("你感受到了爆裂魔法的强大……", "你逐渐了解了这一最强攻击魔法……", "Explosion……")

/obj/item/book/granter/spell/explosion/onlearned(mob/living/carbon/user)
	..()
	if(oneuse)
		name = "被抽空的卷轴"
		desc = "这张卷轴曾写满魔法经文，如今其中知识已被他人抽走，表面空空如也。它已经毫无用处。"
		icon_state = "scroll"
		user.visible_message(span_warning("[src]上的魔法墨迹被硬生生抽离了！"))
