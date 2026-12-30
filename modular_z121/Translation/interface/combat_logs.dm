/proc/combat_miss_display(miss_text)
	return endswith(miss_text, "！") ? miss_text : "[miss_text]！"

/proc/combat_shock_source_display(source)
	return source == "Lightning Bolt" ? "闪电箭" : source

/obj/item/grabbing/proc/grabbed_limb_display()
	return limb_grabbed?.get_limb_display_name() || parse_zone(sublimb_grabbed)

/proc/combat_log_participant_display(atom/participant)
	if(isobj(participant) || isturf(participant))
		return "\[[participant.building_label_display("name", participant.name)]\]"
	return key_name(participant)

/// 同一事件分别写入行动者、目击者和目标日志。保留调用方使用的事件名及双方身份。
/proc/combat_log_action_display(action, other, atom/target, receipt = FALSE)
	if(!target)
		return action
	switch(action)
		if("poisoned")
			if(receipt)
				return "被[other][ismob(target) ? "下毒" : "涂上了毒"]"
			return "给[other][ismob(target) ? "下了毒" : "涂上了毒"]"
		if("dodged")
			return receipt ? "攻击被[other]躲开了" : "躲开了[other]的攻击"
		if("parried")
			return receipt ? "攻击被[other]招架了" : "招架了[other]的攻击"
		if("staked")
			return receipt ? "被[other]刺穿了心脏" : "刺穿了[other]的心脏"
		if("starts slicing the throat of")
			return receipt ? "遭到[other]割喉（开始）" : "开始割开[other]的喉咙"
		if("finishes slicing the throat of")
			return receipt ? "被[other]割开了喉咙" : "割开了[other]的喉咙"
		if("用魔法摘除了")
			return receipt ? "被[other]用魔法摘除了器官" : "用魔法摘除了[other]的器官"
		if("缝合伤口")
			return receipt ? "由[other]缝合了伤口" : "为[other]缝合了伤口"
		if("造成了重创")
			return receipt ? "被[other]重创了" : "重创了[other]"
		if("切断了肢体")
			return receipt ? "被[other]切断了肢体" : "切断了[other]的肢体"
		if("进入狂乱", "退出狂乱", "投降了", "停止投降")
			return action
		if("tried ERP menu against d/ced")
			return receipt ? "离线期间，[other]尝试发起亲密互动" : "尝试与离线的[other]发起亲密互动"
		if("tried unwanted ERP menu against")
			return receipt ? "已关闭亲密互动，[other]仍尝试发起互动" : "尝试与已关闭亲密互动的[other]发起互动"
		if("CPRed")
			return receipt ? "被[other]施以心肺复苏" : "为[other]施行了心肺复苏"
		if("kicks")
			return receipt ? "被[other]踢了一脚" : "踢了[other]一脚"
		if("deactivates the hover field of")
			return receipt ? "悬浮力场被[other]关闭了" : "关闭了[other]的悬浮力场"
		if("collided with")
			return receipt ? "被[other]撞到了" : "撞到了[other]"
		if("climbed onto")
			return receipt ? "被[other]爬上" : "爬上了[other]"
		if("splashed")
			return receipt ? "被[other]泼洒了液体" : "向[other]泼洒了液体"
		if("fed")
			return receipt ? "被[other]喂食" : "给[other]喂食"
		if("put a bell on")
			return receipt ? "被[other]挂上了铃铛" : "给[other]挂上了铃铛"
		if("tried to collar")
			return receipt ? "被[other]尝试戴上项圈" : "尝试给[other]戴上项圈"
		if("Started knot tugging")
			return "开始与[other]拉扯肉结"
		if("Stopped knot tugging")
			return "停止拉扯肉结"
		if("Top had their cock ripped off (knot tugged too far)")
			return receipt ? "因[other]过度拉扯肉结而被扯断了阴茎" : "过度拉扯肉结，扯断了[other]的阴茎"
		if("脱离了抓握，原抓握者为")
			return receipt ? "松开了[other]" : "脱离了[other]的抓握"
		if("滑倒了，位置为")
			return receipt ? "使[other]滑倒了" : "在[other]上滑倒了"
		if("以非伤害性意图作用于")
			return receipt ? "成为[other]非伤害性动作的目标" : "对[other]使用了非伤害性动作"
	if(receipt && istext(action) && (endswith(action, "目标为") || endswith(action, "对象为")))
		return "[other][action]本人"
	return receipt ? "被[other][action]" : "[action][other]"

/proc/combat_log_detail_display(action, addition)
	if(istext(addition) && dd_hasprefix_case(addition, "with "))
		if(action == "poisoned")
			return "（使用试剂：[copytext(addition, 6)]）"
		if(action == "tried to collar")
			return "（使用：[copytext(addition, 6)]）"
	return " [addition]"

/proc/get_coven_action_context_display(context)
	if(!context)
		return "无"
	var/static/list/action_names = list(
		"combat_critical" = "攻击重伤目标",
		"combat" = "战斗",
		"hostile_action" = "敌对行动",
		"healing" = "治疗",
		"social" = "社交",
		"self_improvement" = "自我强化",
		"utility" = "辅助",
		"general" = "常规",
		"discovery" = "探索",
	)
	return action_names[context] || context
