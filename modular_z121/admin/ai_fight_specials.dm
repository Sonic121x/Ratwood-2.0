/datum/z121_ai_fight
	var/datum/z121_intent_recap/ring_cast_results = new
	var/datum/z121_intent_recap/parry_art_results = new
	var/pending_art_reason
	var/list/art_reasons = list()
	var/list/ring_wave_results = list()

/datum/z121_fight_wave
	var/ring_hit = FALSE
	var/ring_damage = FALSE
	var/ring_wear = FALSE

// 一次环扫的第三波对胸部有两笔独立判甲。实际伤害与耗甲各按波计一次，另记结算笔数。
/datum/z121_ai_fight/proc/note_art_impact(datum/z121_melee_attempt/impact)
	var/datum/z121_fight_wave/wave = started_special?.z121_resolving_wave
	if(!wave || !istype(started_special, /datum/special_intent/greatsword_swing) || wave.pilot?.resolve() != src || wave.pilot_vision_revision != vision_revision || wave.cast_at != impact.started_at || impact.recorded_enemy?.resolve() != enemy)
		return
	var/label = "环扫第[wave.ordinal]波"
	var/list/row = dummy_record?.cast_event
	if(!wave.ring_hit)
		wave.ring_hit = TRUE
		ring_wave_results["[label]命中"]++
	if(!wave.ring_damage && !isnull(impact.damage_confirmed_at))
		wave.ring_damage = TRUE
		ring_wave_results["[label]实伤"]++
	if(!wave.ring_wear && (impact.damaged_armor || impact.broken_coverage))
		wave.ring_wear = TRUE
		ring_wave_results["[label]耗甲"]++
	if(row)
		row["[label]结算笔数"]++
		row["[label]实伤"] = wave.ring_damage ? "已确认" : "未确认"
		row["[label]耗甲"] = wave.ring_wear ? "已确认" : "未确认"

// 只给实际提交的战技挂接原有命中及实伤回执，不在反击补步、佯攻后招或落点预选时记账。
/datum/z121_ai_fight/proc/note_art_choice(datum/special_intent/special, list/plan)
	if(special_wait_reselect || waited_cast)
		bind_waited_special(special)
	var/list/row = dummy_record?.cast_event
	if(plan["break_parry"])
		cast_context += parry_art_results
	if(istype(special, /datum/special_intent/greatsword_swing))
		cast_context += ring_cast_results
		if(row)
			for(var/wave in 1 to 3)
				row["预计第[wave]波覆盖率（%）"] = round(100 * plan["ring_wave_[wave]"], 0.1)
			row["预计有效耗甲"] = round(plan["expected_wear"] || 0, 0.1)
			row["预计自身定身秒数"] = special.z121_movement_lock() / (1 SECONDS)
			row["预计自身易伤秒数"] = special.z121_vulnerability() / (1 SECONDS)
			row["第三波追加预计耗甲"] = round(plan["ring_extra_wear"] || 0, 0.1)
	if(plan["shin_chase"])
		pending_art_reason = "限制后撤并衔接追击"
	else if(plan["area_value"])
		pending_art_reason = "覆盖多名敌人"
	else if(plan["break_parry"])
		pending_art_reason = plan["pressure_wear"] ? "绕过招架磨甲" : "绕过招架衔接控制"
	else if(plan["control_followup"])
		pending_art_reason = plan["follow_wear_only"] ? "控制后磨甲" : "控制后追击"
	else if(plan["pressure_wear"])
		pending_art_reason = "预计有效磨甲"
	else if(plan["stationary_special"])
		pending_art_reason = "压制站桩"
	else
		pending_art_reason = "比较覆盖与收招代价后出手"
	if(row)
		row["战技取舍"] = pending_art_reason
		row["战技净评分"] = round(plan["score"] || 0, 0.01)

/datum/z121_ai_fight/proc/art_choice_metrics()
	return list(
		"后招仅磨甲而保留盾护" = recap_special_skips["后招仅磨甲，保留盾护"] || 0,
		"持续受伤优先盾护" = recap_shield_choices["持续受伤，优先盾护"] || 0,
		"盾护发动" = recap_shield_started,
		"盾护拦截" = recap_shield_blocks,
		"盾护反击实伤" = shield_replies.damaging_hits,
		"胫部突刺命中" = recap_shin_hits,
		"胫部突刺后确认易伤" = recap_shin_controls,
		"战技破招架出手" = parry_art_results.attempts,
		"战技破招架命中" = parry_art_results.results["hit"] || 0,
		"战技破招架实伤" = parry_art_results.damaging_hits,
		"巨剑环扫出手" = ring_cast_results.attempts,
		"巨剑环扫命中" = ring_cast_results.results["hit"] || 0,
		"巨剑环扫实伤" = ring_cast_results.damaging_hits,
		"巨剑环扫各波" = ring_wave_results.Copy(),
		"施放依据" = art_reasons.Copy(),
		"护位依据" = recap_shield_choices.Copy(),
		"未用护位" = recap_shield_declines.Copy(),
	)

// 估计目标在本波预警期间变向的余地。连续脚步用于预测落点，周围可走格用于估计该预测有多可靠。
/datum/z121_ai_fight/proc/wave_coverage(turf/predicted, list/tiles, impact, list/escape_exits, list/visible, stationary_discount = 0, turf/caster, mob/living/subject = enemy)
	if(!(subject.mobility_flags & MOBILITY_MOVE) || impact < world.tick_lag)
		return 1
	var/list/exits = escape_exits[predicted]
	if(!exits)
		exits = list()
		for(var/direction in GLOB.alldirs)
			var/turf/step = get_step(predicted, direction)
			if(!step || (caster && step == caster && fighter.density))
				continue
			if(!step.alpha || step.invisibility > fighter.see_invisible || !chase_tile_visible(step, visible))
				exits[step] = FALSE // 未见地格按可能脱离处理，不探查障碍。
			else if(predicted.z121_walk_edge(subject, step, vacating = caster ? fighter : null))
				exits[step] = TRUE
		escape_exits[predicted] = exits
	var/covered = 0
	for(var/turf/step as anything in exits)
		if(exits[step] && (step in tiles))
			covered++
	// 目标也可能维持原脚步。预警越短，改变走向的机会越少；窄门和墙角则只计实际出口。
	var/step_interval = subject == enemy && observed_step_interval ? observed_step_interval : SSfastprocess.wait
	var/time_to_react = clamp(impact / max(world.tick_lag, step_interval), 0, 1)
	// 站桩只减轻临时变向的折价，不把静止当成定身。未观察到的出口仍按可能逃出处理。
	return 1 - 0.85 * time_to_react * (1 - stationary_discount) * (length(exits) - covered) / (1 + length(exits))

// 次要目标没有主目标的脚步、破绽或站桩证据。只估计当前可见落点及出口，不预支下一波定身。
/datum/z121_ai_fight/proc/score_area_wave(list/weights, list/others, list/tiles, datum/special_intent/special, obj/item/weapon, wave_number, time_to_hit, list/visible)
	var/reference = max(1, weapon ? weapon.force_dynamic : fighter.get_punch_dmg())
	var/static/list/control_types = typecacheof(list(
		/datum/special_intent/axe_swing, /datum/special_intent/shin_swipe, /datum/special_intent/whip_coil,
		/datum/special_intent/ground_smash, /datum/special_intent/martyr_dendor_vine_reap, /datum/special_intent/quarterstaff_sweep,
	))
	var/controls = is_type_in_typecache(special, control_types)
	var/humans_only = istype(special, /datum/special_intent/madman_delusion) || istype(special, /datum/special_intent/scythe_cone)
	var/ring = istype(special, /datum/special_intent/greatflail_swing) || istype(special, /datum/special_intent/greatsword_swing)
	var/flail = istype(special, /datum/special_intent/flail_sweep)
	for(var/mob/living/other as anything in others)
		if(humans_only && !ishuman(other))
			continue
		var/power = special.z121_wave_power(fighter, other, weapon, wave_number, time_to_hit)
		if(istype(special, /datum/special_intent/greatsword_swing) && wave_number == 3 && ishuman(other))
			var/datum/special_intent/greatsword_swing/swing = special
			power += swing.z121_extra_power(fighter, other)
		if(spell_direct_protected(other))
			power = 0
		var/control = 0
		if(other.mobility_flags & MOBILITY_MOVE)
			if(controls)
				control = 0.5
			else if(ring || (flail && (other.mobility_flags & MOBILITY_STAND)))
				control = 0.25
		if(power <= 0 && !control)
			continue
		var/coverage = wave_coverage(other.loc, tiles, time_to_hit, list(), visible, subject = other)
		var/bonus = 0.45 * coverage * min(1, power / reference + control)
		weights[other] = max(weights[other], bonus)

// 固定部位的范围攻击复用普攻的可见装备、层数及额定突破成本。不能把被挡下的名义威力算成耗甲。
/datum/z121_ai_fight/proc/special_wear_share(datum/special_intent/special, list/aim, impact)
	if(aim?["zone"])
		return aim["wear_value"] || 0
	// 腿部战技在两侧随机结算。按原生两侧实际折价的威力比还原一击，不能把两条腿算成两击。
	if(istype(special, /datum/special_intent/axe_swing) || istype(special, /datum/special_intent/shin_swipe) || istype(special, /datum/special_intent/whip_coil))
		var/foot = istype(special, /datum/special_intent/whip_coil)
		var/type_key = istype(special, /datum/special_intent/shin_swipe) ? "stab" : "slash"
		var/left = foot ? BODY_ZONE_PRECISE_L_FOOT : BODY_ZONE_L_LEG
		var/right = foot ? BODY_ZONE_PRECISE_R_FOOT : BODY_ZONE_R_LEG
		var/left_weight = special.z121_fixed_power(fighter, enemy, 1, left, type_key)
		var/right_weight = special.z121_fixed_power(fighter, enemy, 1, right, type_key)
		return (left_weight * fixed_wear_share(type_key, left) + right_weight * fixed_wear_share(type_key, right)) / (left_weight + right_weight)
	var/damage_type = "blunt"
	var/zone = BODY_ZONE_CHEST
	if(istype(special, /datum/special_intent/greatsword_swing))
		damage_type = "slash"
	else if(istype(special, /datum/special_intent/upper_cut) || istype(special, /datum/special_intent/arcyne_descent))
		if(observed_opening_covers(impact))
			zone = BODY_ZONE_HEAD
	else if(!istype(special, /datum/special_intent/greatflail_swing) && !istype(special, /datum/special_intent/ground_smash) && !istype(special, /datum/special_intent/flail_sweep))
		return 0
	return fixed_wear_share(damage_type, zone)

/datum/z121_ai_fight/proc/fixed_wear_share(damage_type, zone)
	var/list/cache = turn_ratings()
	var/list/ratings = cache[damage_type]
	if(!ratings)
		ratings = zone_armor_ratings(damage_type, cache, damage_type, FALSE)
		cache[damage_type] = ratings
	var/list/barriers = cache["barriers_[damage_type]"]
	var/list/loss = cache["loss_[damage_type]"]
	if(!length(barriers[zone]))
		return 0
	// 固定部位的 z121_fixed_power 已按护甲等级折价，先还原原生威力，再按实际防护层计算。
	return (1 + 2 * ratings[zone]) * loss[zone] * min(1, breakthrough_weight(barriers[zone], PEN_NONE, recent_layer_wear(cache), can_profile_npc()))

// 巨型链枷单人命中只减速并推一格。已见墙体挡住击退时仍可能吃到下一波内圈，未知落点不预支后续命中。
/datum/z121_ai_fight/proc/predict_flail_landing(turf/caster, turf/target, list/visible)
	var/turf/step = get_step(target, get_dir(caster, target))
	if(!step || !step.alpha || step.invisibility > fighter.see_invisible || !chase_tile_visible(step, visible))
		return
	if(!target.z121_walk_edge(enemy, step, vacating = fighter))
		return target
	return step

// 这是与一次普通武器攻击比较的收益估值。只读实际装备数据，不运行战技或预支其命中效果。
/datum/special_intent/proc/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return max(1, weapon ? weapon.force_dynamic : user.get_punch_dmg())

// 固定打击部位的战技没有普攻的选区评分。护甲挡住本体伤害时，按普攻同样的比例保留损耗护甲的价值。
/datum/special_intent/proc/z121_fixed_power(mob/living/user, mob/living/carbon/human/target, power, zone, damage_type)
	var/datum/z121_ai_fight/session = user.z121_combat_ai
	// 额外目标已在同一轮 special_tile_safe 检查过可见性和资格，不在计算左右腿时重复扫描视野。
	if(!session || (session.enemy != target && !session.foe_entry(target)))
		return power
	return power / (1 + 2 * session.armor_rating(target, zone, damage_type))

// 原生固定部位战技大多按零穿甲结算。磨损护甲有普通进攻价值，但不因此放弃防守。
/datum/z121_ai_fight/proc/counter_special_blocked(datum/special_intent/special, impact, list/aim, obj/item/weapon, feint_setup = FALSE)
	if(!ishuman(enemy))
		return FALSE
	// iparent 到 deploy 时才赋值。预选时按候选手里的武器判断能否走通用伤害结算。
	if(!istype(weapon, /obj/item/rogueweapon))
		return TRUE
	if(istype(special, /datum/special_intent/piercing_lunge) || istype(special, /datum/special_intent/drakkyrmaw_bite))
		return !(enemy.mobility_flags & MOBILITY_STAND)
	if(istype(special, /datum/special_intent/upper_cut) || istype(special, /datum/special_intent/arcyne_descent))
		if(feint_setup || observed_opening_covers(impact))
			return armor_rating(enemy, BODY_ZONE_HEAD, "blunt") > 0
	if(aim?["zone"])
		return aim["armor_stops"]
	var/dull = weapon.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD
	if((construct_policy || can_profile_npc()) && (istype(special, /datum/special_intent/madman_delusion) || istype(special, /datum/special_intent/scythe_cone)))
		var/zone = istype(special, /datum/special_intent/madman_delusion) ? BODY_ZONE_HEAD : BODY_ZONE_CHEST
		return dull || armor_rating(enemy, zone, "slash") > 0
	if(istype(special, /datum/special_intent/shin_swipe) || istype(special, /datum/special_intent/axe_swing))
		var/damage_type = istype(special, /datum/special_intent/shin_swipe) ? "stab" : "slash"
		return dull || (armor_rating(enemy, BODY_ZONE_L_LEG, damage_type) && armor_rating(enemy, BODY_ZONE_R_LEG, damage_type))
	if(istype(special, /datum/special_intent/whip_coil))
		return dull || (armor_rating(enemy, BODY_ZONE_PRECISE_L_FOOT, "slash") && armor_rating(enemy, BODY_ZONE_PRECISE_R_FOOT, "slash"))
	if(istype(special, /datum/special_intent/greatsword_swing) || istype(special, /datum/special_intent/martyr_dendor_vine_reap) || istype(special, /datum/special_intent/graggar_break_the_ranks))
		return !(enemy.mobility_flags & MOBILITY_STAND) || dull || armor_rating(enemy, BODY_ZONE_CHEST, "slash") > 0
	if(istype(special, /datum/special_intent/martyr_volcano_slam) || istype(special, /datum/special_intent/martyr_blazing_sweep) || istype(special, /datum/special_intent/martyr_blazing_sweep_sword) || istype(special, /datum/special_intent/martyr_blazing_trident))
		return !(enemy.mobility_flags & MOBILITY_STAND) || armor_rating(enemy, BODY_ZONE_CHEST, "fire") > 0
	return armor_rating(enemy, BODY_ZONE_CHEST, "blunt") > 0

// 只对本波可穿透的固定落点计种族收益。自选部位已走瞄准评分，控制和后招在外层另计。
/datum/z121_ai_fight/proc/fixed_species_weight(datum/special_intent/special, obj/item/weapon, impact, feint_setup, list/choice, power)
	var/datum/z121_npc_matchup/npc = npc_matchup(turn_ratings())
	if(npc && isanimal(enemy))
		var/ward = construct_policy == /mob/living/simple_animal/hostile/boss/lich
		var/weight = npc.animal_factor(weapon, weapon?.force_dynamic, ward)
		if(ward || !weight)
			choice["npc_capped"] = TRUE
			choice["npc_ward"] = !!ward
		return weight
	// 对简单生物，通用战技直接走 target.attacked_by，只有武器来源确认为银器才额外消耗壁垒。
	if(construct_policy == /mob/living/simple_animal/hostile/boss/lich)
		return species_attack_factor(weapon, null, null)
	if((!construct_policy && !npc) || !ishuman(enemy) || !istype(weapon, /obj/item/rogueweapon))
		return 1
	var/zone
	if(istype(special, /datum/special_intent/upper_cut) || istype(special, /datum/special_intent/arcyne_descent))
		if(special.z121_finisher_open(fighter, enemy, impact, feint_setup))
			zone = BODY_ZONE_HEAD
		else if(istype(special, /datum/special_intent/upper_cut))
			zone = BODY_ZONE_CHEST
	else if(istype(special, /datum/special_intent/madman_delusion))
		zone = BODY_ZONE_HEAD
	else if(istype(special, /datum/special_intent/shin_swipe) || istype(special, /datum/special_intent/axe_swing) || istype(special, /datum/special_intent/whip_coil))
		choice["fixed_non_head"] = TRUE
		// 原生随机左右各半。以 z121_fixed_power 的原始贡献加权，护甲挡住的一侧只保留磨甲收益。
		if(weapon.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
			return 1
		var/foot = istype(special, /datum/special_intent/whip_coil)
		var/damage_type = istype(special, /datum/special_intent/shin_swipe) ? "stab" : "slash"
		var/left = foot ? BODY_ZONE_PRECISE_L_FOOT : BODY_ZONE_L_LEG
		var/right = foot ? BODY_ZONE_PRECISE_R_FOOT : BODY_ZONE_R_LEG
		var/left_share = special.z121_fixed_power(fighter, enemy, 1, left, damage_type)
		var/right_share = special.z121_fixed_power(fighter, enemy, 1, right, damage_type)
		if(npc)
			var/left_direct = left_share == 1 ? npc.direct_weight(left, BRUTE, power) : 0
			var/right_direct = right_share == 1 ? npc.direct_weight(right, BRUTE, power) : 0
			if(!left_direct && !right_direct)
				choice["npc_capped"] = TRUE
			return ((left_share == 1 ? left_direct : left_share) + (right_share == 1 ? right_direct : right_share)) / (left_share + right_share)
		var/left_value = left_share == 1 ? species_attack_factor(weapon, null, left, can_cut = FALSE, special = TRUE) : left_share
		var/right_value = right_share == 1 ? species_attack_factor(weapon, null, right, can_cut = FALSE, special = TRUE) : right_share
		return (left_value + right_value) / (left_share + right_share)
	else
		var/static/list/chest_specials = typecacheof(list(
			/datum/special_intent/piercing_lunge, /datum/special_intent/ground_smash, /datum/special_intent/flail_sweep,
			/datum/special_intent/greatsword_swing, /datum/special_intent/greatflail_swing, /datum/special_intent/polearm_backstep,
			/datum/special_intent/martyr_volcano_slam, /datum/special_intent/martyr_blazing_sweep,
			/datum/special_intent/martyr_blazing_sweep_sword, /datum/special_intent/martyr_blazing_trident,
			/datum/special_intent/martyr_dendor_vine_reap, /datum/special_intent/graggar_break_the_ranks, /datum/special_intent/scythe_cone,
		))
		if(is_type_in_typecache(special, chest_specials))
			zone = BODY_ZONE_CHEST
	if(!zone)
		return 1
	choice["fixed_zone"] = zone
	if(counter_special_blocked(special, impact, null, weapon, feint_setup))
		return 1
	var/static/list/blunt_specials = typecacheof(list(
		/datum/special_intent/upper_cut, /datum/special_intent/arcyne_descent, /datum/special_intent/ground_smash,
		/datum/special_intent/flail_sweep, /datum/special_intent/greatflail_swing, /datum/special_intent/polearm_backstep,
	))
	// 战技直接结算伤害，无法复用普攻击中后的断肢流程。破甲突刺全穿透也不代表可以越甲重创。
	var/blade = is_type_in_typecache(special, blunt_specials) ? BCLASS_BLUNT : null
	var/crit = !istype(special, /datum/special_intent/piercing_lunge) || !armor_rating(enemy, zone, "stab")
	if(npc)
		var/fire = istype(special, /datum/special_intent/martyr_volcano_slam) || istype(special, /datum/special_intent/martyr_blazing_sweep) || istype(special, /datum/special_intent/martyr_blazing_sweep_sword) || istype(special, /datum/special_intent/martyr_blazing_trident)
		var/direct = npc.direct_weight(zone, fire ? BURN : BRUTE, power)
		var/ward_gain = npc.ward_weight(fire ? BURN : BRUTE, power)
		if(!direct)
			choice["npc_capped"] = TRUE
			if(ward_gain)
				choice["npc_ward"] = TRUE
		var/extra = npc.secondary_value(zone, blade, power, 1, weapon, null, TRUE, FALSE)
		if(extra > direct * 0.25)
			choice["npc_effect"] = TRUE
		return direct + extra + ward_gain
	return species_attack_factor(weapon, blade, zone, crit, FALSE, TRUE)

/datum/special_intent/side_sweep/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	return ishuman(target) ? weapon.force * max(user.STASTR, user.STASPD, user.STAPER) / 10 : ..()

/datum/special_intent/proc/z121_lunge_power(mob/living/user, obj/item/weapon)
	return weapon.force_dynamic * max(1 + ((user.STASPD - 10) + (user.STAPER - 10)) / 10, 0.1)

/datum/special_intent/shin_swipe/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	if(!ishuman(target))
		return ..()
	// 原生随机命中一条腿，预选取两侧护甲下的平均值。
	var/power = z121_lunge_power(user, weapon)
	return (z121_fixed_power(user, target, power, BODY_ZONE_L_LEG, "stab") + z121_fixed_power(user, target, power, BODY_ZONE_R_LEG, "stab")) / 2

/datum/special_intent/piercing_lunge/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 人形原生 full_pen 忽略胸甲；非人形走 attacked_by，仅按本身武器威力估算。
	if(!ishuman(target))
		return ..()
	return z121_lunge_power(user, weapon)

// 留耐时只有一次预计恢复，战技和每一击都须能从这笔余额中支付，过热分别向上取整。
/datum/z121_ai_fight/proc/can_fund_followup(cost, cost_each, hits, reserve, preview_balance)
	if(isnull(preview_balance))
		return can_spend_stamina(cost + hits * cost_each, reserve)
	return preview_balance - estimated_stamina_cost(cost) - hits * cost_each >= reserve

// 控制效果与护甲伤害独立。只估计本手能安全接上的普通攻击，不递归预选战技。
/datum/z121_ai_fight/proc/control_followup_value(datum/special_intent/special, obj/item/weapon, turf/origin, list/expected, cost, reserve, impact, ready_after, stationary, list/choice, preview_balance)
	var/turf/target = expected[1]
	if(!weapon || !ishuman(enemy) || !target || !origin || enemy_attack_pending() || stable_target_time() > impact)
		return 0
	var/coil = istype(special, /datum/special_intent/whip_coil)
	var/shin = istype(special, /datum/special_intent/shin_swipe)
	var/datum/special_intent/axe_swing/axe = special
	var/sweeping = istype(axe)
	var/window = 2.5 SECONDS
	var/control = 0
	var/has_opening = FALSE
	if(coil)
		var/datum/special_intent/whip_coil/snare = special
		if(!(enemy.mobility_flags & MOBILITY_MOVE))
			return 0
		window = snare.immob_dur
	else if(sweeping)
		// 横扫按命中波次计算定身和暴露，不能把已经受控的目标再算一次破防。
		if(!(enemy.mobility_flags & MOBILITY_MOVE) || pursuit_marker(/datum/status_effect/debuff/exposed))
			return 0
		window = min(axe.immob_dur, axe.exposed_dur)
	else if(shin)
		// 胫部突刺的减速和易伤独立于腿甲判定。已有破绽时仅为阻止后撤考虑重复施放。
		window = 3 SECONDS
		has_opening = pursuit_marker(/datum/status_effect/debuff/vulnerable) || pursuit_marker(/datum/status_effect/debuff/exposed)
		var/retreating = retreating_enemy()
		if((enemy.mobility_flags & MOBILITY_MOVE) && !hobble_confirmed() && !shin_hobble?.resolve())
			control = weapon.force_dynamic * (retreating ? 0.45 : 0.1)
		if(has_opening && (!control || !retreating))
			return 0
	else
		// 撼地重击只会把目标抛向垂直于来向的两侧。越容易被抛出近战范围，后招折价越大。
		var/datum/status_effect/balance = enemy.has_status_effect(STATUS_EFFECT_OFFBALANCED)
		var/atom/marker = balance?.mob_effect
		var/topple = marker?.alpha && marker.invisibility <= fighter.see_invisible && (marker in enemy.vis_contents)
		control = weapon.force_dynamic * (topple ? 0.6 : 0.25)
	var/swapping = weapon != fighter.get_active_held_item()
	var/list/intents = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/best = 0
	var/list/ratings = turn_ratings()
	for(var/datum/intent/follow as anything in intents)
		if(protected_swing(follow) || !usable_attack_intent(follow, weapon, swapping, FALSE))
			continue
		var/delay = max(world.tick_lag, ready_after - impact)
		if(dummy_level)
			// 进阶不会在战技后立即出手，后招也必须赶在原生控制结束前。
			delay = max(delay, choice["start_delay"] + dummy_level.attack_interval - impact)
		var/turf/from = origin
		var/swing_delay = attack_windup(follow)
		if(shin || sweeping)
			// 横扫在命中格定身，胫部突刺只有减速，后者还要核对下次合法出手时的落点。
			if((swing_delay && !(stationary && sweeping && !follow.get_chargetime())) || !covers_followup(origin, expected, follow))
				continue
			if(shin && strike_coverage(follow, impact + delay, position = origin) != 1)
				continue
			var/follow_at = impact + delay + swing_delay
			var/datum/intent/paired = planned_paired_intent(weapon, swapping, follow_at)
			if(paired && !pair_fits(follow, paired, swapping, follow_at, position = origin))
				continue
		else if(!counter_lane_clear(origin, target, list(follow)))
			if(!can_walk_for_combat() || fighter.pulledby || fighter.pulling || get_dist(origin, target) > follow.reach + 1)
				continue
			var/step_delay = INFINITY
			for(var/direction in GLOB.cardinals)
				var/turf/step = get_step(origin, direction)
				if(!clear_chase_step(origin, step, turn_view()) || !counter_lane_clear(step, target, list(follow)))
					continue
				var/interval = evasion_step_interval(origin, direction)
				if(interval < step_delay)
					from = step
					step_delay = interval
			if(step_delay == INFINITY)
				continue
			delay = max(delay, movement_ready_at() - world.time - impact) + step_delay
		var/first = delay + swing_delay
		var/cost_each = next_attack_cost(follow, weapon, swapping, /datum/rmb_intent/feint, impact + first, per_payment = !isnull(preview_balance))
		if(first + world.tick_lag > window || !can_fund_followup(cost, cost_each, 1, reserve, preview_balance))
			continue
		var/list/aim = list()
		var/weight = best_aim_weight(follow, ratings, follow.penfactor, first, 0, aim, mode = /datum/rmb_intent/feint, feint_setup = sweeping, distance = get_dist(from, target))
		if(weight <= 0 || ((shin || sweeping) && aim["armor_stops"] && !aim["wear"]))
			continue
		if(shin || sweeping)
			// 横扫命中后有定身窗口。第二次出手仍须付得起且赶得上，不能重复计算首次破防。
			var/follow_power = strike_power(follow, /datum/rmb_intent/feint) * weight
			var/confidence = has_opening ? 0.2 : 0.65
			// 易伤不等于暴露。纯磨甲不预支穿透收益，优先保留已确认损耗的同一件防具。
			if(shin && aim["armor_stops"])
				confidence *= aim["focus"] ? 0.75 : 0.35
			if(sweeping && can_pressure_parry())
				confidence = 1
			if(stationary && sweeping && !planned_paired_intent(weapon, swapping, impact + first))
				var/repeat_after = max(estimate_action_cooldown(follow.clickcd), swing_delay, dummy_level?.attack_interval || 0)
				if(first + repeat_after + world.tick_lag <= window && can_fund_followup(cost, cost_each, 2, reserve, preview_balance))
					follow_power *= 1.35
			var/follow_score = follow_power * confidence / (1 + first / CLICK_CD_MELEE)
			if(follow_score > best)
				best = follow_score
				choice["follow_wear_only"] = aim["armor_stops"]
				choice["follow_focus"] = aim["focus"]
			continue
		var/cycle = max(world.tick_lag, dummy_level?.attack_interval || 0, swing_delay + max(0, estimate_action_cooldown(follow.clickcd) - (has_swing_delay(follow) ? follow.swingdelay : 0)))
		var/hits = 1
		while(coil && hits < 3 && first + hits * cycle + world.tick_lag <= window && can_fund_followup(cost, cost_each, hits + 1, reserve, preview_balance))
			hits++
		// 缠足前两秒另有易伤。后续每击都需再选招，不能预支整套攻击的实伤。
		var/value = strike_power(follow, /datum/rmb_intent/feint) * weight * (1 + (hits - 1) * 0.5)
		if(coil)
			value *= first < 2 SECONDS ? 0.75 : 0.5
		else
			value *= smash_followup_coverage(from, target, follow)
		var/next_score = value / (1 + delay / CLICK_CD_MELEE)
		if(next_score > best)
			best = next_score
			choice["follow_wear_only"] = aim["armor_stops"]
			choice["follow_focus"] = aim["focus"]
	return best > 0 ? best + control : 0

/datum/z121_ai_fight/proc/smash_followup_coverage(turf/from, turf/target, datum/intent/follow)
	var/covered = 0
	var/axis = get_dir(target, from)
	for(var/angle in list(-90, 90))
		var/turf/landing = target
		for(var/i in 1 to 3)
			var/turf/next = get_step(landing, turn(axis, angle))
			if(!next || !chase_tile_visible(next, turn_view()))
				break
			if(landing.z121_walk_edge(enemy, next))
				landing = next
			if(counter_lane_clear(from, landing, list(follow)))
				covered++
	// 即使抛出射程，减速期间仍可能重新贴近。
	return 0.15 + 0.6 * covered / 6

/datum/special_intent/ground_smash/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return ishuman(target) ? z121_fixed_power(user, target, dam, BODY_ZONE_CHEST, "blunt") : ..()

/datum/special_intent/flail_sweep/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 每人先按单人伤害估算，额外受击人数在范围评分中折算，不预支原生 victim_count。
	return ishuman(target) ? z121_fixed_power(user, target, dam, BODY_ZONE_CHEST, "blunt") : ..()

/datum/special_intent/whip_coil/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!ishuman(target))
		return ..()
	return (z121_fixed_power(user, target, dam, BODY_ZONE_PRECISE_L_FOOT, "slash") + z121_fixed_power(user, target, dam, BODY_ZONE_PRECISE_R_FOOT, "slash")) / 2

// 仅在佯攻后招预选时假定成功；真正出手前要重新看目标仍显示的破绽能否持续到落点。
/datum/special_intent/proc/z121_finisher_open(mob/living/user, mob/living/target, time_to_hit, feint_setup = FALSE)
	if(feint_setup)
		return TRUE
	var/datum/z121_ai_fight/session = user?.z121_combat_ai
	return session && session.enemy == target && session.observed_opening_covers(isnull(time_to_hit) ? delay : time_to_hit)

/datum/special_intent/upper_cut/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	var/opened = z121_finisher_open(user, target, time_to_hit, feint_setup)
	// 空手上挑的原生通用武器伤害直接返回，只估计击退和趁破绽击倒的收益。
	if(!weapon || !ishuman(target))
		return ..() * (opened ? 2 : 1)
	return z121_fixed_power(user, target, opened ? 200 : initial(dam), opened ? BODY_ZONE_HEAD : BODY_ZONE_CHEST, "blunt")

/datum/special_intent/arcyne_descent/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!ishuman(target))
		return ..()
	// 无破绽时沿用瞄准评分；有破绽时原生先消耗效果，改为固定击头。
	if(z121_finisher_open(user, target, time_to_hit, feint_setup))
		return z121_fixed_power(user, target, 200, BODY_ZONE_HEAD, "blunt")
	return initial(dam)

/datum/special_intent/axe_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	if(!ishuman(target))
		return ..()
	var/power = weapon.force_dynamic * user.STASTR / 10 + 50
	return (z121_fixed_power(user, target, power, BODY_ZONE_L_LEG, "slash") + z121_fixed_power(user, target, power, BODY_ZONE_R_LEG, "slash")) / 2

/datum/special_intent/proc/z121_ring_power(mob/living/user, mob/living/target, damage, weapon_power, wave_number, damage_type)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 第三波另有一次不穿甲的攻击，非人形会再次进入 attacked_by。
	if(!ishuman(target))
		return weapon_power * (wave_number == 3 ? 2 : 1)
	var/multiplier = 1 + 0.5 * clamp(wave_number - 1, 0, 2)
	if(wave_number == 3 && !istype(src, /datum/special_intent/greatsword_swing))
		multiplier += 0.8
	return z121_fixed_power(user, target, damage * multiplier, BODY_ZONE_CHEST, damage_type)

// 第三波追加独立结算 PEN_NONE。无甲时仍可伤及目标，不推测首笔已经击碎防具。
/datum/special_intent/greatsword_swing/proc/z121_extra_power(mob/living/user, mob/living/carbon/human/target)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	return z121_fixed_power(user, target, dam * 0.8, BODY_ZONE_CHEST, "slash")

/datum/special_intent/greatsword_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return z121_ring_power(user, target, dam, ..(), wave_number, "slash")

/datum/special_intent/greatflail_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return z121_ring_power(user, target, dam, ..(), wave_number, "blunt")

// 三种限制从起手时并行生效。估计总时长取最长一项，判断何时可移动时仅把定身计入移动限制。
/datum/special_intent/proc/z121_self_commit()
	return max(z121_movement_lock(), z121_vulnerability(), z121_click_lock())

/datum/special_intent/proc/z121_movement_lock()
	return 0

/datum/special_intent/proc/z121_vulnerability()
	return 0

// clickcd 调用 changeNext_move。这里返回原生基础时长，角色的共享冷却修正留给选招时估算。
/datum/special_intent/proc/z121_click_lock()
	return 0

/datum/special_intent/greatsword_swing/z121_movement_lock()
	return self_immob

/datum/special_intent/greatsword_swing/z121_vulnerability()
	return self_vuln

/datum/special_intent/greatsword_swing/z121_click_lock()
	return self_clickcd

/datum/special_intent/greatflail_swing/z121_movement_lock()
	return self_immob

/datum/special_intent/greatflail_swing/z121_vulnerability()
	return self_vuln

/datum/special_intent/greatflail_swing/z121_click_lock()
	return self_clickcd

/datum/special_intent/ground_smash/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/upper_cut/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/arcyne_descent/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_volcano_slam/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep_sword/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_trident/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_dendor_vine_reap/z121_movement_lock()
	return self_commit

/datum/special_intent/graggar_break_the_ranks/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/drakkyrmaw_bite/z121_movement_lock()
	return 0.9 SECONDS

/datum/special_intent/drakkyrmaw_bite/z121_click_lock()
	return 0.9 SECONDS
