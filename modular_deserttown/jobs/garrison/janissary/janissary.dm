/datum/job/roguetown/janissary
	title = "Janissary"
	display_title = "耶尼切里"
	flag = JANISSARY
	department_flag = GARRISON
	faction = "Station"
	total_positions = 7
	spawn_positions = 7

	allowed_sexes = list(MALE, FEMALE)
	allowed_races = ACCEPTED_RACES
	allowed_ages = list(AGE_ADULT, AGE_MIDDLEAGED)
	job_traits = list(TRAIT_GUARDSMAN, TRAIT_STEELHEARTED, TRAIT_MEDIUMARMOR)
	tutorial = "你是苏丹卫队的一员。确保城市及其臣民的安全，保卫当权者免受外界恐怖之物的侵害，守护苏丹国的存续。"
	display_order = JDO_CASTLEGUARD
	whitelist_req = TRUE

	outfit = /datum/outfit/job/roguetown/janissary/recruit // 自定义修改：由子职业发放背部装备，避免占用武器槽。
	advclass_cat_rolls = list(CTAG_JANISSARY = 20)

	give_bank_account = 22
	min_pq = 3
	max_pq = null
	round_contrib_points = 2
	social_rank = SOCIAL_RANK_YEOMAN
	cmode_music = 'sound/music/combat_desert1.ogg'
	job_subclasses = list(
		/datum/advclass/janissary/footman,
		/datum/advclass/janissary/zephyr,
		/datum/advclass/janissary/jezail,
		/datum/advclass/janissary/flagbearer,
		// 自定义修改：注册四个驻军子职业，分别限一人。
		/datum/advclass/janissary/vanguard_elite,
		/datum/advclass/janissary/field_priest,
		/datum/advclass/janissary/warmage,
		/datum/advclass/janissary/sapper,
	)

/datum/outfit/job/roguetown/janissary
	job_bitflag = BITFLAG_GARRISON

// 自定义修改：基础配装预留背部槽位。
/datum/outfit/job/roguetown/janissary/recruit
	backr = null
	shoes = null // 自定义修改：留给子职业配发地区鞋履。

/datum/outfit/job/roguetown/janissary
	shoes = /obj/item/clothing/shoes/roguetown/shalal/reinforced
	belt = /obj/item/storage/belt/rogue/leather
	backr = /obj/item/storage/backpack/rogue/satchel
	id = /obj/item/scomstone/bad/garrison
	cloak = /obj/item/clothing/cloak/citywatch/janissary
