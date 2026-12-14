// 弱引用只在本场用来区别同名装备。归档保存本场编号、初始名称和实际姿态，不包含对象引用。
/datum/z121_dummy_record
	var/list/weapon_ids = list()
	var/list/used_weapons = list()
	var/list/hand_items = list(null, null)
	var/list/hand_grips = list(null, null)
	var/list/hand_labels = list(null, null)
	var/active_recorded_hand
	var/list/last_strike
	var/list/active_protection

/datum/z121_dummy_record/proc/weapon_number(obj/item/weapon)
	if(!weapon)
		return "徒手"
	var/datum/weakref/key = WEAKREF(weapon)
	if(!key)
		return "未确认"
	if(!weapon_ids[key])
		weapon_ids[key] = "#[length(weapon_ids) + 1]"
		RegisterSignal(weapon, COMSIG_ITEM_BROKEN, PROC_REF(weapon_broken))
	return weapon_ids[key]

/datum/z121_dummy_record/proc/weapon_broken(obj/item/weapon)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	if(!archived && fight?.fighter && weapon.loc == fight.fighter)
		weapon_change("武器损坏", weapon)

/datum/z121_dummy_record/proc/weapon_change(kind, obj/item/weapon, detail)
	var/list/row = event(kind, detail)
	describe_weapon(row, weapon)

/datum/z121_dummy_record/proc/weapon_grip(obj/item/weapon)
	if(!weapon)
		return "徒手"
	var/datum/alt_grip/grip = weapon.current_alt_grip
	var/label = weapon.wielded ? "双手" : "单手"
	return grip ? "[label]·[initial(grip.name)]" : label

// 实际手位独立于开战主副手。双手武器的占位物不算一件新装备。
/datum/z121_dummy_record/proc/record_hands(mob/living/carbon/human/body, opening = FALSE)
	if(QDELETED(body))
		return
	var/changed = active_recorded_hand != body.active_hand_index
	active_recorded_hand = body.active_hand_index
	for(var/hand in 1 to 2)
		var/obj/item/item = body.get_item_for_held_index(hand)
		if(QDELETED(item) || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing))
			item = null
		var/datum/weakref/key = item ? WEAKREF(item) : null
		var/grip = item ? weapon_grip(item) : null
		if(!opening && key == hand_items[hand] && grip == hand_grips[hand])
			continue
		changed = TRUE
		hand_items[hand] = key
		hand_grips[hand] = grip
		hand_labels[hand] = item ? "[weapon_number(item)] [initial(item.name)]（[grip]）" : "无独立持物"
	if(!changed)
		return
	var/list/state = opening ? list() : event("持物、握法或当前手变化")
	state["左手"] = hand_labels[1]
	state["右手"] = hand_labels[2]
	state["当前手"] = body.active_hand_index == 1 ? "左手" : "右手"
	if(opening)
		report["AI起始持物"] = state

/datum/z121_dummy_record/proc/describe_weapon(list/row, obj/item/weapon)
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	var/mob/living/carbon/human/body = fight?.fighter
	var/hand = weapon ? body?.get_held_index_of_item(weapon) : body?.active_hand_index
	// 架反与盾护可在普攻记账前拦截。预存状态，只有收到拦截回执才计入分母。
	if(sustained && fight && row == fight.guard_entry_snapshot)
		row["交战阶段"] = fight.targeting_disabled() ? "失能追击" : "正常交锋"
	row["武器编号"] = weapon_number(weapon)
	row["武器"] = weapon ? initial(weapon.name) : "徒手"
	if(weapon?.has_item_quality)
		row["品质等级"] = weapon.item_quality
	row["实际手位"] = hand == 1 ? "左手" : (hand == 2 ? "右手" : "未确认")
	row["握法"] = weapon_grip(weapon)

// 施放与各波命中分别走已有去重回执。一次手持、装备栏快照或预选都不算实际使用。
/datum/z121_dummy_record/proc/weapon_stat(list/row, field)
	var/id = row?["武器编号"]
	if(!id)
		return
	var/list/stats = used_weapons[id]
	if(!stats)
		stats = list("名称" = row["武器"], "首次使用秒数" = row["秒"], "握法" = list(),
			"普攻" = 0, "普攻命中" = 0, "普攻实伤" = 0, "进攻战技" = 0, "战技命中" = 0, "战技实伤" = 0, "成功招架" = 0)
		used_weapons[id] = stats
	var/list/forms = stats["握法"]
	var/pose = "[row["实际手位"]]·[row["握法"]]"
	if(!forms[pose])
		forms[pose] = list()
	forms[pose][field]++
	stats[field]++
	// 首击致昏、延迟伤害、双持追加与多波战技都按各自出手快照归类。额外命中另记。
	var/phase = row["交战阶段"]
	if(!phase || field == "战技额外命中波次" || field == "普攻额外命中")
		return
	var/key = field
	if(field == "确认磨甲")
		key = row == cast_event ? "战技确认磨甲" : "普攻确认磨甲"
	phase_totals[phase][key]++
	if(phase == "失能追击")
		if(!stats["其中失能追击"])
			stats["其中失能追击"] = empty_phase()
		stats["其中失能追击"][key]++

/datum/z121_dummy_record/proc/record_swing(list/row, obj/item/weapon, paired, list/snapshot)
	if(snapshot)
		for(var/key in snapshot)
			row[key] = snapshot[key]
	else
		describe_weapon(row, weapon)
	last_strike = row
	weapon_stat(row, "普攻")
	if(paired)
		weapon_stat(row, "其中双持追加")

/datum/z121_dummy_record/proc/parried_with(obj/item/weapon)
	var/list/row = event("招架用具")
	describe_weapon(row, weapon)
	weapon_stat(row, "成功招架")

/datum/z121_dummy_record/proc/guarded_with(obj/item/weapon)
	var/list/row = event("发动部位防护")
	describe_weapon(row, weapon)
	active_protection = row
	weapon_stat(row, "部位防护")

/datum/z121_dummy_record/proc/guard_intercept()
	if(active_protection)
		active_protection["成功拦截"] = "是"
		weapon_stat(active_protection, "盾护拦截")
		active_protection = null

/datum/z121_dummy_record/proc/used_utility(datum/special_intent/special, obj/item/weapon)
	if(istype(special, /datum/special_intent/limbguard))
		return
	var/list/row = event("辅助战技", initial(special.name))
	describe_weapon(row, weapon)
	weapon_stat(row, "辅助战技")

// 额外目标不进入锁定目标命中率。归属沿用本次施放或本次普攻，不从结算时的当前手推测。
/datum/z121_dummy_record/proc/area_hit(mob/living/victim, datum/special_intent/special, obj/item/weapon)
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	if(!fight || !victim)
		return
	var/list/row = special ? cast_event : last_strike
	if(!row || (istype(weapon) && row["武器编号"] != weapon_number(weapon)))
		return
	var/label = fight.foe_label(victim)
	if(!label)
		return
	if(!row["额外命中"])
		row["额外命中"] = list()
	row["额外命中"][label]++
	weapon_stat(row, special ? "战技额外命中波次" : "普攻额外命中")

/datum/z121_dummy_record/proc/weapon_recap()
	var/list/summary = list()
	for(var/id in used_weapons)
		var/list/stats = used_weapons[id]
		var/label = id == "徒手" ? id : "[id] [stats["名称"]]"
		summary += "[html_encode(label)]（[html_encode(jointext(stats["握法"], "、"))]）普攻 [stats["普攻"]] 次，命中 [stats["普攻命中"]] 次，实伤 [stats["普攻实伤"]] 次，战技 [stats["进攻战技"]] 次，招架 [stats["成功招架"]] 次"
	return length(summary) ? "实际使用武器　[jointext(summary, "。")]" : "本场未记录到武器使用或徒手出招。"
