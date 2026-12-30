/datum/qingyun_covenant
	// 顺序与六次突破一致。客户端只提交境界和该境界内的短标识。
	var/static/list/inheritance_steps = list(
		TRAIT_STEELHEARTED,
		list("breath" = /datum/action/cooldown/spell/z121/qingyun/breath, "sight" = /datum/action/cooldown/spell/z121/qingyun/sight),
		TRAIT_DODGEEXPERT,
		list("bind_wind" = /datum/action/cooldown/spell/z121/qingyun/bind_wind, "repel" = /datum/action/cooldown/spell/z121/qingyun/repel),
		TRAIT_NOPAINSTUN,
		list("thunder" = /datum/action/cooldown/spell/z121/qingyun/thunder, "renew" = /datum/action/cooldown/spell/z121/qingyun/renew),
	)
	var/static/list/trait_descriptions = list(
		TRAIT_STEELHEARTED = "心如磐石，目睹肢解等血腥场面时不易动摇。",
		TRAIT_DODGEEXPERT = "身轻如燕，穿轻甲或不着甲时更擅长闪避。",
		TRAIT_NOPAINSTUN = "忍痛守心，受伤时不易因剧痛而失去行动能力。",
	)
	var/static/list/senior_stats = list(STATKEY_STR = 2, STATKEY_CON = 2, STATKEY_WIL = 2, STATKEY_SPD = 1, STATKEY_PER = 1, STATKEY_INT = 1)
	var/list/learned_spells = list()

/datum/qingyun_covenant/proc/lesson_pending(rank)
	if(is_senior || !isnum(rank) || rank < 1 || rank > stage || rank != round(rank))
		return FALSE
	var/list/options = inheritance_steps[rank]
	if(!islist(options))
		return FALSE
	for(var/id in options)
		if(options[id] in learned_spells)
			return FALSE
	return TRUE

/datum/qingyun_covenant/proc/inheritance_data()
	var/list/rows = list()
	for(var/rank in 1 to length(inheritance_steps))
		var/step = inheritance_steps[rank]
		var/list/row = list("rank" = rank, "pending" = lesson_pending(rank))
		if(islist(step))
			var/list/spells = list()
			for(var/id in step)
				var/datum/action/cooldown/spell/z121/qingyun/path = step[id]
				spells += list(list(
					"id" = id,
					"name" = initial(path.name),
					"description" = initial(path.desc),
					"cost" = initial(path.primary_resource_cost),
					"cooldown" = initial(path.cooldown_time) / (1 SECONDS),
					"learned" = (path in learned_spells),
				))
			row["spells"] = spells
		else
			row["trait"] = step
			row["description"] = trait_descriptions[step]
		rows += list(row)
	return rows

/datum/qingyun_covenant/proc/learn_inheritance(mob/living/body, rank, id)
	if(!ready(body) || cultivation_suspended || !istext(id) || !lesson_pending(rank))
		return FALSE
	var/list/options = inheritance_steps[rank]
	var/datum/action/cooldown/spell/z121/qingyun/path = options[id]
	if(!path)
		return FALSE
	if(!grant_inherited_spell(body, path))
		to_chat(body, span_warning("这篇心诀尚未参透。选学机会仍在，稍后可再试。"))
		return FALSE
	to_chat(body, span_nicegreen("你已参透「[initial(path.name)]」。即使青云剑不在手中，也能施展此术。"))
	return TRUE

/datum/qingyun_covenant/proc/grant_inherited_spell(mob/living/body, path)
	// 换身时沿用心智上原有的法术实例及其冷却，不能靠重授刷新。
	var/datum/action/cooldown/spell/z121/qingyun/spell = master.get_spell(path, TRUE)
	if(!spell)
		spell = new path(master)
		master.AddSpell(spell, body)
		if(QDELETED(spell) || !(spell in master.spell_list))
			return FALSE
		master.z121_keep_independent_spell(spell)
	else if(spell.owner != body)
		spell.Grant(body)
	if(spell.owner != body)
		return FALSE
	if(!(path in learned_spells))
		learned_spells += path
		spell.build_all_button_icons()
	return TRUE

/datum/qingyun_covenant/proc/sync_inheritance(mob/living/body, remove)
	var/source = "qingyun_[REF(src)]"
	var/list/traits = list()
	if(is_senior)
		for(var/stat_key in senior_stats)
			body.change_stat(stat_key, remove ? 0 : senior_stats[stat_key], "[source]_senior_[stat_key]")
		traits += list(TRAIT_BREADY, TRAIT_GOODTRAINER)
	for(var/rank in 1 to stage)
		var/step = inheritance_steps[rank]
		if(!islist(step))
			traits += step
			continue
		for(var/id in step)
			var/path = step[id]
			if(!is_senior && !(path in learned_spells))
				continue
			if(remove)
				var/datum/action/cooldown/spell/spell = master?.get_spell(path, TRUE)
				if(spell && spell.owner == body)
					spell.Remove(body)
			else if(ishuman(body) && body.mind == master && master.current == body)
				grant_inherited_spell(body, path)
	for(var/trait in traits)
		if(remove)
			REMOVE_TRAIT(body, trait, source)
		else
			ADD_TRAIT(body, trait, source)

/datum/qingyun_covenant/proc/announce_inheritance(mob/living/body)
	var/step = inheritance_steps[stage]
	if(!islist(step))
		to_chat(body, span_nicegreen("宗门传承 · 你领悟了「[step]」。[trait_descriptions[step]]"))
	else if(is_senior)
		var/list/names = list()
		for(var/id in step)
			var/datum/action/cooldown/spell/z121/qingyun/path = step[id]
			if(path in learned_spells)
				names += initial(path.name)
		if(length(names))
			to_chat(body, span_nicegreen("首席真传 · 你已习得「[jointext(names, "」与「")]」。"))
	else
		to_chat(body, span_nicegreen("「[stage_names[stage + 1]]」传承已开启。通过「与青云剑交流」进入「宗门传承」选学一门法术。可稍后再选。"))
	if(stage == 5)
		to_chat(body, span_nicegreen("青云剑已修复如初。自此剑身不惧寻常损伤，剑锋不再因挥击而磨损。"))
