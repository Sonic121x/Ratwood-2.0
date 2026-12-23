// 只在原生发声的调用期间标识法咒来源。普通喊话、静默施法、立墙或听不懂的咒语不提供护体证据。
/mob/living/var/tmp/z121_spatial_voice = FALSE

/datum/action/cooldown/spell/z121_spatial_barrier/invocation(mob/living/invoker)
	invoker.z121_spatial_voice = TRUE
	. = ..()
	if(!QDELETED(invoker))
		invoker.z121_spatial_voice = FALSE

/datum/z121_ai_fight
	var/list/heard_spatial_cues
	var/datum/weakref/effects_target
	var/seen_paint_ward = FALSE
	var/seen_black_rot = FALSE
	var/seen_orb_ward = FALSE
	var/ward_kick = FALSE
	var/ward_kick_landed = FALSE
	var/next_ward_kick = 0

/datum/z121_ai_fight/proc/hear_spatial_invocation(mob/living/source, list/heard)
	SIGNAL_HANDLER
	if(heard[4] != "护我周身！" || heard[5] || !isliving(heard[2]) || !pilot_can_act() || !has_control(FALSE))
		return
	var/mob/living/speaker = heard[2]
	if(!speaker.z121_spatial_voice || source != fighter || source.stat != CONSCIOUS || !source.can_hear() || !source.has_language(heard[3]) || !area_enemy(speaker))
		return
	LAZYSET(heard_spatial_cues, WEAKREF(speaker), world.time + 2 SECONDS)
	spell_event("空间屏障", "识别护体", "已听清护体咒，短暂保留控制与破甲机会")

/datum/z121_ai_fight/proc/clear_spell_effects()
	heard_spatial_cues = null
	effects_target = null
	seen_paint_ward = FALSE
	seen_black_rot = FALSE
	seen_orb_ward = FALSE

// 直接观察公开的描边、火焰和环绕光球，不读取对手的状态列表、护盾剩余次数或技能等级。
/datum/z121_ai_fight/proc/observe_spell_effects(list/visible, rear_check)
	for(var/datum/weakref/source as anything in heard_spatial_cues)
		if(world.time >= heard_spatial_cues[source])
			heard_spatial_cues -= source
	if(rear_check || !can_observe_enemy(visible))
		return
	var/same = effects_target?.resolve() == enemy
	if(!same)
		effects_target = WEAKREF(enemy)
	var/list/glow = enemy.filter_data?["bestowed_ward_glow"]
	var/paint = glow && glow["color"] == "#5c0099" && glow["alpha"]
	if(paint && (!same || !seen_paint_ward))
		spell_event("彩绘护盾", "识别护体", "紫色墨层，优先低耗破盾")
	seen_paint_ward = !!paint
	var/mutable_appearance/flame = enemy.overlays_standing?[BLACK_ROT_LAYER]
	var/rot = flame && flame.icon == 'icons/mob/onfireNEW.dmi' && flame.icon_state == "human_big_fire_long_pause"
	if(rot && (!same || !seen_black_rot))
		spell_event("黑腐反噬", "识别护体", "观察到黑焰，评估接触反噬风险")
	seen_black_rot = !!rot
	// 环护术按同一拍只消耗一个光球。原生 iron_skin 未直接减免本体伤害，不虚构免伤或永久护甲。
	var/orbiting = FALSE
	for(var/obj/effect/circumdatum_orb/orb in enemy.vis_contents)
		if(orb.alpha && orb.invisibility <= fighter.see_invisible)
			orbiting = TRUE
			break
	if(orbiting && (!same || !seen_orb_ward))
		spell_event("环护术", "识别护体", "观察到环绕光球，按实际防护评估攻击")
	seen_orb_ward = orbiting

/datum/z121_ai_fight/proc/spell_direct_protected(mob/living/target)
	if(QDELETED(target) || target.stat == DEAD || !isturf(target.loc))
		return FALSE
	if(known_star_ward(target.loc))
		return TRUE
	return target.weak_reference && world.time < heard_spatial_cues?[target.weak_reference]

// 护体阻止本体伤害与斩首，护甲损耗和独立控制仍按各自的原生结算判断。
/datum/z121_ai_fight/proc/spell_attack_useful(list/plan)
	if(!spell_direct_protected(enemy))
		return TRUE
	if(!plan || plan["terminal"] || targeting_disabled())
		return FALSE
	if(plan["control_followup"] || plan["hobble_value"] || plan["area_value"])
		return TRUE
	if(plan["ward_push"] && ward_smash_possible(plan["intent"] || fighter.a_intent, fighter.loc))
		return TRUE
	return plan["armor_stops"] && (plan["wear_value"] || plan["expected_wear"]) && !saving_stamina()

/datum/z121_ai_fight/proc/spell_contact_weight(list/choice)
	if(dummy_level?.basic || !(seen_black_rot || seen_paint_ward) || effects_target?.resolve() != enemy)
		return 1
	var/weight = 1
	if(seen_black_rot && fighter.mind && !HAS_TRAIT(fighter, TRAIT_TOXIMMUNE) && !fighter.has_status_effect(/datum/status_effect/black_rot))
		if(choice["armor_stops"] && !choice["hobble_value"])
			weight *= 0.55
		if(choice["paired"])
			weight *= 0.75
	if(seen_paint_ward && choice["first_wear"] && !choice["first_chance"])
		// 彩绘护盾只挡一次有效损耗。追加击不提前计为穿透，也不预支破盾后的伤害。
		weight *= choice["windup"] ? 0.65 : 1.25
	return weight

/datum/z121_ai_fight/proc/ward_smash_possible(datum/intent/attack, turf/origin)
	if(dummy_level?.basic || !istype(attack, /datum/intent/mace/smash) || !known_star_ward(enemy.loc))
		return FALSE
	// 猛砸的击退有五秒间隔，只用本场实际命中估计，不能查询对手的隐藏冷却。
	for(var/datum/z121_melee_attempt/prior as anything in recent_attack_intents)
		if(ispath(prior.intent_type, /datum/intent/mace/smash) && prior.result == "hit" && world.time < prior.started_at + 5 SECONDS)
			return FALSE
	var/datum/intent/main = attack
	if(istype(attack.masteritem, /obj/item/rogueweapon/shield))
		main = attack.masteritem == fighter.get_active_held_item() ? fighter.o_intent : fighter.a_intent
	return shield_push_useful(origin, main, TRUE)

/datum/z121_ai_fight/proc/ward_push_safe(turf/landing)
	if(!landing || landing == enemy.loc || enemy.buckled || enemy.anchored || enemy.throwing || !known_star_ward(fighter.loc) || !known_star_ward(enemy.loc) || known_star_ward(landing))
		return FALSE
	return !targeting_disabled() && !enemy_attack_pending() && !known_enemy_guard() && !group_exposure(fighter.loc) && !warned_turfs[landing] && safe_chase_surface(fighter.loc)

// 双方共享众生不朽时争取将对手推出边缘。只提交原生踢击，实际位移由原生招架、落点和击退判定。
/datum/z121_ai_fight/proc/try_ward_push(reserve)
	if(dummy_level || !ishuman(enemy) || world.time < next_ward_kick || !known_star_ward(enemy.loc) || !known_star_ward(fighter.loc))
		return FALSE
	if(!(INTENT_KICK in fighter.possible_mmb_intents) || HAS_TRAIT(fighter, TRAIT_PACIFISM) || !can_observe_enemy() || !hand_ready() || attack_unresolved() || saving_stamina())
		return FALSE
	var/datum/intent/kick/kick_type = INTENT_KICK
	if(world.time < special_recovery_until || !can_spend_stamina(max(15, initial(kick_type.misscost)), reserve) || forecast_enemy_tile(initial(kick_type.swingdelay)) != enemy.loc)
		return FALSE
	var/turf/landing = guard_kick_landing(fighter.loc)
	if(!ward_push_safe(landing))
		return FALSE
	next_ward_kick = world.time + 2 SECONDS
	return try_guard_kick(null, landing, null, TRUE)

// 原生 species.kicked 在目标通过闪避和招架后向踢击者回执，实际脱离保护仍须观察落点。
/datum/z121_ai_fight/proc/spell_kick_result(mob/living/source, mob/living/target)
	SIGNAL_HANDLER
	if(!guard_kick || target != enemy || source != fighter || fighter.used_intent != guard_kick)
		return
	if(ward_kick)
		ward_kick_landed = TRUE
	else if(kick_channel?.staff && kick_guard_verified)
		kick_channel.kick_contact_at = world.time

/datum/z121_ai_fight/proc/miracle_sear_check(mob/living/source)
	SIGNAL_HANDLER
	// 休眠等效果还可以拒绝灼烧，这一刻仅能确认进入了判定。
	if(source == fighter && (source.mob_biotypes & MOB_UNDEAD) && !finishing && pilot_can_act() && has_control(FALSE))
		spell_event("治疗神术", "亡灵灼烧判定", "自身未按治疗估值，未确认伤害")
