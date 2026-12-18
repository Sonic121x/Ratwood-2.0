// 编辑稿只保存去掉已登记状态后的属性。effectedstats 是原生施加时按上下限裁过的
// 实际增减量，不能用 initial()，也不能把玩家当前的上限溢出当成临时加成。
/datum/z121_practice_config/combat_dummy/mirror/proc/base_attributes(mob/living/carbon/human/body)
	var/list/values = list()
	for(var/id in MOBSTATS)
		values[id] = z121_stat_total(body, id)
	// 已经由本件装备独立登记的属性随穿脱生效，不作为裸身数值再次保存。
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		for(var/id in entry.stat_bonus)
			if((id in values) && isnum(entry.stat_bonus[id]))
				values[id] -= entry.stat_bonus[id]
	for(var/datum/status_effect/effect as anything in body.status_effects)
		if(QDELETED(effect) || effect.owner != body)
			continue
		var/list/modifiers = effect.effectedstats
		if(istype(effect, /datum/status_effect/buff/victory_glow))
			var/datum/status_effect/buff/victory_glow/glow = effect
			modifiers = glow.combat_active ? glow.combat_stats : null
		else if(istype(effect, /datum/status_effect/buff/gift_of_the_sun))
			var/datum/status_effect/buff/gift_of_the_sun/sun = effect
			modifiers = sun.bonus_active ? sun.sun_stats : null
		else if(effect.duration == -1 && !istype(effect, /datum/status_effect/debuff) && !istype(effect, /datum/status_effect/buff) && !istype(effect, /datum/status_effect/mood))
			continue
		for(var/id in modifiers)
			if((id in values) && isnum(modifiers[id]))
				values[id] -= modifiers[id]
	for(var/id in values)
		var/display_value = clamp(round(values[id]), 1, 20)
		base_offsets[id] = values[id] - display_value
		values[id] = display_value
	return values

// 特殊限时增益只模拟已生效的正面属性，不执行来源法术、施法者或场外对象的回调。
// 不同来源各有独立到期时间，原生 on_apply / on_remove 负责上限和撤销。
/datum/status_effect/z121_mirror_bonus
	id = "z121_mirror_bonus"
	alert_type = null
	tick_interval = INFINITY

/datum/status_effect/z121_mirror_bonus/on_creation(mob/living/new_owner, list/bonus, remaining)
	id = "z121_mirror_bonus_[REF(src)]"
	effectedstats = bonus.Copy()
	duration = remaining
	return ..()

// 精确匹配，不自动信任子类。只复制接收者自己持有的独立效果，绝不复制施法、
// 演奏、装备组件、阵营/契约、一次性触发器或全身状态列表。
/datum/z121_practice_config/combat_dummy/mirror/proc/allowed_effect(datum/status_effect/effect)
	var/static/list/allowed = list(
		/datum/status_effect/mood/good, /datum/status_effect/mood/vgood,
		/datum/status_effect/buff/gift_of_the_sun, /datum/status_effect/buff/fortify, /datum/status_effect/buff/featherfall,
		/datum/status_effect/buff/snackbuff, /datum/status_effect/buff/greatsnackbuff,
		/datum/status_effect/buff/mealbuff, /datum/status_effect/buff/greatmealbuff,
		/datum/status_effect/buff/sweet, /datum/status_effect/buff/sermon,
		/datum/status_effect/buff/murkwine, /datum/status_effect/buff/nocshine,
		/datum/status_effect/buff/hearty_drinker, /datum/status_effect/buff/vigorized,
		/datum/status_effect/buff/massage, /datum/status_effect/buff/goodmassage, /datum/status_effect/buff/greatmassage,
		/datum/status_effect/buff/call_to_arms, /datum/status_effect/buff/call_to_slaughter,
		/datum/status_effect/buff/order/movemovemove, /datum/status_effect/buff/order/takeaim,
		/datum/status_effect/buff/attune_giant, /datum/status_effect/buff/attune_hawk,
		/datum/status_effect/buff/guidance, /datum/status_effect/buff/group_guidance,
		/datum/status_effect/buff/haste, /datum/status_effect/buff/haste/other,
		/datum/status_effect/buff/attune_haste, /datum/status_effect/buff/group_haste,
		/datum/status_effect/buff/longstrider, /datum/status_effect/buff/group_longstrider,
		/datum/status_effect/buff/magicstrength, /datum/status_effect/buff/magicstrength/lesser,
		/datum/status_effect/buff/magicconstitution, /datum/status_effect/buff/magicconstitution/lesser,
		/datum/status_effect/buff/magicperception, /datum/status_effect/buff/magicperception/lesser,
		/datum/status_effect/buff/magicwillpower, /datum/status_effect/buff/magicwillpower/lesser,
		/datum/status_effect/buff/magicspeed, /datum/status_effect/buff/magicspeed/lesser,
		/datum/status_effect/buff/magicknowledge, /datum/status_effect/buff/nocblessing,
		/datum/status_effect/buff/alch/strengthpot, /datum/status_effect/buff/alch/perceptionpot,
		/datum/status_effect/buff/alch/intelligencepot, /datum/status_effect/buff/alch/constitutionpot,
		/datum/status_effect/buff/alch/endurancepot, /datum/status_effect/buff/alch/speedpot,
		/datum/status_effect/buff/alch/fortunepot, /datum/status_effect/buff/alch/fire_resist,
		/datum/status_effect/buff/augury/might, /datum/status_effect/buff/augury/hawks_mark,
		/datum/status_effect/buff/augury/fleetness, /datum/status_effect/buff/augury/second_wind,
		/datum/status_effect/buff/iron_skin, /datum/status_effect/buff/iron_skin/augury,
		/datum/status_effect/buff/fortitude, /datum/status_effect/buff/group_fortitude,
		/datum/status_effect/buff/invigoration, /datum/status_effect/buff/rage_stamina,
		/datum/status_effect/buff/recuperation, /datum/status_effect/buff/recuperation/eoran,
		/datum/status_effect/buff/song/recovery, /datum/status_effect/buff/song/recovery/t2, /datum/status_effect/buff/song/recovery/t3,
		/datum/status_effect/buff/song/accelakathist, /datum/status_effect/buff/song/accelakathist/t2, /datum/status_effect/buff/song/accelakathist/t3,
		/datum/status_effect/buff/song/resolute_refrain, /datum/status_effect/buff/song/resolute_refrain/t2, /datum/status_effect/buff/song/resolute_refrain/t3,
		/datum/status_effect/buff/song/intellectual_interval, /datum/status_effect/buff/song/intellectual_interval/t2, /datum/status_effect/buff/song/intellectual_interval/t3,
		/datum/status_effect/buff/song/fervor, /datum/status_effect/buff/second_chance,
		/datum/status_effect/buff/z121_fulu_horse, /datum/status_effect/buff/z121_fulu_ward,
		/datum/status_effect/buff/z121_spatial_blur, /datum/status_effect/buff/z121_spatial_barrier,
		/datum/status_effect/buff/moonlight_blessing, /datum/status_effect/buff/victory_glow,
	)
	return effect.type in allowed

/datum/z121_practice_config/combat_dummy/mirror/proc/copy_effect(mob/living/carbon/human/body, datum/status_effect/source, list/row)
	for(var/id in source.effectedstats)
		if(!isnum(source.effectedstats[id]) || source.effectedstats[id] < 0)
			return "含负面或混合修正"
	if(istype(source, /datum/status_effect/debuff))
		return "负面状态"
	// 长期正面心情使用本场独立的 mood 状态，白昼赐福由人偶按昼夜自行结算。
	var/independent = istype(source, /datum/status_effect/mood) || istype(source, /datum/status_effect/buff/gift_of_the_sun)
	if(!independent && (source.duration == -1 || !source.needs_processing))
		return "非独立计时状态"
	if(source.duration != -1 && source.duration <= world.time)
		return "已经到期"
	if(body.has_status_effect(source.type))
		return "镜像已有同类效果"
	if(!allowed_effect(source))
		var/list/bonus = list()
		if(istype(source, /datum/status_effect/buff) && source.duration > world.time)
			for(var/id in source.effectedstats)
				if((id in MOBSTATS) && source.effectedstats[id] > 0)
					bonus[id] = source.effectedstats[id]
		if(!length(bonus))
			return "外部依赖或未列入安全清单"
		var/datum/status_effect/simulation = body.apply_status_effect(/datum/status_effect/z121_mirror_bonus, bonus, source.duration - world.time)
		if(!istype(simulation) || QDELETED(simulation))
			return "无法独立模拟属性"
		var/list/applied_bonus = list()
		for(var/id in simulation.effectedstats)
			applied_bonus[get_stat_display_name(id)] = simulation.effectedstats[id]
		row["实际属性加成"] = applied_bonus
		row["部分模拟"] = TRUE
		return "仅模拟正面属性及期限，未复现附加效果"
	if(istype(source, /datum/status_effect/buff/z121_fulu_ward))
		var/datum/status_effect/buff/z121_fulu_ward/ward = source
		if(ward.remaining <= 0 || ward.owner.z121_fulu_ward != ward)
			return "护盾已失效"
		row["剩余护盾"] = ward.remaining

	// 从类型创建全新的状态，所有者、特质来源、滤镜及过程都只属于本场人偶。
	// 不使用 refresh，它会重置某些护盾和倒计时。
	var/datum/status_effect/fresh
	if(istype(source, /datum/status_effect/buff/augury) || istype(source, /datum/status_effect/buff/iron_skin/augury))
		var/datum/status_effect/buff/divination = source
		fresh = body.apply_status_effect(source.type, source.duration - world.time, isnull(divination.exclusive_group))
	else
		fresh = body.apply_status_effect(source.type)
	if(!istype(fresh) || QDELETED(fresh) || fresh.owner != body || body.has_status_effect(source.type) != fresh)
		return "原生叠加规则未接受"
	fresh.duration = source.duration
	// 玩家施加时可能已触及属性上限。手调镜像基础值后也只带来实际获得的加成，
	// 同步缩小本实例到期时要撤回的数值，避免下次重新施加时漂移。
	if(length(fresh.effectedstats))
		var/list/bonuses = list()
		for(var/id in fresh.effectedstats)
			var/applied = fresh.effectedstats[id]
			var/actual = min(applied, source.effectedstats[id] || 0)
			if(applied > actual)
				body.change_stat(id, actual - applied)
				fresh.effectedstats[id] = actual
			bonuses[get_stat_display_name(id)] = actual
		row["实际属性加成"] = bonuses
	if(istype(fresh, /datum/status_effect/buff/z121_fulu_ward))
		var/datum/status_effect/buff/z121_fulu_ward/shield = fresh
		shield.remaining = row["剩余护盾"]
	// 定期恢复只继承下一跳的时间，不能因复制而多恢复一跳。
	if(istype(source, /datum/status_effect/buff/song/recovery) || istype(source, /datum/status_effect/buff/invigoration) || istype(source, /datum/status_effect/buff/recuperation) || istype(source, /datum/status_effect/buff/rage_stamina))
		fresh.tick_interval = source.tick_interval
	return null

/datum/z121_practice_round/combat_dummy
	var/list/mirror_opening_report

// 镜像的配置可以多次使用。增益只在当场双方已进入战斗模式后采样一次，报告没有对象引用。
/datum/z121_practice_round/combat_dummy/proc/apply_mirror_opening()
	var/datum/z121_practice_config/combat_dummy/mirror/config = round_mirror
	if(!istype(config) || QDELETED(config) || ending || countdown || mirror_opening_report || QDELETED(pawn) || QDELETED(target) || target == pawn || settings.mirror_owner?.resolve() != target)
		return
	var/list/effects = list()
	var/list/attributes = list()
	var/list/differences = config.omissions.Copy()
	mirror_opening_report = list("挑战者状态" = effects, "开场属性" = attributes, "差异说明" = differences)
	var/copied = 0
	var/simulated = 0
	for(var/datum/status_effect/effect as anything in target.status_effects)
		if(QDELETED(effect) || effect.owner != target || (!istype(effect, /datum/status_effect/buff) && !length(effect.effectedstats)))
			continue
		var/atom/movable/screen/alert/status_effect/alert = effect.alert_type
		var/title = ispath(alert, /atom/movable/screen/alert) ? initial(alert.name) : "无公开名称"
		if(title in MOBSTATS)
			title = get_stat_display_name(title)
		var/list/row = list("名称" = title, "剩余秒数" = effect.duration == -1 || !effect.needs_processing ? "无独立时限" : max(0, effect.duration - world.time) / (1 SECONDS))
		effects += list(row)
		var/skipped = config.copy_effect(pawn, effect, row)
		row["结果"] = skipped || "已复制"
		if(!skipped)
			copied++
		else if(istype(effect, /datum/status_effect/buff) && skipped != "镜像已有同类效果" && skipped != "已经到期")
			if(row["部分模拟"])
				simulated++
			differences |= "[title]（[skipped]）"
	mirror_opening_report["复制成功"] = copied
	mirror_opening_report["部分模拟"] = simulated
	mirror_opening_report["跳过"] = length(effects) - copied - simulated
	// 属性、装备和持械技能全部落定后，再由原生公式计算两个上限并按满状态开战。
	pawn.updatehealth()
	pawn.stamina = 0
	pawn.update_energy()
	pawn.energy = pawn.max_energy
	pawn.update_stamina()
	pawn.update_move_intent_slowdown()
	mirror_opening_report["开场上限"] = list("人偶精力" = pawn.max_energy, "挑战者精力" = target.max_energy, "人偶耐力" = pawn.max_stamina, "挑战者耐力" = target.max_stamina)
	for(var/id in MOBSTATS)
		var/label = get_stat_display_name(id)
		attributes[label] = list("配置" = config.base_value(id), "挑战者" = target.get_stat(id), "人偶" = pawn.get_stat(id), "差值" = pawn.get_stat(id) - target.get_stat(id))
		if(target.get_stat(id) != pawn.get_stat(id))
			differences |= "[label] [target.get_stat(id)]→[pawn.get_stat(id)][(id in config.manual_stats) ? "（手调）" : ""]"
	for(var/id in config.skills)
		var/path = text2path(id)
		if(!ispath(path, /datum/skill/combat) && path != /datum/skill/misc/athletics && path != /datum/skill/magic/arcane)
			continue
		if(pawn.get_skill_level(path) != target.get_skill_level(path))
			var/datum/skill/skill = GetSkillRef(path)
			differences |= "[skill.name] [target.get_skill_level(path)]→[pawn.get_skill_level(path)][(id in config.manual_skills) ? "（手调）" : ""]"
	for(var/id in config.trait_choices)
		if(!!HAS_TRAIT(target, id) != !!HAS_TRAIT(pawn, id))
			differences |= "[get_rogue_trait_display(id)]（人偶[HAS_TRAIT(pawn, id) ? "持有" : "未持有"]）"
	var/list/weapons = config.weapon_diagnostics(pawn)
	mirror_opening_report["武器与握法"] = weapons
	for(var/hand in weapons)
		var/list/weapon = weapons[hand]
		if(weapon["槽位"] == "按快照" && length(weapon["缺失意图"]))
			differences |= "[hand]缺少[jointext(weapon["缺失意图"], "、")]"
	mirror_opening_report["倒计时装备变化"] = synced_slots || list()
	mirror_opening_report["未复制"] = config.omissions.Copy()
	var/list/slots = z121_practice_slots()
	var/list/equipment = list()
	for(var/key in config.manual_slots)
		equipment[slots[key]] = config.equipment[key] ? "手动指定" : "手动留空"
	for(var/key in config.using_copy)
		var/datum/z121_mirror_gear/entry = config.gear[key]
		var/obj/item/item = issued_slots[key]
		if(QDELETED(item))
			equipment[slots[key]] = "开战时装备已失效"
			differences |= "[slots[key]]装备已失效"
			continue
		var/list/details = entry.diagnostics(item)
		if(details["差异"] && details["差异"] != "无")
			differences |= "[slots[key]] · [details["差异"]]"
		if(text2num(key) < 0 && (entry.alt_grip_type != item.current_alt_grip?.type || !!entry.two_handed != !!item.wielded))
			differences |= "[slots[key]]握法有变化"
		var/list/applied = entry.applied_stats(item, pawn)
		if(length(applied))
			var/list/bonuses = list()
			for(var/id in applied)
				bonuses[get_stat_display_name(id)] = applied[id]
			details["实际装备加成"] = bonuses
		equipment[slots[key]] = details
	mirror_opening_report["全身装备"] = equipment
	// 匿名记录不包含能反推出职业的专属法术名称。只向本场挑战者列出其自己的法术。
	var/list/spells = list()
	for(var/datum/spell as anything in ((target.mind?.spell_list || list()) | (target.mob_spell_list || list())))
		var/title
		if(istype(spell, /obj/effect/proc_holder/spell))
			var/obj/effect/proc_holder/spell/legacy = spell
			title = initial(legacy.name)
		else if(istype(spell, /datum/action/cooldown/spell))
			var/datum/action/cooldown/spell/action = spell
			title = initial(action.name)
		if(title)
			spells |= title
	if(length(spells))
		differences += "近战人偶不主动施放角色法术（[length(spells)] 种）"
		to_chat(target, span_notice("不主动施放的法术有[html_encode(jointext(spells, "、"))]。"))
	if(length(differences))
		to_chat(target, span_notice("镜像健康出战，保留手调配置。开场差异（你 → 人偶）[html_encode(jointext(differences, "；"))]。"))
