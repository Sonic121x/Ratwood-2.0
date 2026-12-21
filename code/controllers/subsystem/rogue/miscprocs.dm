/// DEFINITIONS ///
#define CLERIC_ORI -1
#define CLERIC_T0 0
#define CLERIC_T1 1
#define CLERIC_T2 2
#define CLERIC_T3 3
#define CLERIC_T4 4

#define CLERIC_REQ_0 0
#define CLERIC_REQ_1 250
#define CLERIC_REQ_2 400
#define CLERIC_REQ_3 750
#define CLERIC_REQ_4 1000

#define CLERIC_REGEN_DEVOTEE 0.3
#define CLERIC_REGEN_WEAK 0.1 //Would be better to just do away with devotion entirely, but oh well.
#define CLERIC_REGEN_MINOR 0.5
#define CLERIC_REGEN_MAJOR 0.8
#define CLERIC_REGEN_WITCH 1.5
#define CLERIC_REGEN_ABSOLVER 5

// Cleric Holder Datums

/datum/devotion
	/// Mob that owns this datum
	var/mob/living/carbon/human/holder
	/// Patron this holder is for
	var/datum/patron/patron
	/// Current devotion we are holding
	var/devotion = 0
	/// Maximum devotion we can hold at once
	var/max_devotion = CLERIC_REQ_1
	/// Current progression (experience)
	var/progression = 0
	/// Maximum progression (experience) we can achieve
	var/max_progression = CLERIC_REQ_4
	/// Current spell tier, basically
	var/level = CLERIC_T0
	/// Last spell tier, to prevent duplicating miracles
	var/last_level = null
	/// How much devotion is gained per process call
	var/passive_devotion_gain = 0
	/// How much progression is gained per process call
	var/passive_progression_gain = 0
	/// How much devotion is gained per prayer cycle
	var/prayer_effectiveness = 2
	/// Spells we have granted thus far
	var/list/granted_spells
	///suppress granting miracles updating from devotion level up
	var/suppress_grants = FALSE
	/// Whether or not we can progress devotion spells
	var/able_to_progress = TRUE
	/// Whether the prompt is active
	var/path_choice_prompt = FALSE

/datum/devotion/New(mob/living/carbon/human/holder, datum/patron/patron)
	. = ..()
	src.holder = holder
	holder?.devotion = src
	src.patron = patron
	holder?.hud_used?.initialize_bloodpool()
	holder?.hud_used?.bloodpool.set_fill_color("#3C41A4")
	if (patron.type == /datum/patron/inhumen/zizo || patron.type == /datum/patron/divine/necra)
		ADD_TRAIT(holder, TRAIT_DEATHSIGHT, "devotion")

/datum/devotion/Destroy(force)
	. = ..()
	if (holder && istype(patron) && (patron.type == /datum/patron/inhumen/zizo || patron.type == /datum/patron/divine/necra))
		REMOVE_TRAIT(holder, TRAIT_DEATHSIGHT, "devotion")
	holder?.hud_used?.shutdown_bloodpool()
	holder?.devotion = null
	holder = null
	patron = null
	granted_spells = null
	STOP_PROCESSING(SSobj, src)

/datum/devotion/process()
	if(!passive_devotion_gain && !passive_progression_gain)
		return PROCESS_KILL
	var/devotion_multiplier = 1
	if(holder?.mind)
		devotion_multiplier += (holder.get_skill_level(/datum/skill/magic/holy) / SKILL_LEVEL_LEGENDARY)
	update_devotion((passive_devotion_gain * devotion_multiplier), (passive_progression_gain * devotion_multiplier), silent = TRUE)

/datum/devotion/proc/check_devotion(obj/effect/proc_holder/spell/spell)
	if(devotion - spell.devotion_cost < 0)
		return FALSE
	return TRUE

/datum/devotion/proc/update_devotion(dev_amt, prog_amt, silent = FALSE)
	devotion = clamp(devotion + dev_amt, 0, max_devotion)
	holder?.hud_used?.bloodpool?.name = "虔诚：[devotion]"
	holder?.hud_used?.bloodpool?.desc = "虔诚：[devotion]/[max_devotion]"
	if(devotion <= 0)
		holder?.hud_used?.bloodpool?.set_value(0, 1 SECONDS)
	else
		holder?.hud_used?.bloodpool?.set_value((100 / (max_devotion / devotion)) / 100, 1 SECONDS)
	//Max devotion limit
	if((devotion >= max_devotion) && !silent)
		to_chat(holder, span_warning("我的虔诚已达到上限……"))
	if(!prog_amt) // no point in the rest if it's just an expenditure
		return TRUE
	if(!able_to_progress)
		return TRUE
	progression = clamp(progression + prog_amt, 0, max_progression)
	switch(level)
		if(CLERIC_T0)
			if(progression >= CLERIC_REQ_1)
				level = CLERIC_T1
		if(CLERIC_T1)
			if(progression >= CLERIC_REQ_2)
				level = CLERIC_T2
		if(CLERIC_T2)
			if(progression >= CLERIC_REQ_3)
				level = CLERIC_T3
		if(CLERIC_T3)
			if(progression >= CLERIC_REQ_4)
				level = CLERIC_T4
	if(!holder?.mind)
		return FALSE
	if(level != last_level)
		try_add_spells(silent = silent)
		last_level = level
	return TRUE

/datum/devotion/proc/_grant_all_patron_miracles_direct(mob/living/carbon/human/H, max_tier = null)
	if(!H || !H.mind || !H.patron)
		return

	if(length(H.patron.miracles))
		for(var/spell_type in H.patron.miracles)
			if(!ispath(spell_type, /obj/effect/proc_holder/spell))
				continue
			if(!isnull(max_tier) && H.patron.miracles[spell_type] > max_tier)
				continue
			if(H.mind.has_spell(spell_type))
				continue

			var/obj/effect/proc_holder/spell/newspell = new spell_type
			if(newspell)
				H.mind.AddSpell(newspell, H)

	if(length(H.patron.traits_tier))
		for(var/trait in H.patron.traits_tier)
			if(!isnull(max_tier) && H.patron.traits_tier[trait] > max_tier)
				continue
			ADD_TRAIT(H, trait, TRAIT_MIRACLE)

/datum/devotion/proc/_is_clergy_radical(mob/living/carbon/human/H) //yes i know
	if(!H)
		return FALSE
	return HAS_TRAIT(H, TRAIT_CLERGYRADICAL)

/datum/devotion/proc/_is_learnmiracle_eligible(mob/living/carbon/human/H) //yes i know
	if(!H || !H.mind)
		return FALSE
	return HAS_TRAIT(H, TRAIT_CLERGYRADICAL)

/datum/devotion/proc/try_add_spells(silent = FALSE)
	if(!holder?.mind || !patron)
		return FALSE
	if(_is_clergy_radical(holder))
		return FALSE
	if(suppress_grants)
		return FALSE
	if(istype(patron, /datum/patron/divine/abyssor) && level >= CLERIC_T1)
		if(HAS_TRAIT(holder, TRAIT_INK_AFFINITY))
			grant_paint_miracles(patron, silent)
			able_to_progress = FALSE
		else if(!path_choice_prompt)
			path_choice_prompt = TRUE
			handle_abyssor_paths(silent)
	else
		allocate_standard_miracles(silent)

	if(length(patron?.traits_tier)) // 自定义修改：保留无信仰角色的空值保护。
		for(var/trait in patron.traits_tier)
			var/required_tier = patron.traits_tier[trait]
			if(required_tier <= level)
				if(!silent)
					to_chat(holder, span_boldnotice("我解锁了新的特质：[get_rogue_trait_display(trait)]"))
				ADD_TRAIT(holder, trait, TRAIT_MIRACLE)

/datum/devotion/proc/allocate_standard_miracles(silent = FALSE)
	if(!patron || !holder?.mind)
		return
	for(var/spell_type in patron.miracles)
		var/required_tier = patron.miracles[spell_type]
		if(required_tier > level || holder.mind.has_spell(spell_type))
			continue

		var/datum/newspell = new spell_type
		if(!newspell)
			continue
		if(istype(patron, /datum/patron/divine/xylix) && istype(newspell, /obj/effect/proc_holder/spell))
			var/obj/effect/proc_holder/spell/old_spell = newspell
			if(old_spell.miracle)
				old_spell.mute_allowed = TRUE
		if(!silent)
			to_chat(holder, span_boldnotice("我解锁了新的法术：[newspell]"))
		holder.mind.AddSpell(newspell, holder)
		LAZYADD(granted_spells, newspell)

/datum/devotion/proc/handle_abyssor_paths(silent = FALSE)
	if(!holder || !holder.mind || !patron)
		return

	var/choice
	if(HAS_TRAIT(holder, TRAIT_INK_AFFINITY))
		choice = "Path of the Painter (support)"
		if(!silent)
			to_chat(holder, span_boldnotice("天生的颜料亲和引你踏上了绘梦之道。"))
	else
		choice = input_translation_choice(holder, "选择你在深海之父座下的修行之道。", "深海的呼唤", list("Path of the Dreamer (offense)", "Path of the Painter (support)"))
		if(!choice)
			choice = "Path of the Dreamer (offense)"

	switch(choice)
		if("Path of the Painter (support)")
			grant_paint_miracles(patron, silent)
			able_to_progress = FALSE
			ADD_TRAIT(holder, TRAIT_INK_AFFINITY, ROUNDSTART_TRAIT)
		if("Path of the Dreamer (offense)")
			if(!silent)
				to_chat(holder, span_boldnotice("你选择了梦者之道。你的心神沉入波涛之下。"))
			if(!HAS_TRAIT(holder, TRAIT_HERESIARCH))
				ADD_TRAIT(holder, TRAIT_INK_AFFINITY, ROUNDSTART_TRAIT)
			allocate_standard_miracles(silent)
			able_to_progress = FALSE

/datum/devotion/proc/grant_paint_miracles(datum/patron/divine/abyssor/abyssor, silent = FALSE)
	if(!abyssor || !holder?.mind)
		return
	for(var/spell_type in abyssor.paint_miracles)
		var/required_tier = abyssor.paint_miracles[spell_type]
		if(required_tier > level || holder.mind.has_spell(spell_type))
			continue

		var/datum/new_spell = new spell_type
		if(!silent)
			to_chat(holder, span_boldnotice("你解锁了绘梦奇迹：[new_spell]"))
		holder.mind.AddSpell(new_spell, holder)
		LAZYADD(granted_spells, new_spell)


//The main proc that distributes all the needed devotion tweaks to the given class.
//cleric_tier 		- The cleric tier that the holder will get spells of immediately.
//passive_gain 		- Passive devotion gain, if any, will begin processing this datum.
//devotion_limit	- The CLERIC_REQ max_devotion and max_progression will be set to. Devotee overrides this with its own value!
//start_maxed		- Whether this class starts out with all devotion maxed. Mostly used by Acolytes & Priests to spawn with everything.

/datum/devotion/proc/grant_miracles(mob/living/carbon/human/H, cleric_tier = CLERIC_T0, passive_gain = 0, devotion_limit, start_maxed = FALSE)
	if(!H || !H.mind || !patron)
		return
	level = cleric_tier
	if(devotion_limit)
		max_devotion = devotion_limit
		max_progression = devotion_limit
	if(passive_gain)
		passive_devotion_gain = passive_gain
		passive_progression_gain = passive_gain
		START_PROCESSING(SSobj, src)
	if(start_maxed)
		max_devotion = CLERIC_REQ_4
		devotion = max_devotion
		update_devotion(max_devotion, CLERIC_REQ_4, silent = TRUE)
	else
		update_devotion(50, 50, silent = TRUE)
	add_verb(H, list(/mob/living/carbon/human/proc/devotionreport, /mob/living/carbon/human/proc/clericpray))

	if(_is_learnmiracle_eligible(H))
		var/miracle_menu_path = text2path("/obj/effect/proc_holder/spell/self/learnmiracle")
		if(miracle_menu_path)
			if(!H.mind.has_spell(miracle_menu_path))
				var/obj/effect/proc_holder/spell/L = new miracle_menu_path
				if(L)
					H.mind.AddSpell(L, H)

// Debug verb
/mob/living/carbon/human/proc/devotionchange()
	set name = "（调试）调整虔诚"
	set category = "Admin.Special"

	if(!devotion)
		return FALSE

	var/changeamt = input(src, "我的虔诚为 [devotion.devotion]。要调整多少？", "调整虔诚") as null|num
	if(!changeamt)
		return FALSE
	devotion.update_devotion(changeamt)
	return TRUE

/mob/living/carbon/human/proc/devotionreport()
	set name = "查看虔诚"
	set category = "RoleUnique.Cleric"

	if(!devotion)
		return FALSE

	to_chat(src,"我的虔诚为 [devotion.devotion]。")
	return TRUE

/mob/living/carbon/human/proc/clericpray()
	set name = "神圣祈祷"
	set category = "RoleUnique.Cleric"

	if(!devotion)
		return FALSE

	if (HAS_TRAIT(src, TRAIT_WITCH))
		to_chat(src, span_warning("我何须祈祷？无论我的守护神是否赞同，我的力量都来自古老之道。"))
		return FALSE

	var/prayersesh = 0
	visible_message("[src]低下头，向诸神祈祷。", "我低下头，向[devotion.patron.name]祈祷。")
	for(var/i in 1 to 50)
		if(devotion.devotion >= devotion.max_devotion)
			to_chat(src, span_warning("我的虔诚已达到上限……"))
			break
		if(!do_after(src, 30))
			break
		var/devotion_multiplier = 1
		if(mind)
			devotion_multiplier += (get_skill_level(/datum/skill/magic/holy) / SKILL_LEVEL_LEGENDARY)
		var/prayer_effectiveness = round(devotion.prayer_effectiveness * devotion_multiplier)
		devotion.update_devotion(prayer_effectiveness, prayer_effectiveness)
		prayersesh += prayer_effectiveness
	visible_message("[src]结束了祈祷。", "我结束了祈祷。")
	to_chat(src, "<font color='purple'>我的虔诚增加了 [prayersesh]！</font>")
	return TRUE

/mob/living/carbon/human/proc/reset_clergy_devotion(cleric_tier, passive_gain, start_maxed = FALSE, devotion_limit = CLERIC_REQ_4)
	if(!mind || !patron)
		return FALSE
	var/datum/devotion/D = devotion
	if(D)
		if(length(D.granted_spells))
			for(var/datum/granted_spell in D.granted_spells)
				mind.RemoveSpell(granted_spell)
		STOP_PROCESSING(SSobj, D)
		D.patron = patron
		D.devotion = 0
		D.max_devotion = CLERIC_REQ_1
		D.progression = 0
		D.max_progression = CLERIC_REQ_4
		D.level = CLERIC_T0
		D.last_level = null
		D.passive_devotion_gain = 0
		D.passive_progression_gain = 0
		D.granted_spells = null
		D.suppress_grants = FALSE
		D.able_to_progress = TRUE
		D.path_choice_prompt = FALSE
	else
		D = new /datum/devotion(src, patron)
	D.grant_miracles(src, cleric_tier = cleric_tier, passive_gain = passive_gain, devotion_limit = devotion_limit, start_maxed = start_maxed)
	return TRUE

/mob/living/carbon/human/proc/changevoice()
	set name = "更改第二种声音（仅限一次！）"
	set category = "IC"

	var/newcolor = input(src, "选择角色第二种声音的颜色：", "美德","#a0a0a0") as color|null
	if(newcolor)
		second_voice = sanitize_hexcolor(newcolor)
		remove_verb(src, /mob/living/carbon/human/proc/changevoice)
		return TRUE
	else
		return FALSE

/mob/living/carbon/human/proc/swapvoice()
	set name = "切换声音"
	set category = "IC"

	if(!second_voice)
		to_chat(src, span_info("我还没有选定第二种声音。"))
		return FALSE
	if(voice_color != second_voice)
		original_voice = voice_color
		voice_color = second_voice
		to_chat(src, span_info("我切换到了第二种声音。"))
	else
		voice_color = original_voice
		to_chat(src, span_info("我恢复了原本的声音。"))
	return TRUE

/mob/living/carbon/human/proc/toggleblindness()
	set name = "切换色盲视觉"
	set category = "IC"

	if(!get_client_color(/datum/client_colour/monochrome))
		add_client_colour(/datum/client_colour/monochrome)
	else
		remove_client_colour(/datum/client_colour/monochrome)

/mob/living/carbon/human/proc/togglecombatawareness()
	set name = "切换战斗感知"
	set category = "RoleUnique.Virtue"

	if(HAS_TRAIT(src, TRAIT_COMBAT_AWARE))
		REMOVE_TRAIT(src, TRAIT_COMBAT_AWARE, TRAIT_VIRTUE)
	else
		ADD_TRAIT(src, TRAIT_COMBAT_AWARE, TRAIT_VIRTUE)
	to_chat(src, "现在我会看到[HAS_TRAIT(src, TRAIT_COMBAT_AWARE) ? "更多" : "更少"]战斗信息。")

/mob/living/carbon/human/proc/toggle_descriptors()
	set name = "切换身份隐匿"
	set category = "RoleUnique.Virtue"

	if(HAS_TRAIT_FROM(src, TRAIT_ANONYMOUS, GUARDED_TRAIT))
		REMOVE_TRAIT(src, TRAIT_ANONYMOUS, GUARDED_TRAIT)
	else if(!HAS_TRAIT(src, TRAIT_GUARD_RAISED))
		to_chat(src, span_warning("我必须先对他人保持戒备。"))
		return
	else
		ADD_TRAIT(src, TRAIT_ANONYMOUS, GUARDED_TRAIT)
	to_chat(src, "我的身份特征[HAS_TRAIT(src, TRAIT_ANONYMOUS) ? "已被隐藏" : "不再隐藏"]。")

/mob/living/carbon/human/proc/toggle_guarded()
	set name = "切换戒备"
	set category = "RoleUnique.Virtue"

	if(HAS_TRAIT_FROM(src, TRAIT_GUARD_RAISED, GUARDED_TRAIT))
		REMOVE_TRAIT(src, TRAIT_GUARD_RAISED, GUARDED_TRAIT)
		REMOVE_TRAIT(src, TRAIT_ANONYMOUS, GUARDED_TRAIT)
	else
		ADD_TRAIT(src, TRAIT_GUARD_RAISED, GUARDED_TRAIT)
	to_chat(src, "我对他人[HAS_TRAIT(src, TRAIT_GUARD_RAISED) ? "提高了" : "放下了"]戒备。")

/mob/living/carbon/human/proc/on_guarded_gained(datum/source)
	SIGNAL_HANDLER
	ADD_TRAIT(src, TRAIT_GUARD_RAISED, GUARDED_TRAIT)
	add_verb(src, list(/mob/living/carbon/human/proc/toggle_guarded, /mob/living/carbon/human/proc/toggle_descriptors, /mob/living/carbon/human/proc/emote_ffsalute))

/mob/living/carbon/human/proc/on_guarded_lost(datum/source)
	SIGNAL_HANDLER
	REMOVE_TRAIT(src, TRAIT_GUARD_RAISED, GUARDED_TRAIT)
	REMOVE_TRAIT(src, TRAIT_ANONYMOUS, GUARDED_TRAIT)
	remove_verb(src, list(/mob/living/carbon/human/proc/toggle_guarded, /mob/living/carbon/human/proc/toggle_descriptors))
	if(!HAS_TRAIT(src, TRAIT_XYLIX))
		remove_verb(src, /mob/living/carbon/human/proc/emote_ffsalute)

/proc/guarded_roll(chance, mob/living/subject)
	if(!HAS_TRAIT(subject, TRAIT_GUARD_RAISED))
		return chance
	return clamp(round(chance + rand(-20, 20)), 0, 100)

/mob/living/carbon/human/proc/get_voice_color()
	return voicecolor_override || voice_color

/mob/living/carbon/human/proc/on_anonymous_changed(datum/source)
	SIGNAL_HANDLER
	voicecolor_override = HAS_TRAIT(src, TRAIT_ANONYMOUS) ? "A0A0A0" : null

GLOBAL_LIST_EMPTY(miracle_tiers)

/proc/get_miracle_tier(miracle_type)
	if(!length(GLOB.miracle_tiers))
		for(var/patron_key in GLOB.patronlist)
			var/datum/patron/patron = GLOB.patronlist[patron_key]
			if(!islist(patron.miracles))
				continue
			for(var/mtype in patron.miracles)
				var/tier = patron.miracles[mtype]
				if(isnull(GLOB.miracle_tiers[mtype]) || tier < GLOB.miracle_tiers[mtype])
					GLOB.miracle_tiers[mtype] = tier
	return GLOB.miracle_tiers[miracle_type]
