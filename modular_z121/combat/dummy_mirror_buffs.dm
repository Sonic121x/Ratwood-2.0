// 常驻特性采样与开场状态采样共用同一套来源判定。通用来源必须同时匹配状态和特性，
// 否则拥有一个魔法状态就会把其他法术、装备甚至职业授予的特性一起带走。
/datum/z121_practice_config/combat_dummy/mirror/proc/effect_sources(datum/status_effect/effect, trait_id)
	var/list/sources = list(TRAIT_STATUS_EFFECT(effect.id), REF(effect), effect, effect.id)
	var/static/list/shared = list(
		/datum/status_effect/buff/group_darkvision = list(TRAIT_DARKVISION = MAGIC_TRAIT),
		/datum/status_effect/buff/darkvision = list(TRAIT_DARKVISION = MAGIC_TRAIT),
		/datum/status_effect/buff/nitevision = list(TRAIT_NITEVISION = MAGIC_TRAIT),
		/datum/status_effect/buff/fortitude = list(TRAIT_FORTITUDE = MAGIC_TRAIT),
		/datum/status_effect/buff/group_fortitude = list(TRAIT_FORTITUDE = MAGIC_TRAIT),
		/datum/status_effect/buff/featherfall = list(TRAIT_NOFALLDAMAGE2 = MAGIC_TRAIT),
		/datum/status_effect/buff/song/fervor = list(TRAIT_GUIDANCE = MAGIC_TRAIT),
		/datum/status_effect/buff/second_chance = list(TRAIT_CRITICAL_RESISTANCE = MAGIC_TRAIT, TRAIT_NOPAINSTUN = MAGIC_TRAIT),
		/datum/status_effect/buff/arcyne_barrier = list(TRAIT_ANTIMAGIC = MAGIC_TRAIT, TRAIT_SPELL_DISPERSION = MAGIC_TRAIT),
		/datum/status_effect/buff/order/brotherhood = list(TRAIT_NOPAIN = MAGIC_TRAIT),
		/datum/status_effect/buff/order/heartfelt/forheartfelt = list(TRAIT_NOPAIN = MAGIC_TRAIT),
		/datum/status_effect/buff/order/onfeet = list(TRAIT_NOPAIN = TRAIT_GENERIC),
		/datum/status_effect/debuff/order/heartfelt/focustarget = list(TRAIT_CRITICAL_WEAKNESS = TRAIT_GENERIC),
		/datum/status_effect/buff/journey_end = list(TRAIT_FORTITUDE = TRAIT_GENERIC),
		/datum/status_effect/buff/journey_end_final = list(TRAIT_FORTITUDE = TRAIT_GENERIC, TRAIT_GUIDANCE = TRAIT_GENERIC, TRAIT_HARDDISMEMBER = INNATE_TRAIT),
		/datum/status_effect/buff/berserk_rush = list(TRAIT_HARDDISMEMBER = INNATE_TRAIT, TRAIT_STRONGKICK = INNATE_TRAIT),
		/datum/status_effect/buff/dragonhide = list(TRAIT_FIRE_RESIST = TRAIT_GENERIC),
		/datum/status_effect/buff/dragonhide/astrata = list(TRAIT_FIRE_RESIST = TRAIT_GENERIC),
		/datum/status_effect/infusion/ambush_trait = list(TRAIT_AZURENATIVE = TRAIT_MIRACLE),
		/datum/status_effect/buff/ashen_aril = list(TRAIT_STRENGTH_UNCAPPED = TRAIT_MIRACLE, TRAIT_BEAUTIFUL = TRAIT_MIRACLE, TRAIT_UNSEEMLY = TRAIT_MIRACLE),
		/datum/status_effect/buff/abyssal = list(TRAIT_STRENGTH_UNCAPPED = TRAIT_MIRACLE))
	var/list/grants = shared[effect.type]
	if(grants && grants[trait_id])
		sources |= grants[trait_id]
	return sources

// 从实际生效值取样。抽奖、潜行与按昼夜或战斗姿态生效的状态自行记账。
/datum/z121_practice_config/combat_dummy/mirror/proc/effect_stats(datum/status_effect/effect)
	var/list/modifiers = effect.effectedstats
	if(istype(effect, /datum/status_effect/buff/victory_glow))
		var/datum/status_effect/buff/victory_glow/glow = effect
		modifiers = glow.combat_active ? glow.combat_stats : null
	else if(istype(effect, /datum/status_effect/buff/gift_of_the_sun))
		var/datum/status_effect/buff/gift_of_the_sun/sun = effect
		modifiers = sun.bonus_active ? sun.sun_stats : null
	else if(istype(effect, /datum/status_effect/wheel))
		var/datum/status_effect/wheel/wheel = effect
		modifiers = list(STATKEY_LCK = wheel.wheeleffect)
	else if(istype(effect, /datum/status_effect/buff/stagehands_silence))
		var/datum/status_effect/buff/stagehands_silence/quiet = effect
		modifiers = quiet.speed_bonus_applied ? list(STATKEY_SPD = 1) : null
	var/list/result = list()
	if(islist(modifiers))
		for(var/stat in MOBSTATS)
			if(isnum(modifiers[stat]))
				result[stat] = modifiers[stat]
	return result

// 编辑稿保存扣除所有装备与状态后的基础值。读不到某一属性时，仅该项回退至 10。
/datum/z121_practice_config/combat_dummy/mirror/proc/base_attributes(mob/living/carbon/human/body)
	var/list/values = list()
	for(var/id in MOBSTATS)
		try
			if(!isnum(body.get_stat(id)))
				continue
			var/total = z121_stat_total(body, id)
			if(isnum(total))
				values[id] = total
		catch(var/exception/problem)
			read_failure(get_stat_display_name(id), problem)
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		if(QDELETED(entry) || !islist(entry.stat_bonus))
			continue
		for(var/id in values)
			if(isnum(entry.stat_bonus[id]))
				values[id] -= entry.stat_bonus[id]
	for(var/datum/status_effect/effect in body.status_effects)
		if(QDELETED(effect) || effect.owner != body)
			continue
		try
			var/list/modifiers = effect_stats(effect)
			for(var/id in modifiers)
				if(id in values)
					values[id] -= modifiers[id]
		catch(var/exception/problem)
			read_failure("状态属性", problem)
	for(var/id in MOBSTATS)
		if(!(id in values))
			values[id] = 10
			omissions |= "[get_stat_display_name(id)]无法读取，基础值使用 10。"
		var/display_value = clamp(round(values[id]), 1, 20)
		base_offsets[id] = values[id] - display_value
		values[id] = display_value
	return values

// 有外部依赖的状态只重现其战斗效果，不调用原施法者和场外对象。
// effect_stats 已经取得上下限裁过的实际值，重放时再次裁剪会令不同到期顺序产生偏差。
/datum/status_effect/z121_mirror_bonus
	id = "z121_mirror_bonus"
	alert_type = null
	tick_interval = INFINITY
	var/list/granted_traits
	var/move_modifier = 1

/datum/status_effect/z121_mirror_bonus/on_creation(mob/living/new_owner, list/bonus, remaining, list/granted, modifier)
	id = "z121_mirror_bonus_[REF(src)]"
	effectedstats = bonus.Copy()
	granted_traits = granted.Copy()
	move_modifier = modifier
	duration = remaining
	needs_processing = remaining != -1
	return ..()

/datum/status_effect/z121_mirror_bonus/on_apply()
	for(var/stat in effectedstats)
		z121_stat_delta(owner, stat, effectedstats[stat])
	for(var/trait_id in granted_traits)
		ADD_TRAIT(owner, trait_id, TRAIT_STATUS_EFFECT(id))
	return TRUE

/datum/status_effect/z121_mirror_bonus/on_remove()
	for(var/trait_id in granted_traits)
		REMOVE_TRAIT(owner, trait_id, TRAIT_STATUS_EFFECT(id))
	for(var/stat in effectedstats)
		z121_stat_delta(owner, stat, -effectedstats[stat])

/datum/status_effect/z121_mirror_bonus/nextmove_modifier()
	return move_modifier

// 原生灵感修正在查询生产与工艺技能时叠加。人偶无客户端，不会走玩家的压力超时流程。
/mob/living/carbon/human/species/z121_practice/combat_dummy
	var/list/mirror_inspiration

/mob/living/carbon/human/species/z121_practice/combat_dummy/get_inspirational_bonus()
	. = ..()
	for(var/list/bonus in mirror_inspiration)
		if(bonus[1] > world.time)
			. += bonus[2]

// 精确匹配，不自动信任子类。只复制接收者自己持有的独立效果，绝不复制施法、
// 演奏、装备组件、阵营/契约、一次性触发器或全身状态列表。
/datum/z121_practice_config/combat_dummy/mirror/proc/allowed_effect(datum/status_effect/effect)
	var/static/list/allowed = list(
		/datum/status_effect/mood/good, /datum/status_effect/mood/vgood, /datum/status_effect/mood/bad, /datum/status_effect/mood/vbad,
		/datum/status_effect/rust, /datum/status_effect/debuff/enchantmenttriggered, /datum/status_effect/buff/z121_shrink,
		/datum/status_effect/debuff/exposed, /datum/status_effect/debuff/vulnerable, /datum/status_effect/debuff/riposted,
		/datum/status_effect/debuff/baited, /datum/status_effect/debuff/baitcd, /datum/status_effect/debuff/bindcd,
		/datum/status_effect/debuff/feintcd, /datum/status_effect/debuff/clashcd, /datum/status_effect/debuff/strikecd,
		/datum/status_effect/debuff/specialcd, /datum/status_effect/debuff/yeetcd, /datum/status_effect/debuff/staggered,
		/datum/status_effect/debuff/magical_blindness, /datum/status_effect/debuff/zizo_misfortune,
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

/datum/z121_practice_config/combat_dummy/mirror/proc/effect_traits(datum/status_effect/effect)
	var/list/granted = list()
	for(var/trait_id in effect.owner.status_traits)
		var/list/sources = effect.owner.status_traits[trait_id]
		if(istext(trait_id) && islist(sources) && length(sources & effect_sources(effect, trait_id)))
			granted += trait_id
	return granted

/datum/z121_practice_config/combat_dummy/mirror/proc/copy_effect(mob/living/carbon/human/body, datum/status_effect/source, list/row, list/bonus, list/granted, modifier)
	var/remaining = source.duration == -1 ? -1 : source.duration - world.time
	if(source.duration != -1 && remaining <= 0)
		return "已经到期"
	if(body.has_status_effect(source.type))
		return "镜像已有同类效果"
	// 手调过的特性只由本场配置管理，不能由原生回调在到期时撤掉。
	if(!allowed_effect(source) || length(granted & manual_traits))
		granted -= manual_traits
		if(!length(bonus) && !length(granted) && modifier == 1)
			return "没有可独立复现的战斗修正"
		var/datum/status_effect/simulation = body.apply_status_effect(/datum/status_effect/z121_mirror_bonus, bonus, remaining, granted, modifier)
		if(!istype(simulation) || QDELETED(simulation))
			return "无法独立模拟状态"
		var/list/applied_bonus = list()
		for(var/id in simulation.effectedstats)
			applied_bonus[get_stat_display_name(id)] = simulation.effectedstats[id]
		row["实际属性加成"] = applied_bonus
		row["部分模拟"] = TRUE
		return "独立模拟战斗修正及期限"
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
		fresh = body.apply_status_effect(source.type, remaining, isnull(divination.exclusive_group))
	else if(istype(source, /datum/status_effect/debuff/magical_blindness))
		var/datum/status_effect/debuff/magical_blindness/blindness = source
		fresh = body.apply_status_effect(source.type, blindness.effect_strength)
	else if(istype(source, /datum/status_effect/debuff/enchantmenttriggered))
		fresh = body.apply_status_effect(source.type, remaining)
	else
		fresh = body.apply_status_effect(source.type)
	if(!istype(fresh) || QDELETED(fresh) || fresh.owner != body || body.has_status_effect(source.type) != fresh)
		return "原生叠加规则未接受"
	fresh.duration = source.duration
	// 按玩家实际获得的有符号增减量校正本次施加和到期撤回值。单独管理的昼夜、
	// 战斗姿态效果不写入 effectedstats，由其本身的开关结算。
	if(length(fresh.effectedstats))
		var/list/bonuses = list()
		for(var/id in fresh.effectedstats)
			var/applied = fresh.effectedstats[id]
			var/actual = bonus[id] || 0
			if(applied != actual)
				z121_stat_delta(body, id, actual - applied)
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

// 巨化、跃升由施法者的计时器撤销，目标没有可读的到期时间。只跟随开场已有的
// 单一魔法来源结束一次，既不续期，也不把开战后新获得的特性传给人偶。
/datum/z121_practice_round/combat_dummy/proc/on_mirror_spell_end(mob/living/source, id)
	SIGNAL_HANDLER
	UnregisterSignal(source, SIGNAL_REMOVETRAIT(id))
	if(ending || QDELETED(pawn) || !round_mirror || !HAS_TRAIT_FROM(pawn, id, "z121_practice"))
		return
	if(id == TRAIT_BIGGUY && round_mirror.size_trait == id)
		round_mirror.size_trait = null
		round_mirror.apply_size(pawn, id)
	else
		REMOVE_TRAIT(pawn, id, "z121_practice")

// 镜像的配置可以多次使用。临时修正在双方已进入战斗模式后采样一次，报告没有对象引用。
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
	var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
	for(var/id in list(TRAIT_BIGGUY, TRAIT_DEATHBYSNUSNU, TRAIT_ZJUMP))
		if(HAS_TRAIT_FROM(target, id, MAGIC_TRAIT) && length(target.status_traits[id]) == 1 && HAS_TRAIT_FROM(body, id, "z121_practice"))
			RegisterSignal(target, SIGNAL_REMOVETRAIT(id), PROC_REF(on_mirror_spell_end))
	for(var/key in target.stressors)
		var/datum/stressevent/event = target.stressors[key]
		if(!istype(event) || !isnum(event.quality_modifier) || !event.quality_modifier || body.stressors?[key])
			continue
		if(isnum(event.time_added) && isnum(event.timer) && event.time_added + event.timer > world.time)
			LAZYINITLIST(body.mirror_inspiration)
			body.mirror_inspiration += list(list(event.time_added + event.timer, event.quality_modifier))
	for(var/datum/status_effect/effect in target.status_effects)
		if(QDELETED(effect) || effect.owner != target)
			continue
		var/atom/movable/screen/alert/status_effect/alert = effect.alert_type
		var/title = ispath(alert, /atom/movable/screen/alert) ? initial(alert.name) : "无公开名称"
		if(title in MOBSTATS)
			title = get_stat_display_name(title)
		try
			var/list/bonus = config.effect_stats(effect)
			var/list/granted = config.effect_traits(effect)
			var/modifier = effect.nextmove_modifier()
			if(!length(bonus) && !length(granted) && modifier == 1 && !config.allowed_effect(effect))
				continue
			var/list/row = list("名称" = title, "剩余秒数" = effect.duration == -1 ? "无独立时限" : max(0, effect.duration - world.time) / (1 SECONDS))
			var/skipped = config.copy_effect(body, effect, row, bonus, granted, modifier)
			row["结果"] = skipped || "已复制"
			effects += list(row)
			if(!skipped)
				copied++
			else if(row["部分模拟"])
				simulated++
			else if(skipped != "镜像已有同类效果" && skipped != "已经到期")
				differences |= "[title]（[skipped]）"
		catch(var/exception/problem)
			config.read_failure("状态 [title]", problem)
			effects += list(list("名称" = title, "结果" = "读取异常"))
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
		try
			var/source_value = target.get_stat(id)
			var/copied_value = pawn.get_stat(id)
			if(!isnum(source_value) || !isnum(copied_value))
				differences |= "[label]缺少可供核对的数值。"
				continue
			attributes[label] = list("配置" = config.base_value(id), "挑战者" = source_value, "人偶" = copied_value, "差值" = copied_value - source_value)
			if(source_value != copied_value)
				differences |= "[label] [source_value]→[copied_value][(id in config.manual_stats) ? "（手调）" : ""]"
		catch(var/exception/problem)
			config.read_failure("[label]核对", problem)
	for(var/id in config.skills)
		var/path = text2path(id)
		if(!(path in SSskills.all_skills))
			continue
		try
			var/datum/skill/skill = GetSkillRef(path)
			var/source_level = target.skills?.current == target ? target.get_skill_level(path) : SKILL_LEVEL_NONE
			var/copied_level = pawn.get_skill_level(path)
			if(copied_level != source_level)
				differences |= "[skill.name] [source_level]→[copied_level][(id in config.manual_skills) ? "（手调）" : ""]"
		catch(var/exception/problem)
			config.read_failure("技能核对", problem)
	for(var/id in (config.observed_traits | config.trait_choices | config.traits))
		if(!!HAS_TRAIT(target, id) != !!HAS_TRAIT(pawn, id))
			differences |= "[get_rogue_trait_display(id)]（人偶[HAS_TRAIT(pawn, id) ? "持有" : "未持有"]）"
	try
		var/list/weapons = config.weapon_diagnostics(pawn)
		mirror_opening_report["武器与握法"] = weapons
		for(var/hand in weapons)
			var/list/weapon = weapons[hand]
			if(weapon["槽位"] == "按快照" && length(weapon["缺失意图"]))
				differences |= "[hand]缺少[jointext(weapon["缺失意图"], "、")]"
	catch(var/exception/weapon_error)
		config.read_failure("武器与握法核对", weapon_error)
	mirror_opening_report["倒计时装备变化"] = synced_slots || list()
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
		try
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
		catch(var/exception/problem)
			config.read_failure("[slots[key]]装备核对", problem)
	mirror_opening_report["全身装备"] = equipment
	mirror_opening_report["未复制"] = config.omissions.Copy()
	differences |= config.omissions
	if(length(differences))
		to_chat(target, span_notice("镜像健康出战，保留手调配置。开场差异（你 → 人偶）[html_encode(jointext(differences, "；"))]。"))
