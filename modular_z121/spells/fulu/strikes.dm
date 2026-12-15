/datum/action/cooldown/spell/z121_fulu/pattern
	abstract_type = /datum/action/cooldown/spell/z121_fulu/pattern
	var/left = 0
	var/right = 1
	var/near_edge = 1
	var/far_edge = 5
	var/warning_type = /obj/effect/temp_visual/telegraph/thunderstrike
	var/tile_strike_visual = /obj/effect/temp_visual/thunderstrike_actual
	var/impact_sound = 'sound/magic/lightning.ogg'

/datum/action/cooldown/spell/z121_fulu/pattern/release(mob/living/carbon/human/user, atom/target)
	var/turf/origin = get_turf(user)
	if(!origin)
		return FALSE
	var/facing = telegraph_cardinal(user.dir)
	var/list/tiles = list()
	var/list/markers = list()
	var/delay = 2 SECONDS
	for(var/forward in near_edge to far_edge)
		for(var/side in left to right)
			var/list/offset = telegraph_rotate_offset(side, forward, facing)
			var/turf/tile = locate(origin.x + offset[1], origin.y + offset[2], origin.z)
			if(tile)
				tiles += tile
				markers += new warning_type(tile, delay)
	if(!length(tiles))
		return FALSE
	// 地印和霜纹与其他法术共用外观，只有这次绘制的地格使用符阵的结算时刻。
	var/datum/z121_fight_wave/wave = z121_mark_spell_delay(markers, name, user, delay, exempts_caster = TRUE, guardable = TRUE)
	addtimer(CALLBACK(src, PROC_REF(strike), user, tiles, origin, wave), delay)
	return TRUE

/datum/action/cooldown/spell/z121_fulu/pattern/proc/strike(mob/living/carbon/human/caster, list/tiles, turf/origin, datum/z121_fight_wave/wave)
	if(QDELETED(caster))
		wave?.z121_cancel_impact()
		return
	playsound(origin, impact_sound, 75, TRUE)
	var/list/struck = list()
	for(var/turf/tile as anything in tiles)
		strike_tile(tile)
		for(var/mob/living/victim in tile)
			if(victim == caster || victim.stat == DEAD || (victim.status_flags & GODMODE) || (victim in struck))
				continue
			struck += victim
			if(victim.anti_magic_check() || spell_guard_check(victim, TRUE, caster, FALSE))
				continue
			var/watching = wave?.watch_spell_hit(victim)
			hit(caster, victim, wave)
			if(watching)
				wave.UnregisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED)
			caster.log_message("以[name]击中了 [key_name(victim)]。", LOG_ATTACK)
	wave?.z121_finish_impact()

/datum/action/cooldown/spell/z121_fulu/pattern/proc/strike_tile(turf/tile)
	new tile_strike_visual(tile)

/datum/action/cooldown/spell/z121_fulu/pattern/proc/hit(mob/living/carbon/human/caster, mob/living/victim, datum/z121_fight_wave/wave)
	new /obj/effect/temp_visual/spell_impact(get_turf(victim), GLOW_COLOR_LIGHTNING, SPELL_IMPACT_HIGH)
	// 普通电击会沿拖拽和骑乘关系传导。符阵对每个预警格中的生物独立落雷。
	if(!iscarbon(victim))
		victim.electrocute_act(displayed_damage, caster, 1, SHOCK_NOSTUN)
		return
	if(HAS_TRAIT(victim, TRAIT_SHOCKIMMUNE))
		return
	var/conductivity = 1
	if(ishuman(victim))
		var/mob/living/carbon/human/H = victim
		conductivity = (H.gloves ? H.gloves.siemens_coefficient : 1) * H.physiology.siemens_coeff * H.dna.species.siemens_coeff
		if(conductivity > 0)
			H.electrocution_animation(10)
	if(conductivity > 0)
		victim?.z121_combat_ai?.record_recap_hit(wave)
		SEND_SIGNAL(victim, COMSIG_LIVING_ELECTROCUTE_ACT, displayed_damage, caster, conductivity, SHOCK_NOSTUN)
		victim.adjustFireLoss(displayed_damage * conductivity)
		SEND_SIGNAL(victim, COMSIG_ATOM_WAS_ATTACKED, caster, displayed_damage * conductivity)

/datum/action/cooldown/spell/z121_fulu/storm
	parent_type = /datum/action/cooldown/spell/z121_fulu/pattern
	name = "奔雷符"
	desc = "敕令前方宽三格、纵深五格的雷阵亮起，两秒后落下 60 点雷电伤害。阵中同伴也会中雷。"
	button_icon_state = "storm"
	edict = "雷部听宣，霆行五步。敕！"
	left = -1
	displayed_damage = 60

/datum/action/cooldown/spell/z121_fulu/five_thunders
	parent_type = /datum/action/cooldown/spell/z121_fulu/pattern
	name = "五雷符"
	desc = "精通符法后方能绘制。脚下展开七格见方的雷阵，两秒后对阵中除自己外的生物造成 120 点雷电伤害。"
	button_icon_state = "five_thunders"
	edict = "五方雷将，齐赴吾坛。五雷俱发，急急如律令！"
	left = -3
	right = 3
	near_edge = -3
	far_edge = 3
	blood_cost = 30
	point_cost = 0
	spell_tier = 4
	displayed_damage = 120

/datum/action/cooldown/spell/z121_fulu/fire
	parent_type = /datum/action/cooldown/spell/z121_fulu/pattern
	name = "火云符"
	desc = "前方三格见方显出火兆。两秒后火云翻涌，点燃地上的可燃物，并对阵中生物造成 80 点燃烧伤害，使其着火。"
	button_icon_state = "fire"
	edict = "南方丹火，结云于前。急急如律令！"
	left = -1
	far_edge = 3
	displayed_damage = 80
	warning_type = /obj/effect/temp_visual/telegraph/wall/fire
	tile_strike_visual = /obj/effect/temp_visual/z121_fulu_glyph/fire
	impact_sound = 'sound/magic/fireball.ogg'

/datum/action/cooldown/spell/z121_fulu/fire/strike_tile(turf/tile)
	..()
	for(var/obj/item/item in tile)
		item.fire_act()

/datum/action/cooldown/spell/z121_fulu/fire/hit(mob/living/carbon/human/caster, mob/living/victim)
	if(arcyne_strike(caster, victim, null, displayed_damage, BODY_ZONE_CHEST, BCLASS_BURN, spell_name = name, skip_animation = TRUE, damage_type = BURN) != ARCYNE_STRIKE_WARDED && !QDELETED(victim))
		victim.fire_act()

/datum/action/cooldown/spell/z121_fulu/earth
	parent_type = /datum/action/cooldown/spell/z121_fulu/pattern
	name = "地缚符"
	desc = "前方宽三格、纵深四格浮现地印，两秒后地锁合拢，将阵中生物定在原地三秒。"
	button_icon_state = "earth"
	edict = "地祇听令，锁足缚形。敕！"
	left = -1
	far_edge = 4
	warning_type = /obj/effect/temp_visual/telegraph/geomancy
	tile_strike_visual = /obj/effect/temp_visual/z121_fulu_glyph/earth
	impact_sound = 'sound/magic/webspin.ogg'

/datum/action/cooldown/spell/z121_fulu/earth/hit(mob/living/carbon/human/caster, mob/living/victim, datum/z121_fight_wave/wave)
	if(victim.Immobilize(3 SECONDS))
		victim?.z121_combat_ai?.record_recap_hit(wave)
	new /obj/effect/temp_visual/geas/long(get_turf(victim))

/datum/action/cooldown/spell/z121_fulu/water
	parent_type = /datum/action/cooldown/spell/z121_fulu/pattern
	name = "水气符"
	desc = "前方一列七格凝出霜纹。两秒后寒气涌过，对阵中生物造成 60 点寒冷伤害并施加一层寒霜。"
	button_icon_state = "water"
	edict = "北方玄水，凝气成霜。急急如律令！"
	right = 0
	far_edge = 7
	displayed_damage = 60
	warning_type = /obj/effect/temp_visual/telegraph/ice
	tile_strike_visual = /obj/effect/temp_visual/snap_freeze
	impact_sound = 'sound/spellbooks/crystal.ogg'

/datum/action/cooldown/spell/z121_fulu/water/hit(mob/living/carbon/human/caster, mob/living/victim)
	var/result = arcyne_strike(caster, victim, null, displayed_damage, BODY_ZONE_CHEST, BCLASS_BURN, spell_name = name, allow_shield_check = TRUE, damage_type = BURN, skip_animation = TRUE)
	if(result != ARCYNE_STRIKE_WARDED && !QDELETED(victim))
		apply_frost_stack(victim, 1)

/obj/effect/temp_visual/z121_fulu_glyph
	icon = 'modular_z121/spells/fulu/fulu_effects.dmi'
	randomdir = FALSE
	duration = 1.2 SECONDS

/obj/effect/temp_visual/z121_fulu_glyph/fire
	icon_state = "fire_cloud"

/obj/effect/temp_visual/z121_fulu_glyph/earth
	icon_state = "earth_chains"

/datum/action/cooldown/spell/z121_fulu/metal
	name = "锐金符"
	desc = "手执此符点击瞄准处，剑气沿直线斩击最多三个目标，各受 80 点斩击伤害。"
	button_icon_state = "metal"
	edict = "西方庚辛，化炁为锋。斩！"
	displayed_damage = 80

/datum/action/cooldown/spell/z121_fulu/metal/release(mob/living/carbon/human/user, atom/target)
	var/turf/aim = get_turf(target)
	var/turf/start = get_turf(user)
	if(!aim || !start || aim == start || aim.z != start.z)
		to_chat(user, span_warning("须先指明剑气去向。"))
		return FALSE
	var/obj/projectile/magic/arcyne_lance/z121_fulu/blade = new(start)
	blade.firer = user
	blade.def_zone = user.zone_selected
	blade.preparePixelProjectile(target, user)
	blade.fire()
	return TRUE

/obj/projectile/magic/arcyne_lance/z121_fulu
	name = "锐金剑气"
	icon = 'modular_z121/spells/fulu/golden_sword.dmi'
	icon_state = "golden_sword"
	damage = 80
	flag = "slash"
	woundclass = BCLASS_CUT
	hitsound = 'sound/combat/hits/bladed/smallslash (1).ogg'

/obj/projectile/magic/arcyne_lance/z121_fulu/on_hit(atom/target, blocked = FALSE, shield_zone)
	if(shield_zone)
		qdel(src)
		return BULLET_ACT_BLOCK
	return ..()
