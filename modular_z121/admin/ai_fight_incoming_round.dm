// 只追踪亲眼看到、明确朝自己发出的近战动作。每个身体仅保留最近一轮，
// 编号由整场共用；追加击仍有自己的伤害回执，但不另给防守步。
/datum/z121_incoming_round
	var/id
	var/revision
	var/control_revision
	var/impact
	var/datum/weakref/intent
	var/chain_hand
	var/paired_risk = FALSE
	var/extra = FALSE
	var/confirmed = FALSE
	var/contact = FALSE
	var/whiff = FALSE
	var/defense_checked = FALSE
	var/armor_checked = FALSE

/datum/z121_incoming_round/New(datum/z121_ai_fight/session)
	..()
	revision = session.vision_revision
	control_revision = session.control_revision

// 兽击和持械前摇都可能跨过换敌、失联或手动接管。恢复控制后不能补领旧攻击的防守步。
/datum/z121_incoming_round/proc/current_for(datum/z121_ai_fight/session)
	return revision == session.vision_revision && control_revision == session.control_revision

/datum/z121_fight_foe
	var/datum/z121_incoming_round/incoming_round
	var/list/incoming_totals = list()

/datum/z121_ai_fight
	var/incoming_sequence = 0
	var/paired_evidence_lost = 0

// 和武器、握法的观察记录同寿命。null 表示尚未看到这一对武器的真实追加。
/datum/z121_observed_pair
	var/following_rounds
	var/next_hand
	var/chain_at

/datum/z121_ai_fight/proc/forget_paired_sequence()
	if(!observed_pair || isnull(observed_pair.following_rounds))
		return
	paired_evidence_lost++
	observed_pair.following_rounds = null

/datum/z121_ai_fight/proc/clear_incoming_round()
	forget_paired_sequence()
	if(primary_foe)
		primary_foe.incoming_round = null
	reset_defensive_step()

/datum/z121_ai_fight/proc/incoming_round_id()
	var/datum/z121_incoming_round/incoming = primary_foe?.incoming_round
	return incoming?.current_for(src) ? incoming.id : 0

/datum/z121_ai_fight/proc/melee_observer_active()
	return !changing_focus && pilot_can_act() && has_control(require_awake = FALSE)

/datum/z121_ai_fight/proc/melee_contact_id(mob/living/attacker)
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	var/datum/z121_incoming_round/incoming = entry?.incoming_round
	if(!incoming?.current_for(src) || entry.retired || abs(world.time - incoming.impact) > world.tick_lag)
		return
	if(attacker.used_intent && incoming.intent?.resolve() == attacker.used_intent)
		return incoming.id

// 原生每次合格出手都刷新三秒期限。用实际交替出手和公开的双重打击校准，
// 不按伤害条数推连段，也不读取特性、技能、耐力和原生计数。
/datum/z121_ai_fight/proc/paired_round_due()
	if(!observed_pair || observed_pair.following_rounds != 2 || is_searching())
		return FALSE
	if(world.time >= observed_pair.chain_at + 3 SECONDS || !can_observe_enemy() || !observed_pair.unchanged(enemy, fighter))
		forget_paired_sequence()
		return FALSE
	return observed_pair.next_hand == enemy.active_hand_index

/datum/z121_ai_fight/proc/visible_melee_weapon(mob/living/attacker, obj/item/weapon)
	return weapon && weapon.loc == attacker && weapon.alpha && weapon.invisibility <= fighter.see_invisible && (!weapon.altgripped || weapon.can_see_altgrip_name(fighter, attacker))

/datum/z121_ai_fight/proc/note_paired_swing(datum/z121_fight_foe/entry, datum/z121_incoming_round/incoming, datum/z121_observed_pair/pair, hand)
	incoming.extra = TRUE
	entry.incoming_totals["实际追加"]++
	if(incoming.paired_risk)
		entry.incoming_totals["追加预测验证"]++
	if(pair)
		pair.following_rounds = 0
		pair.next_hand = hand
		pair.chain_at = world.time
		dummy_record?.event("双重打击", "对手[entry.number]，来招第[incoming.id]轮，已见副手[incoming.paired_risk ? "，预测相符" : ""]")

/datum/z121_ai_fight/proc/observe_melee_round(datum/z121_fight_foe/entry, mob/living/attacker, atom/victim, datum/intent/intent, obj/item/weapon)
	if(dummy_level?.basic || !entry || entry.retired || !melee_observer_active())
		return
	var/primary = entry == primary_foe
	if(victim != fighter || (weapon && !visible_melee_weapon(attacker, weapon)))
		if(primary)
			forget_paired_sequence()
		return
	var/datum/z121_observed_pair/pair
	if(primary && weapon && (attacker.dualwield_twoswing || observed_pair) && attacker.get_active_held_item() == weapon)
		pair = observe_weapon_pair()
	if(primary && !pair)
		forget_paired_sequence()
	var/datum/z121_incoming_round/incoming = entry.incoming_round
	var/impact_at = world.time + (isanimal(attacker) || (weapon && has_swing_delay(intent)) ? intent.swingdelay : 0)
	// 仅在实际出手或拦截信号内辨认已经发出的副手。首击有前摇时，追加在首击落下的那拍开始。
	if(attacker.dualwield_twoswing)
		if(!incoming?.current_for(src) || incoming.extra || abs(world.time - incoming.impact) > world.tick_lag)
			if(primary)
				forget_paired_sequence()
			return
		note_paired_swing(entry, incoming, pair, attacker.active_hand_index)
	else
		if(primary && incoming?.chain_hand && !incoming.confirmed)
			forget_paired_sequence()
		incoming = new(src)
		incoming.id = ++incoming_sequence
		entry.incoming_round = incoming
		entry.incoming_totals["独立来招"]++
		if(!dummy_level)
			learn_enemy_pace(entry, attacker)
		if(pair && !isnull(pair.following_rounds))
			if(pair.next_hand != attacker.active_hand_index || impact_at >= pair.chain_at + 3 SECONDS)
				forget_paired_sequence()
			else if(pair.following_rounds == 2)
				incoming.paired_risk = TRUE
				entry.incoming_totals["追加预测"]++
				// 本次没有看到实际追加时，不继续机械地每三轮预测一次。
				pair.following_rounds = null
			else
				// 原生在前摇、触及与失能复核以后才计数。起手本身不足以推进连段。
				incoming.chain_hand = attacker.active_hand_index
	incoming.intent = WEAKREF(intent)
	// 同轮双持共享防守步，防御和护甲结算则分别属于本次实际挥击。
	incoming.defense_checked = FALSE
	incoming.armor_checked = FALSE
	// 人形徒手直接进入 checkdefense，持械与兽击会等待前摇。
	incoming.impact = impact_at
	if(primary && !incoming.extra)
		on_melee_threat(incoming.id, incoming.paired_risk)
	return incoming

// 盾护可能在首击信号前缴掉来袭武器，连同原意图一起销毁。只在进入原生拦截前
// 核实出手和可见性；拦截失败不计轮次，不读取反制后的新意图。
/datum/z121_ai_fight/proc/intercept_snapshot(mob/living/attacker, obj/item/weapon)
	if(dummy_level?.basic || !ishuman(attacker) || !melee_observer_active() || !group_can_see(attacker) || !melee_intent(attacker.used_intent, weapon) || attacker.used_intent.noaa)
		return
	if(weapon && (weapon.cleave_sharpness_mult != 1 || !visible_melee_weapon(attacker, weapon)))
		return
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	if(!entry || entry.retired)
		return
	var/datum/z121_incoming_round/current = entry.incoming_round
	if(current?.current_for(src) && abs(world.time - current.impact) <= world.tick_lag)
		if(attacker.dualwield_twoswing || (!current.confirmed && current.intent?.resolve() == attacker.used_intent))
			return current
	if(attacker.dualwield_twoswing)
		return
	var/datum/z121_incoming_round/pending = new(src)
	pending.impact = world.time
	return pending

// 普通伤害、失准、主动攻击和其他攻击者的旧回执均不能刷新防守资格。
/datum/z121_ai_fight/proc/confirm_incoming_round(mob/living/attacker, result, datum/z121_incoming_round/intercept, dodge_round = 0)
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	if(!entry || entry.retired || !melee_observer_active())
		return
	var/datum/z121_incoming_round/incoming = entry.incoming_round
	if(intercept)
		if(!intercept.current_for(src) || abs(world.time - intercept.impact) > world.tick_lag)
			return
		if(!intercept.id)
			incoming = intercept
			incoming.id = ++incoming_sequence
			entry.incoming_round = incoming
			entry.incoming_totals["独立来招"]++
			if(!dummy_level)
				if(group_can_see(attacker))
					learn_enemy_pace(entry, attacker)
				else if(entry.learning)
					entry.learning.swing_revision = null
			if(entry == primary_foe)
				forget_paired_sequence()
				on_melee_threat(incoming.id, FALSE)
		else if(incoming != intercept)
			return
		else if(attacker.dualwield_twoswing && !incoming.extra)
			var/datum/z121_observed_pair/pair = entry == primary_foe ? observe_weapon_pair() : null
			note_paired_swing(entry, incoming, pair, attacker.active_hand_index)
	else if(dodge_round)
		if(!incoming || incoming.id != dodge_round)
			return
	else if(!incoming || !group_can_see(attacker) || !attacker.used_intent || incoming.intent?.resolve() != attacker.used_intent)
		return
	if(!incoming.current_for(src) || incoming.whiff || abs(world.time - incoming.impact) > world.tick_lag)
		return
	var/contact = result == "命中" || result == "护甲吸收"
	if(incoming.confirmed && !(contact && incoming.extra && !incoming.contact))
		return
	if(!incoming.confirmed)
		entry.incoming_totals["实际交锋"]++
		incoming.confirmed = TRUE
		if(entry == primary_foe && incoming.chain_hand && !incoming.extra && observed_pair && !isnull(observed_pair.following_rounds))
			if(world.time >= observed_pair.chain_at + 3 SECONDS || !observed_pair.unchanged(attacker, fighter))
				forget_paired_sequence()
			else
				observed_pair.following_rounds++
				observed_pair.next_hand = 3 - incoming.chain_hand
				observed_pair.chain_at = world.time
	if(contact)
		entry.incoming_totals["受击轮次"]++
		incoming.contact = TRUE
	// 首击招架、追加命中仍需报告移后受击。下游按同一个编号只刷新一次。
	on_melee_round(attacker, incoming.id, result)

/datum/z121_ai_fight/proc/confirm_incoming_whiff(datum/intent/intent)
	var/datum/z121_incoming_round/incoming = primary_foe?.incoming_round
	if(!incoming?.current_for(src) || incoming.confirmed || incoming.whiff || incoming.intent?.resolve() != intent)
		return
	incoming.whiff = TRUE
	primary_foe.incoming_totals["脱距断线挥空"]++
	forget_paired_sequence()
	note_defensive_whiff(incoming.id)

// 旁侧敌人按名单各自计轮，绝不将其出手用于主敌节奏。随 foe 销毁注销监听。
/datum/z121_fight_foe/proc/side_weapon_round(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = observer.resolve()
	if(!session || retired || attacker == session.enemy || source != attacker || victim != session.fighter || !weapon)
		return
	if(session.group_can_see(source) && session.melee_intent(source.used_intent, weapon) && !source.used_intent.noaa)
		session.observe_melee_round(src, source, victim, source.used_intent, weapon)

/datum/z121_fight_foe/proc/side_hand_round(mob/living/attacker, atom/victim, proximity)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = observer.resolve()
	if(!session || retired || attacker == session.enemy || victim != session.fighter || !proximity)
		return
	if(session.group_can_see(attacker) && session.melee_intent(attacker.used_intent, null))
		session.observe_melee_round(src, attacker, victim, attacker.used_intent)

/datum/z121_ai_fight/proc/incoming_round_metrics()
	var/list/by_foe = list()
	var/list/totals = list("独立来招" = 0, "实际交锋" = 0, "受击轮次" = 0, "实际追加" = 0, "追加预测" = 0, "追加预测验证" = 0, "脱距断线挥空" = 0)
	var/pilot = player && !duel && !npc_pilot
	if(pilot)
		for(var/metric in list("进入防御", "定身未判定", "防御受限", "护甲吸收", "确认实伤", "无客户端命中复核", "结果未知"))
			totals[metric] = 0
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		if(!length(entry.incoming_totals))
			continue
		var/list/details = entry.incoming_totals.Copy()
		if(pilot)
			// 按独立来招计未知轮次。没有防守或伤害回执不等于对手挥空。
			details["结果未知"] = max(0, details["独立来招"] - details["实际交锋"] - details["脱距断线挥空"])
		by_foe["对手[entry.number]"] = details
		for(var/metric in details)
			totals[metric] += details[metric]
	totals["未见预期追加"] = totals["追加预测"] - totals["追加预测验证"]
	totals["连段证据失效"] = paired_evidence_lost
	totals["分敌来招"] = by_foe
	return totals
