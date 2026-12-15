// 原生法术常让前摇、命中特效共用一个图标，动画寿命也不一定是落点时间。
// 只在同步生成标记的原生调用前后取差集。同格旧标记、同类的其他施法和命中特效均不重标。
/datum/z121_spell_marks
	var/turf/center
	var/radius
	var/visual_type
	var/list/existing

/datum/z121_spell_marks/New(atom/target, extent, marker_type)
	..()
	center = get_turf(target)
	radius = extent
	visual_type = marker_type
	existing = created()

/datum/z121_spell_marks/proc/created()
	. = list()
	if(!center)
		return
	for(var/obj/effect/temp_visual/mark in range(radius, center))
		if(mark.type == visual_type && !QDELETED(mark) && isturf(mark.loc) && !(mark in existing))
			. += mark

// 只写入标记，观察者仍需自行确认视锥、光照与可见性。原生初始化信号可能早于本次绑定。
/proc/z121_mark_spell_delay(list/markers, title, mob/living/source, delay, splash = 0, ordinal, hits = 1, interval = 0, antimagic = TRUE, exempts_caster = FALSE, guardable = FALSE)
	if(!length(markers))
		return
	var/deadline = world.time + max(world.tick_lag, CEILING(delay, world.tick_lag))
	var/datum/z121_fight_wave/wave = new(title, source, world.time, ordinal, deadline)
	wave.z121_blocked_by_antimagic = antimagic
	wave.z121_exempts_caster = exempts_caster
	wave.z121_guardable = guardable
	if(hits > 1)
		wave.z121_spell_hits = list()
		for(var/index in 1 to hits)
			wave.z121_spell_hits += deadline + (index - 1) * interval
		wave.z121_hold_until = wave.z121_spell_hits[hits]
	for(var/obj/effect/temp_visual/mark as anything in markers)
		wave.z121_bind_spell_marker(mark, splash)
	return wave

// 动态招式重画时复用原波次和截止时间，无需重新计时。
/datum/z121_fight_wave/proc/z121_bind_spell_marker(obj/effect/temp_visual/mark, splash = 0)
	if(QDELETED(mark) || !isturf(mark.loc))
		return
	mark.z121_recap_wave = src
	mark.z121_impact_at = max(world.time, expected_at)
	mark.z121_warning_radius = splash
	mark.z121_spell_kind = (length(z121_spell_hits) || ordinal) ? "连续" : "延迟"
	if(splash)
		SEND_GLOBAL_SIGNAL(COMSIG_Z121_SPLASH_WARNING, mark)
	else
		for(var/mob/living/carbon/human/body in mark.loc)
			body.z121_combat_ai?.queue_warning_scan()

// 只有原生命中循环明确排除施法者的招式才设置此项。
/datum/z121_fight_wave
	var/z121_exempts_caster = FALSE

/obj/effect/temp_visual/telegraph/z121_get_warning_radius(mob/living/viewer)
	if(viewer && z121_recap_wave?.z121_exempts_caster && z121_recap_wave.caster?.resolve() == viewer)
		return null
	return ..()

/datum/z121_fight_wave/proc/z121_watch_impact(turf/center, radius = 0)
	if(!center || cancelled || resolved)
		return
	. = list()
	for(var/mob/living/carbon/human/body in range(radius, center))
		if(watch_spell_hit(body))
			. += body

/datum/z121_fight_wave/proc/z121_finish_impact(list/watched, final_hit = TRUE)
	for(var/mob/living/carbon/human/body as anything in watched)
		UnregisterSignal(body, COMSIG_ATOM_WAS_ATTACKED)
	if(length(z121_spell_hits) && !resolved)
		z121_settled_hits++
	if(final_hit && !resolved)
		resolved = TRUE
		settled_at = world.time

/datum/z121_fight_wave/proc/z121_cancel_impact()
	if(!resolved)
		cancelled = TRUE
		resolved = TRUE

// 结算时只在该法术自己的回调栈内记录受到的奥术打击，不能按施法者和时间猜测归属。
// 管理员重置冷却后同一法术也可能重复施放。固定延迟回调在同一落点按创建顺序领取凭据。
/datum/action/cooldown/spell
	var/list/z121_pending_impacts

/datum/action/cooldown/spell/proc/z121_queue_impact(turf/center, datum/z121_fight_wave/wave)
	if(!wave || !center)
		return
	LAZYSET(z121_pending_impacts, wave, center)
	wave.RegisterSignal(src, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/datum/z121_fight_wave, z121_spell_deleted))

/datum/z121_fight_wave/proc/z121_spell_deleted(datum/source)
	SIGNAL_HANDLER
	z121_cancel_impact()

/datum/action/cooldown/spell/proc/z121_take_impact(turf/center, datum/z121_fight_wave/required)
	for(var/datum/z121_fight_wave/wave as anything in z121_pending_impacts)
		if(z121_pending_impacts[wave] != center || (required && required != wave))
			continue
		wave.UnregisterSignal(src, COMSIG_PARENT_QDELETING)
		LAZYREMOVE(z121_pending_impacts, wave)
		return wave

/datum/action/cooldown/spell/gravity/cast(atom/cast_on)
	if(z121_serpent_cast)
		return ..()
	var/datum/z121_spell_marks/marks = new(cast_on, 0, /obj/effect/temp_visual/gravity_trap)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, telegraph_delay, guardable = TRUE))

/datum/action/cooldown/spell/gravity/gravity_crush(turf/T)
	var/datum/z121_fight_wave/wave = z121_serpent_cast ? null : z121_take_impact(T)
	var/list/watched = wave?.z121_watch_impact(T)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/mass_crush/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, aoe_range, /obj/effect/temp_visual/gravity_trap)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, telegraph_delay, guardable = TRUE))

/datum/action/cooldown/spell/mass_crush/mass_crush_strike(turf/centerpoint, mob/living/carbon/human/caster)
	var/datum/z121_fight_wave/wave = z121_take_impact(centerpoint)
	var/list/watched = wave?.z121_watch_impact(centerpoint, aoe_range)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/crush/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 0, /obj/effect/temp_visual/kinetic_blast)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, telegraph_delay, guardable = TRUE))

/datum/action/cooldown/spell/crush/crush_strike(turf/T, mob/living/carbon/human/caster)
	var/datum/z121_fight_wave/wave = z121_take_impact(T)
	var/list/watched = wave?.z121_watch_impact(T)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/geas/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, area_of_effect, /obj/effect/temp_visual/geas)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, delay, guardable = TRUE))

// 誓缚不造成奥术打击。仅在通过抗魔和防御后，按原生施加束缚的时机记接触。
/datum/action/cooldown/spell/geas
	var/datum/z121_fight_wave/z121_applying_geas

/datum/action/cooldown/spell/geas/spell_guard_check(mob/living/target, no_message = FALSE, mob/living/attacker, punish_caster)
	. = ..()
	if(!. && z121_applying_geas)
		target?.z121_combat_ai?.confirmed_spell_contact(z121_applying_geas)

/datum/action/cooldown/spell/geas/apply_geas(turf/T, mob/living/caster)
	z121_applying_geas = z121_take_impact(T)
	. = ..()
	z121_applying_geas?.z121_finish_impact()
	z121_applying_geas = null

// 雷光圣矛的中心与边缘动画会先后消失，但所有格子共用 step_delay。
/obj/item/rogueweapon/light_spear
	var/datum/z121_fight_wave/z121_spear_wave
	var/z121_spear_pending = 0

/obj/item/rogueweapon/light_spear/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	var/datum/z121_spell_marks/core = new(hit_atom, 0, /obj/effect/temp_visual/trap/thunderstrike)
	var/datum/z121_spell_marks/ring = new(hit_atom, 1, /obj/effect/temp_visual/trap/thunderstrike/layer_one)
	var/mob/living/caster = throwingdatum?.get_thrower()
	. = ..()
	if(.)
		var/list/markers = core.created() + ring.created()
		z121_spear_pending = length(markers)
		z121_spear_wave = z121_mark_spell_delay(markers, initial(name), isliving(caster) ? caster : null, step_delay, antimagic = FALSE)

/obj/item/rogueweapon/light_spear/astratan_spear_damage(turf/effect_layer, damage_mod)
	var/list/observed = list()
	for(var/mob/living/carbon/human/body in effect_layer)
		if(body.z121_combat_ai && z121_spear_wave)
			observed += body
			RegisterSignal(body, COMSIG_LIVING_ELECTROCUTE_ACT, PROC_REF(z121_spear_contact))
	// 原生结算后会 sleep 再删除长矛。本格的监听仅覆盖本次同步电击。
	if(length(observed))
		INVOKE_ASYNC(src, PROC_REF(z121_end_spear_watch), observed)
	if(z121_spear_pending > 0)
		z121_spear_pending--
		if(!z121_spear_pending)
			z121_spear_wave?.z121_finish_impact()
	return ..()

/obj/item/rogueweapon/light_spear/proc/z121_spear_contact(mob/living/body, shock_damage, atom/shock_source, conductivity, flags)
	SIGNAL_HANDLER
	if(shock_source == src && shock_damage * conductivity >= 1 && !HAS_TRAIT(body, TRAIT_SHOCKIMMUNE))
		body.z121_combat_ai?.confirmed_spell_contact(z121_spear_wave)

/obj/item/rogueweapon/light_spear/proc/z121_end_spear_watch(list/observed)
	sleep(0)
	for(var/mob/living/body as anything in observed)
		UnregisterSignal(body, COMSIG_LIVING_ELECTROCUTE_ACT)

// 几种法术共用渐显标记，只有这里的 custom_duration 同时也是原生结算回调的等待时间。
/datum/z121_spell_marks/proc/pillar(title, mob/living/caster, antimagic = TRUE)
	var/list/markers = created()
	if(!length(markers))
		return
	var/obj/effect/temp_visual/mark = markers[1]
	return z121_mark_spell_delay(markers, title, caster, mark.duration, antimagic = antimagic, guardable = TRUE)

/datum/action/cooldown/spell/greater_thunderstrike/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, aoe_range, /obj/effect/temp_visual/telegraph/pillar/fadein)
	. = ..()
	if(.)
		marks.pillar(name, owner)

/datum/action/cooldown/spell/fulmination/cast_thunderstrike(turf/centerpoint)
	var/datum/z121_spell_marks/marks = new(centerpoint, ts_radius, /obj/effect/temp_visual/telegraph/pillar/fadein)
	. = ..()
	marks.pillar("雷击", owner)

/datum/action/cooldown/spell/fulmination/cast_heavens_strike(turf/T)
	var/datum/z121_spell_marks/marks = new(T, 0, /obj/effect/temp_visual/telegraph/thunderstrike)
	. = ..()
	z121_queue_impact(T, z121_mark_spell_delay(marks.created(), "天罚", owner, hs_telegraph, guardable = TRUE))

/datum/action/cooldown/spell/fulmination/heavens_strike_damage(turf/T)
	var/datum/z121_fight_wave/wave = z121_serpent_cast ? null : z121_take_impact(T)
	var/list/watched = wave?.z121_watch_impact(T)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/arcyne_burst/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, blast_radius, /obj/effect/temp_visual/telegraph/pillar/fadein)
	. = ..()
	if(.)
		marks.pillar(name, owner)

/datum/action/cooldown/spell/projectile/fireball/barrage/fire_projectile(atom/target)
	if(z121_serpent_cast || !modes[current_mode]["ground"])
		return ..()
	var/datum/z121_spell_marks/marks = new(target, pillar_radius, /obj/effect/temp_visual/telegraph/pillar/fadein)
	. = ..()
	if(.)
		// 火柱、灾火、炎坠和爆裂还会生成不受反魔阻挡的地火。
		marks.pillar("烈焰之柱", owner, FALSE)

// 焚天灾火的吟唱可以中断。只以进入实际爆发回调为结算，标记自然淡出不代表命中。
/datum/action/cooldown/spell/projectile/pyroclasm/perform_chant(mob/living/carbon/human/caster, turf/epicenter, list/warnings)
	var/datum/z121_fight_wave/wave = z121_mark_spell_delay(warnings, name, caster, chant_time, antimagic = FALSE)
	z121_queue_impact(epicenter, wave)
	. = ..()
	if(wave && !wave.resolved)
		z121_take_impact(epicenter, wave)
		wave.z121_cancel_impact()

/datum/action/cooldown/spell/projectile/pyroclasm/erupt(mob/living/carbon/human/caster, turf/epicenter)
	var/datum/z121_fight_wave/wave = z121_take_impact(epicenter)
	var/list/watched = wave?.z121_watch_impact(epicenter, blast_radius)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/ultio/cast(atom/cast_on)
	if(z121_serpent_cast)
		return ..()
	var/datum/z121_spell_marks/marks = new(cast_on, 0, /obj/effect/temp_visual/telegraph/wall/fire/ultio)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, impact_delay, guardable = TRUE))

/datum/action/cooldown/spell/ultio/detonate(turf/target_turf, def_zone)
	var/datum/z121_fight_wave/wave = z121_serpent_cast ? null : z121_take_impact(target_turf)
	var/list/watched = wave?.z121_watch_impact(target_turf)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/z121/self/explosion/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, blast_radius, /obj/effect/temp_visual/telegraph/wall/fire)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, impact_delay, antimagic = FALSE, guardable = TRUE))

/datum/action/cooldown/spell/z121/self/explosion/fire_impact(turf/center)
	var/datum/z121_fight_wave/wave = z121_take_impact(center)
	var/list/watched = wave?.z121_watch_impact(center, blast_radius)
	. = ..()
	wave?.z121_finish_impact(watched)

// 下落阶段和地面标记沿用同一凭据。落石时间包含其自身的下落动画。
/datum/z121_spell_marks/proc/falling(datum/action/cooldown/spell/spell, delay, splash = 0)
	var/obj/effect/temp_visual/falling_boulder/rock = /obj/effect/temp_visual/falling_boulder
	return z121_mark_spell_delay(created(), spell.name, spell.owner, delay + initial(rock.duration), splash, antimagic = !istype(spell, /datum/action/cooldown/spell/fire_strike), guardable = !istype(spell, /datum/action/cooldown/spell/meteor_strike))

/datum/action/cooldown/spell/grenzel_meteor/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, blast_radius, /obj/effect/temp_visual/telegraph/meteor)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, marks.falling(src, impact_delay))

/datum/action/cooldown/spell/fire_strike/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, blast_radius, /obj/effect/temp_visual/telegraph/wall/fire)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, marks.falling(src, impact_delay))

/datum/action/cooldown/spell/menhir/do_drop(mob/living/carbon/human/H, turf/target)
	var/datum/z121_spell_marks/marks = new(target, 0, /obj/effect/temp_visual/telegraph/geomancy)
	. = ..()
	z121_queue_impact(target, marks.falling(src, drop_telegraph_time, 1))

// 陨星风暴只标记原生显示的七格宽区域，按第一枚可能落地的时刻撤离。
// 其后每块巨石只在真实出现后单独辨认，不查询随机落点或定时器队列。
/datum/action/cooldown/spell/meteor_strike/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 3, /obj/effect/temp_visual/telegraph/meteor)
	. = ..()
	if(.)
		var/obj/effect/temp_visual/telegraph/meteor/mark = /obj/effect/temp_visual/telegraph/meteor
		marks.falling(src, initial(mark.duration))

/obj/effect/temp_visual/falling_boulder/Initialize(mapload, datum/callback/impact_cb)
	. = ..()
	var/datum/action/cooldown/spell/spell = on_impact?.object
	if(istype(spell, /datum/action/cooldown/spell/meteor_strike))
		z121_recap_wave = new(spell.name, spell.owner, world.time, null, z121_impact_at)
		z121_recap_wave.z121_blocked_by_antimagic = TRUE
		// 整片陨星预告无法确定具体落点，只有看见单枚落石后才适合举架。
		z121_recap_wave.z121_guardable = TRUE
		z121_spell_kind = "连续"
	else if(istype(spell, /datum/action/cooldown/spell/grenzel_meteor) || istype(spell, /datum/action/cooldown/spell/fire_strike) || istype(spell, /datum/action/cooldown/spell/menhir))
		z121_recap_wave = spell.z121_take_impact(get_turf(src))
		if(z121_recap_wave)
			z121_recap_wave.expected_at = z121_impact_at
			z121_spell_kind = "延迟"

// 石冢只画中心格，落地还能波及周围一格。滚石则只会在向前滚动时逐格撞人。
/datum/action/cooldown/spell/tumult/cast_erupt(mob/living/carbon/human/H, atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 0, /obj/effect/temp_visual/telegraph/geomancy)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), "地动术·石冢", H, telegraph_delay, 1, exempts_caster = TRUE, guardable = TRUE))

/datum/action/cooldown/spell/tumult/erupt_strike(turf/T, mob/living/carbon/human/caster)
	var/datum/z121_fight_wave/wave = z121_take_impact(T)
	if(QDELETED(caster) || caster.stat == DEAD)
		wave?.z121_cancel_impact()
		return ..()
	var/list/watched = wave?.z121_watch_impact(T, 1)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/tumult
	var/list/z121_roll_marks

/datum/action/cooldown/spell/tumult/cast_charge(mob/living/carbon/human/H, atom/cast_on)
	if(rolling || !H || !cast_on)
		return ..()
	var/datum/z121_spell_marks/marks = new(H, min(max_tiles, get_dist(H, cast_on)), /obj/effect/temp_visual/telegraph/geomancy)
	// 原生在 do_ramstam 第一次 sleep 前绘制完全部标记，然后才逐格滚动。
	. = ..()
	if(!. || !rolling)
		return
	z121_roll_marks = list()
	for(var/obj/effect/temp_visual/mark as anything in marks.created())
		var/index = get_dist(marks.center, mark)
		if(index < 1)
			continue
		var/delay = telegraph_time + (index - 1) * roll_speed
		z121_roll_marks[mark.loc] = z121_mark_spell_delay(list(mark), "地动术·滚石", H, delay, ordinal = index, exempts_caster = TRUE, guardable = TRUE)

/datum/action/cooldown/spell/tumult/roll_hit(mob/living/carbon/human/H, mob/living/L, dir)
	var/datum/z121_fight_wave/wave = z121_roll_marks?[get_turf(L)]
	var/watching = wave?.watch_spell_hit(L)
	. = ..()
	if(watching)
		wave.UnregisterSignal(L, COMSIG_ATOM_WAS_ATTACKED)
	wave?.z121_finish_impact()

/datum/action/cooldown/spell/tumult/proc/z121_end_roll()
	for(var/turf/tile as anything in z121_roll_marks)
		var/datum/z121_fight_wave/wave = z121_roll_marks[tile]
		if(wave.expected_at >= world.time)
			wave.z121_cancel_impact()
	z121_roll_marks = null

/datum/action/cooldown/spell/tumult/roll_return(mob/living/carbon/human/H, obj/effect/ramstam_boulder/B, return_dir, tiles)
	z121_end_roll()
	return ..()

/datum/action/cooldown/spell/tumult/end_ramstam(mob/living/carbon/human/H, obj/effect/ramstam_boulder/B, restore_alpha)
	z121_end_roll()
	return ..()

// 剑刃风暴的中心连击与外圈群斩分别计时。只根据可见招式保守预留最长连段，
// 不读取施法者动量；实际最后一次回调到达时各自提前解除。
/datum/action/cooldown/spell/blade_storm
	var/list/z121_storms

/datum/z121_storm_sequence
	var/turf/center
	var/datum/z121_fight_wave/core
	var/datum/z121_fight_wave/ring
	var/total_cuts
	var/total_strikes
	var/next_cut = 1
	var/next_strike = 1

/datum/z121_storm_sequence/proc/cancel_sequence()
	SIGNAL_HANDLER
	core?.z121_cancel_impact()
	ring?.z121_cancel_impact()

/datum/action/cooldown/spell/blade_storm/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 1, /obj/effect/temp_visual/telegraph/blade_storm/fadein)
	. = ..()
	var/list/center = list()
	var/list/ring = list()
	for(var/obj/effect/temp_visual/mark as anything in marks.created())
		if(mark.loc == marks.center)
			center += mark
		else
			ring += mark
	if(length(center))
		var/datum/z121_storm_sequence/sequence = new
		sequence.center = marks.center
		sequence.core = z121_mark_spell_delay(center, "剑刃风暴·中心", owner, telegraph_delay, hits = personal_base_cuts + personal_bonus_cuts, interval = cut_delay, antimagic = FALSE, exempts_caster = TRUE, guardable = TRUE)
		sequence.ring = z121_mark_spell_delay(ring, "剑刃风暴·外圈", owner, telegraph_delay, hits = aoe_base_cuts + aoe_bonus_cuts, interval = cut_delay, antimagic = FALSE, exempts_caster = TRUE, guardable = TRUE)
		sequence.RegisterSignal(src, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/datum/z121_storm_sequence, cancel_sequence))
		LAZYADD(z121_storms, sequence)

/datum/action/cooldown/spell/blade_storm/execute_storm(mob/living/carbon/human/user, obj/item/weapon, turf/center, list/ring_turfs, aoe_cuts, aoe_dmg, p_cuts, p_dmg, def_zone)
	for(var/datum/z121_storm_sequence/sequence as anything in z121_storms)
		if(sequence.center != center || sequence.total_cuts)
			continue
		if(QDELETED(user) || user.stat == DEAD || !center || !arcyne_get_weapon(user))
			sequence.cancel_sequence()
			sequence.UnregisterSignal(src, COMSIG_PARENT_QDELETING)
			LAZYREMOVE(z121_storms, sequence)
			break
		sequence.total_cuts = aoe_cuts
		sequence.total_strikes = p_cuts
		break
	return ..()

/datum/action/cooldown/spell/blade_storm/proc/z121_storm_hit(turf/center, index, outer)
	for(var/datum/z121_storm_sequence/sequence as anything in z121_storms)
		if(sequence.center != center || !sequence.total_cuts)
			continue
		if((outer ? sequence.next_cut : sequence.next_strike) != index)
			continue
		if(outer)
			sequence.next_cut++
		else
			sequence.next_strike++
		if(sequence.next_cut > sequence.total_cuts && sequence.next_strike > sequence.total_strikes)
			sequence.UnregisterSignal(src, COMSIG_PARENT_QDELETING)
			LAZYREMOVE(z121_storms, sequence)
		return sequence

/datum/action/cooldown/spell/blade_storm/do_storm_cut(mob/living/carbon/human/user, obj/item/weapon, turf/center, list/ring_turfs, cut_num, def_zone, aoe_dmg)
	var/datum/z121_storm_sequence/sequence = z121_storm_hit(center, cut_num, TRUE)
	var/datum/z121_fight_wave/wave = sequence?.ring
	if(QDELETED(user) || user.stat == DEAD)
		wave?.z121_cancel_impact()
		return ..()
	var/list/watched
	for(var/turf/tile as anything in ring_turfs)
		for(var/mob/living/carbon/human/body in tile)
			if(wave?.watch_spell_hit(body))
				LAZYADD(watched, body)
	. = ..()
	wave?.z121_finish_impact(watched, cut_num == sequence.total_cuts)

/datum/action/cooldown/spell/blade_storm/do_personal_strike(mob/living/carbon/human/user, obj/item/weapon, turf/center, strike_num, def_zone, p_dmg)
	var/datum/z121_storm_sequence/sequence = z121_storm_hit(center, strike_num, FALSE)
	var/datum/z121_fight_wave/wave = sequence?.core
	if(QDELETED(user) || user.stat == DEAD || !center)
		wave?.z121_cancel_impact()
		return ..()
	var/list/watched = wave?.z121_watch_impact(center)
	. = ..()
	wave?.z121_finish_impact(watched, strike_num == sequence.total_strikes)
