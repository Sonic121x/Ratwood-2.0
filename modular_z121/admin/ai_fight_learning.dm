// 经验只属于这场战斗中这个对手。实际交手才建立记录，离场后迟到的回执不能重建它。
/datum/z121_fight_foe
	var/datum/z121_fight_learning/learning

/datum/z121_fight_learning
	var/control
	var/held
	var/armor
	var/defense_at
	var/parry = 0
	var/dodge = 0
	var/swing_at
	var/swing_revision
	var/pace = 0
	var/list/moves = list()

/datum/z121_melee_attempt
	var/datum/weakref/learning_owner
	var/datum/z121_learned_move/learned_move

/datum/z121_ai_fight
	var/datum/weakref/cast_learning_owner
	var/datum/weakref/cast_learning_weapon
	var/datum/z121_learned_move/cast_learned_move
	var/list/learned_choices

// 每次真实证据最多增加 0.35。旧判断每 30 秒减半，反例再削弱一半。
/proc/z121_fight_retention(at)
	if(isnull(at))
		return 0
	return 0.5 ** ((world.time - at) / (30 SECONDS))

// 同一击先收到命中，再收到实伤或护甲吸收。第二条回执修订本次证据，不能再加一次命中。
/datum/z121_learned_move
	var/datum/weakref/weapon
	var/at
	var/before
	var/value

/datum/z121_learned_move/proc/revise(evidence)
	value = clamp(before * (before * evidence < 0 ? 0.5 : 1) + 0.35 * evidence, -1, 1)

/datum/z121_fight_learning/proc/note_move(ability, mode, datum/weakref/weapon, evidence)
	if(!ability)
		return
	var/key = "[ability]|[mode]|[REF(weapon)]"
	var/datum/z121_learned_move/prior = moves[key]
	var/datum/z121_learned_move/sample = new
	sample.weapon = weapon
	sample.at = world.time
	sample.before = (prior && prior.weapon == weapon) ? prior.value * z121_fight_retention(prior.at) : 0
	sample.revise(evidence)
	// 按最近更新排序，换武器或频繁换姿态也不累积整场明细。
	if(prior)
		moves -= key
	else if(length(moves) >= 24)
		moves.Cut(1, 2)
	moves[key] = sample
	return sample

/datum/z121_fight_learning/proc/forget_hands()
	parry = 0
	pace = 0
	swing_at = null
	moves.Cut()

// 只核对看得见的装备。转火重见时复核，不把管理员对纯 NPC 的额外权限写进长期经验。
/datum/z121_ai_fight/proc/learning_for(datum/z121_fight_foe/entry, mob/living/target, list/ratings)
	if(dummy_level || !entry || entry.retired || QDELETED(target) || entry.body.resolve() != target)
		return
	var/datum/z121_fight_learning/history = entry.learning
	if(!history || history.control != control_revision)
		history = new
		history.control = control_revision
		entry.learning = history
	if(!ishuman(target))
		return history
	var/hands = ""
	for(var/obj/item/item in target.held_items)
		if(!item.obj_broken && !(item.item_flags & ABSTRACT) && visible_melee_weapon(target, item))
			hands += "|[REF(item)]-[item.wielded]-[item.current_alt_grip?.type]"
	if(history.held != hands)
		history.forget_hands()
		history.held = hands
	if(ratings)
		var/gear = ""
		for(var/obj/item/clothing/layer as anything in visible_armor_items(target, ratings))
			gear += "|[REF(layer)]-[layer.body_parts_covered_dynamic]"
		if(!isnull(history.armor) && history.armor != gear)
			history.moves.Cut()
		history.armor = gear
	return history

// 只在亲眼看见独立来招时更新。双持追加不单记一次，失联或转火前后的间隔不作证据。
/datum/z121_ai_fight/proc/learn_enemy_pace(datum/z121_fight_foe/entry, mob/living/attacker)
	var/datum/z121_fight_learning/history = learning_for(entry, attacker)
	if(!history)
		return
	if(!isnull(history.swing_at))
		var/elapsed = world.time - history.swing_at
		history.pace *= z121_fight_retention(history.swing_at)
		if(!isnull(history.swing_revision) && history.swing_revision == vision_revision && elapsed >= 0.3 SECONDS)
			if(elapsed <= 1.2 SECONDS)
				history.pace = min(1, history.pace + 0.35)
			else
				history.pace *= 0.5
	history.swing_revision = vision_revision
	history.swing_at = world.time

/datum/z121_ai_fight/proc/learn_melee_outcome(datum/z121_melee_attempt/attempt, kind)
	var/datum/z121_fight_learning/history = attempt.learning_owner?.resolve()
	if(!history || history.control != control_revision || history != primary_foe?.learning || attempt.recorded_enemy != primary_foe.body)
		return
	switch(kind)
		if("hit", "parry", "dodge")
			var/retained = z121_fight_retention(history.defense_at)
			history.parry = kind == "parry" ? min(1, history.parry * retained + 0.35) : history.parry * retained * 0.5
			history.dodge = kind == "dodge" ? min(1, history.dodge * retained + 0.35) : history.dodge * retained * 0.5
			history.defense_at = world.time
		if("limbguard", "clash")
			// 已确认架反或盾护，降低该组合收益，但不能当成普通招架。
			attempt.learned_move = history.note_move(attempt.intent_type, attempt.mode_type, attempt.weapon_ref, -1)
			return
		else
			return
	attempt.learned_move = history.note_move(attempt.intent_type, attempt.mode_type, attempt.weapon_ref, kind == "hit" ? 0.2 : -1)

// 同一轮各候选只核对一次现场。经验不创建破绽、不预测具体起手时间，也不写回短期判据。
/datum/z121_ai_fight/proc/learned_tendencies()
	if(dummy_level || !primary_foe?.learning || primary_foe.retired || changing_focus || is_searching())
		return
	var/list/ratings = turn_ratings()
	if(ratings["learned"] && primary_foe.learning.control == control_revision)
		return ratings["learned"]
	if(!can_observe_enemy(turn_view()))
		return
	var/datum/z121_fight_learning/history = learning_for(primary_foe, enemy, ratings)
	if(!history)
		return
	var/retained = z121_fight_retention(history.defense_at)
	var/list/estimate = list("parry" = history.parry * retained, "dodge" = history.dodge * retained, "pace" = history.pace * z121_fight_retention(history.swing_at))
	ratings["learned"] = estimate
	return estimate

/datum/z121_ai_fight/proc/learned_effect(ability, mode, obj/item/weapon)
	var/datum/z121_fight_learning/history = primary_foe?.learning
	if(!history || history.control != control_revision || !length(history.moves))
		return 0
	var/datum/weakref/held = WEAKREF(weapon)
	var/datum/z121_learned_move/sample = history.moves["[ability]|[mode]|[REF(held)]"]
	if(!sample || sample.weapon != held)
		return 0
	return sample.value * z121_fight_retention(sample.at)

// 复盘只保存对手编号、依据和汇总，不保存玩家、武器或学习对象。一次选择可有多个伤害回执。
/datum/z121_ai_fight/proc/record_learned_choice(list/choice)
	var/reason = choice?["learned_reason"]
	if(!reason || choice["learned_foe"] != primary_foe?.number)
		return
	var/key = "对手[choice["learned_foe"]]·[reason]"
	var/list/counts = learned_choices?[key]
	if(!counts)
		counts = list("实际改招" = 0, "命中" = 0, "确认实伤" = 0, "制造破绽" = 0)
		LAZYSET(learned_choices, key, counts)
	counts["实际改招"]++
	return counts

/datum/z121_ai_fight/proc/confirm_learned_choice(list/row, kind)
	var/list/counts = row?["learned_counts"]
	if(counts && !row[kind])
		row[kind] = TRUE
		counts[kind]++

/datum/z121_ai_fight/proc/learning_metrics()
	return learned_choices?.Copy() || list()
