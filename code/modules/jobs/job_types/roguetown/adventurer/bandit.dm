/datum/job/roguetown/bandit //pysdon above there's like THREE bandit.dms now I'm so sorry. This one is latejoin bandits, the one in villain is the antag datum, and the one in the 'antag' folder is an old adventurer class we don't use. Good luck!
	title = "Bandit"; display_title = "自由民"
	flag = BANDIT
	department_flag = WANDERERS
	faction = "Station"
	total_positions = 0
	spawn_positions = 0
	antag_job = TRUE
	allowed_races = RACES_ALL_KINDS
	tutorial = "在你人生的某个节点，你走上了歧路。无论靠的是蛮横杀戮还是狡诈手段，你的恶名都已传遍四方。\
	如今你只是酒馆墙上众多通缉面孔中的一张，是本地人嘴里流传的故事。为了躲开凄惨的下场，你与同伙一同栖身营地。"

	outfit = null
	outfit_female = null

	obsfuscated_job = TRUE

	display_order = JDO_BANDIT
	announce_latejoin = FALSE
	min_pq = 35
	max_pq = null
	round_contrib_points = 5
	quirk_restrictions = list(/datum/quirk/assassintarget)
	allowed_patrons = list(/datum/patron/inhumen/matthios) // Bandits bro, they rob you blind

	advclass_cat_rolls = list(CTAG_BANDIT = 20)
	PQ_boost_divider = 10

	wanderer_examine = TRUE
	advjob_examine = TRUE
	always_show_on_latechoices = FALSE
	job_reopens_slots_on_death = FALSE //no endless stream of bandits, unless the migration waves deem it so
	job_traits = list(TRAIT_SELF_SUSTENANCE, TRAIT_DEATHBYSNUSNU, TRAIT_STEELHEARTED, TRAIT_HERESIARCH)
	same_job_respawn_delay = 1 MINUTES
	cmode_music = 'sound/music/cmode/antag/combat_deadlyshadows.ogg'
	job_subclasses = list(
		/datum/advclass/brigand,
		/datum/advclass/hedgeknight,
		/datum/advclass/iconoclast,
		/datum/advclass/knave,
		/datum/advclass/hedgemage,
		/datum/advclass/sawbones,
		/datum/advclass/sellsword,
		/datum/advclass/pioneer
	)

/datum/job/roguetown/bandit/after_spawn(mob/living/L, mob/M, latejoin = TRUE)
	..()
	if(L)
		var/mob/living/carbon/human/H = L
		if(!H.mind)
			return
		H.ambushable = FALSE
		SSrole_class_handler.bandits_in_round = TRUE // wanted posters report bandit activity for job-spawned bandits too, not just event ones

/datum/outfit/job/roguetown/bandit/pre_equip(mob/living/carbon/human/H)
	. = ..()
	add_verb(H, /mob/proc/haltyell_exhausting)

/datum/outfit/job/roguetown/bandit/post_equip(mob/living/carbon/human/H)
	..()
	if(H.mind)
		var/datum/antagonist/new_antag = new /datum/antagonist/bandit()
		H.mind.add_antag_datum(new_antag)
		H.grant_language(/datum/language/thievescant)
		H.choose_name_popup("BANDIT")
		bandit_select_bounty(H)
		var/datum/antagonist/bandit/bandit_datum = H.mind.has_antag_datum(/datum/antagonist/bandit)
		bandit_datum?.show_briefing(H)

// Changed up proc from Wretch to suit bandits bit more
/proc/bandit_select_bounty(mob/living/carbon/human/H)
	var/wanted = list("Yes", "No")
	var/wanted_choice = input_translation_choice(H, "你是否正被王国通缉？", "你的阅历将让你更加老练", wanted, null, TRUE)
	if(wanted_choice != "Yes") // 自定义修改：未确认通缉时不生成悬赏。
		if(wanted_choice == "No")
			to_chat(H, span_warning("我入伙还不算久。到目前为止，我的罪行尚未引起注意，但也因此缺了些历练。"))
		return null // 自定义修改：中断选择时不赋予通缉特性。
	var/bounty_poster = input_bandit_bounty_poster(H)
	var/bounty_severity = bounty_poster ? input_translation_choice(H, "你的恶名有多响？", "悬赏金额", list("Small Game", "Highwayman", "Realm Boogeyman"), null, TRUE) : null // 自定义修改：确认发布者后按原始键选择金额档位，避免最高档落入默认区间。
	if(!bounty_severity) return null // 自定义修改：不登记未完成的悬赏。
	ADD_TRAIT(H, TRAIT_KNOWNCRIMINAL, TRAIT_GENERIC) // 自定义修改：在选齐发布者和金额档位后确认通缉。
	var/race = H.dna.species
	var/gender = H.gender
	var/list/d_list = H.get_mob_descriptors()
	var/descriptor_height = build_coalesce_description_nofluff(d_list, H, list(MOB_DESCRIPTOR_SLOT_HEIGHT), "%DESC1%")
	var/descriptor_body = build_coalesce_description_nofluff(d_list, H, list(MOB_DESCRIPTOR_SLOT_BODY), "%DESC1%")
	var/descriptor_voice = build_coalesce_description_nofluff(d_list, H, list(MOB_DESCRIPTOR_SLOT_VOICE), "%DESC1%")
	var/bounty_total = rand(200, 600)
	var/my_crime = input(H, "你的罪名是什么？", "罪名") as text|null
	if (!my_crime)
		my_crime = "劫掠"
	switch(bounty_severity)
		if("Small Game")
			bounty_total = rand(200, 300)
		if("Highwayman")
			bounty_total = rand(300, 400)
		if("Realm Boogeyman")
			bounty_total = rand(500, 600)
	if(bounty_severity == "Small Game")
		add_bounty_obscure(H.real_name, race, gender, descriptor_height, descriptor_body, descriptor_voice, bounty_total, TRUE, my_crime, bounty_poster)
	else if(bounty_severity == "Highwayman")
		add_bounty_noface(H.real_name, race, gender, descriptor_height, descriptor_body, descriptor_voice, bounty_total, TRUE, my_crime, bounty_poster)
	else
		add_bounty(H.real_name, race, gender, descriptor_height, descriptor_body, descriptor_voice, bounty_total, TRUE, my_crime, bounty_poster)
		var/skillbuff = input_stat_choice(H, "你的阅历为你带来恩惠", "选择一项属性", list(STATKEY_STR, STATKEY_PER, STATKEY_INT, STATKEY_CON, STATKEY_WIL, STATKEY_SPD))
		switch(skillbuff)
			if(STATKEY_STR)
				H.change_stat(STATKEY_STR, 1)
			if(STATKEY_PER)
				H.change_stat(STATKEY_PER, 1)
			if(STATKEY_INT)
				H.change_stat(STATKEY_INT, 1)
			if(STATKEY_CON)
				H.change_stat(STATKEY_CON, 1)
			if(STATKEY_WIL)
				H.change_stat(STATKEY_WIL, 1)
			if(STATKEY_SPD)
				H.change_stat(STATKEY_SPD, 1)
	to_chat(H, span_danger("你正在扮演反派角色。选择以自由民身份加入后，无论是否背负悬赏，你都应主动与其他玩家制造冲突。若未能尽到这一职责，可能会因低质量角色扮演而受到处罚。"))
