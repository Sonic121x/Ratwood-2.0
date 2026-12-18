// Monkestation/Vanderlin e10440c83f07d1f21f11790e4b8cc10937cd4ebc
// _maps/map_files/voyager/map_adjustment_voyager.dm，及其中 lord、farmer、miner、undertaker 的职业配置。
#define VOYAGER_MINER_CLASS "voyager_miner"
#define VOYAGER_SMITH_CLASS "voyager_blacksmith"

/datum/map_adjustment/template/voyager
	map_file_name = "voyager.dmm"
	realm_name = "远航"
	// tomb_warden、matron、grabber、forestpreacher、adept 在本地没有独立岗位。
	// 原版 grabber 是装卸工，另有 shophand，故保留店伙计。
	// 守墓人对应 undertaker。Keeper 是佩斯特拉的守护人，不能按字面当作墓卫。
	// artificer、carpenter 是共用职业下的分支，在 on_mapping_init 内单独筛选。
	blacklist = list(
		/datum/job/roguetown/orphan,
		/datum/job/roguetown/butler,
		/datum/job/roguetown/captain,
		/datum/job/roguetown/lady,
		/datum/job/roguetown/physician,
		/datum/job/roguetown/hand,
		/datum/job/roguetown/merchant,
		/datum/job/roguetown/wardenmaster, // forestwarden
		/datum/job/roguetown/warden, // forestguard
		/datum/job/roguetown/baron_retainer, // forestenforcer
		/datum/job/roguetown/vanguard, // forestsupport
		/datum/job/roguetown/watchcaptain, // gatemaster
		/datum/job/roguetown/knight, // royalknight
		/datum/job/roguetown/veteran, // town_elder
		/datum/job/roguetown/sergeant, // lieutenant
		/datum/job/roguetown/prince,
		/datum/job/roguetown/servant,
		/datum/job/roguetown/gapprentice, // bapprentice
		/datum/job/roguetown/bandit,
		/datum/job/roguetown/baron, // minor_noble
		/datum/job/roguetown/guardsman,
		/datum/job/roguetown/adventurer/courtagent,
		/datum/job/roguetown/archivist,
		/datum/job/roguetown/templar,
		/datum/job/roguetown/puritan,
		/datum/job/roguetown/absolver,
		/datum/job/roguetown/orthodoxist,
		// 船上没有旧地图的专属阵营和据点。
		/datum/job/roguetown/cataphract,
		/datum/job/roguetown/headslave,
		/datum/job/roguetown/janissary,
		/datum/job/roguetown/janissarysergeant,
		/datum/job/roguetown/azeb,
		/datum/job/roguetown/azebagha,
		/datum/job/roguetown/slavemaster,
		/datum/job/roguetown/slave,
		/datum/job/roguetown/dtchaplain,
		/datum/job/roguetown/tribalchieftain,
		/datum/job/roguetown/tribalshaman,
		/datum/job/roguetown/tribalguard,
		/datum/job/roguetown/tribalrabble,
		/datum/job/roguetown/tribalvillager,
		/datum/job/roguetown/adventurer/courtslave,
	)
	slot_adjust = list(
		/datum/job/roguetown/farmer = 1000,
		/datum/job/roguetown/voyager/miner = 1000,
		/datum/job/roguetown/voyager/blacksmith = -1,
		/datum/job/roguetown/voyager/undertaker = -1,
	)
	title_adjust = list(
		/datum/job/roguetown/lord = list(display_title = "船长", f_title = "船长"),
	)
	tutorial_adjust = list(
		/datum/job/roguetown/lord = "你是这艘船的船长。和船员商定航向，安排登岛的人手，离港前记得清点人数。",
		/datum/job/roguetown/farmer = "照管船上的作物。每次靠岸，都别忘了补充种子和粮食。",
		/datum/job/roguetown/shophand = "盘点船上的货物和补给。靠港时协助船员卸货，启航前再核对一遍库存。",
	)
	var/list/blocked_events = list(
		/datum/round_event_control/antagonist/solo/bandits,
		/datum/round_event_control/antagonist/migrant_wave/bandits,
		/datum/round_event_control/antagonist/solo/lich,
		/datum/round_event_control/antagonist/migrant_wave/lich,
		/datum/round_event_control/antagonist/solo/rebel,
		/datum/round_event_control/antagonist/solo/vampires,
		/datum/round_event_control/antagonist/solo/vampires_and_werewolves,
		/datum/round_event_control/antagonist/solo/werewolf,
		/datum/round_event_control/antagonist/solo/aspirants,
	)

/datum/map_adjustment/template/voyager/job_change()
	. = ..()
	// 上游君主只有一个开局席位，迟入不再招募第二位船长。
	change_job_position(/datum/job/roguetown/lord, 1, 0)
	for(var/job_type in blacklist)
		var/datum/job/disabled = SSjob.GetJobType(job_type)
		disabled.always_show_on_latechoices = FALSE
	// 职业重建时也要重设预览装束和分支说明。实际分支在 SSrole_class_handler 初始化后调整。
	var/datum/job/captain = SSjob.GetJobType(/datum/job/roguetown/lord)
	// 由下方四种分支发放船长装束，避免基础职业提前生成唯一王冠并占用帽子栏。
	captain.outfit = null
	captain.visuals_only_outfit = /datum/outfit/job/roguetown/lord/visuals/voyager
	captain.spells -= list(/obj/effect/proc_holder/spell/self/convertrole/servant, /obj/effect/proc_holder/spell/self/convertrole/guard, /obj/effect/proc_holder/spell/self/convertrole/bog)
	var/datum/job/guild = SSjob.GetJobType(/datum/job/roguetown/guildsman)
	guild.job_subclasses -= /datum/advclass/guildsman/engineer
	var/datum/job/towner = SSjob.GetJobType(/datum/job/roguetown/villager)
	towner.job_subclasses -= list(/datum/advclass/miner, /datum/advclass/blacksmith)

/datum/map_adjustment/template/voyager/on_mapping_init()
	. = ..()
	SSticker.rulertype = "船长"
	// Miner 和 Mortician 已在原有的迟入分组中。只在这一局补上独立铁匠。
	GLOB.yeoman_positions |= "Blacksmith"
	var/list/classes = SSrole_class_handler.classes_by_type
	var/list/groups = SSrole_class_handler.sorted_class_categories
	// 移出原有选单，不影响同组的其他分支，也不改其他地图的上限。
	for(var/class_type in list(/datum/advclass/artificer, /datum/advclass/builder, /datum/advclass/guildsman/engineer, /datum/advclass/prisoner_carpenter, /datum/advclass/miner, /datum/advclass/blacksmith))
		var/datum/advclass/occupation = classes[class_type]
		for(var/group in occupation.category_tags)
			groups[group] -= occupation
		occupation.category_tags = list(CTAG_DISABLED)
	// 独立岗位仍走普通选职流程。这样铁匠选模具时角色已经接管客户端。
	var/datum/advclass/miner = classes[/datum/advclass/miner]
	var/datum/job/miner_job = SSjob.GetJob("Miner")
	miner.outfit = /datum/outfit/job/roguetown/adventurer/miner/voyager
	miner.tutorial = miner_job.tutorial
	miner.category_tags = list(VOYAGER_MINER_CLASS)
	miner.maximum_possible_slots = -1
	groups[VOYAGER_MINER_CLASS] = list(miner)
	var/datum/advclass/smith = classes[/datum/advclass/blacksmith]
	var/datum/job/smith_job = SSjob.GetJob("Blacksmith")
	smith.outfit = /datum/outfit/job/roguetown/adventurer/blacksmith/voyager
	smith.tutorial = smith_job.tutorial
	smith.category_tags = list(VOYAGER_SMITH_CLASS)
	smith.maximum_possible_slots = -1
	groups[VOYAGER_SMITH_CLASS] = list(smith)
	var/datum/advclass/farmer = classes[/datum/advclass/soilson]
	farmer.outfit = /datum/outfit/job/roguetown/farmer/basic/voyager
	farmer.tutorial = tutorial_adjust[/datum/job/roguetown/farmer]
	var/datum/advclass/shophand = classes[/datum/advclass/shophand]
	shophand.tutorial = tutorial_adjust[/datum/job/roguetown/shophand]
	var/list/captain_outfits = list(
		/datum/advclass/lord/warrior = /datum/outfit/job/roguetown/lord/warrior/voyager,
		/datum/advclass/lord/merchant = /datum/outfit/job/roguetown/lord/merchant/voyager,
		/datum/advclass/lord/wizard = /datum/outfit/job/roguetown/lord/wizard/voyager,
		/datum/advclass/lord/inbred = /datum/outfit/job/roguetown/lord/inbred/voyager,
	)
	for(var/class_type in captain_outfits)
		var/datum/advclass/captain_class = classes[class_type]
		captain_class.outfit = captain_outfits[class_type]

	// 说书人和随机事件各有一组实例。强盗事件会重新增加名额，陆上反派则依赖本图未载入的据点。
	for(var/datum/round_event_control/event as anything in SSgamemode.control + SSevents.control)
		if(event.type in blocked_events)
			event.max_occurrences = 0

// 混乱投票可直接加开自由民名额或强制触发反派，绕过事件次数检查。只在远航将对应项移出抽选范围。
/datum/round_modifier/New()
	. = ..()
	var/datum/map_adjustment/template/voyager/voyage = SSmapping?.map_adjustment
	if(!istype(voyage))
		return
	if(job_slots?["Bandit"] || (length(villain_events) && length(villain_events & voyage.blocked_events)))
		min_chaos = max_chaos + 1

/datum/job/roguetown/voyager
	faction = "Station"
	allowed_races = ACCEPTED_RACES
	give_bank_account = TRUE
	min_pq = -10
	max_pq = null
	round_contrib_points = 3

/datum/job/roguetown/voyager/config_check()
	return type != /datum/job/roguetown/voyager && istype(SSmapping.map_adjustment, /datum/map_adjustment/template/voyager)

/datum/job/roguetown/voyager/miner
	title = "Miner"
	display_title = "矿工"
	flag = MINER
	department_flag = PEASANTS
	selection_color = JCOLOR_PEASANT
	display_order = JDO_SOILSON
	social_rank = SOCIAL_RANK_PEASANT
	tutorial = "随船出海，登岛寻找矿脉。把矿石带回船上，交给铁匠冶炼。"
	advclass_cat_rolls = list(VOYAGER_MINER_CLASS = 1)
	job_subclasses = list(/datum/advclass/miner)

/datum/job/roguetown/voyager/blacksmith
	title = "Blacksmith"
	display_title = "铁匠"
	department_flag = YEOMEN
	selection_color = JCOLOR_YEOMAN
	display_order = JDO_GUILDSMAN
	social_rank = SOCIAL_RANK_YEOMAN
	tutorial = "船上的锻炉归你照料。熔炼矿石、修补工具，让船员下次登岛时有趁手的家伙。"
	advclass_cat_rolls = list(VOYAGER_SMITH_CLASS = 1)
	job_subclasses = list(/datum/advclass/blacksmith)

#undef VOYAGER_MINER_CLASS
#undef VOYAGER_SMITH_CLASS

/datum/job/roguetown/voyager/undertaker
	title = "Mortician"
	display_title = "守墓人"
	flag = GRAVEDIGGER
	department_flag = CHURCHMEN
	selection_color = JCOLOR_CHURCH
	display_order = JDO_GRAVEMAN
	allowed_patrons = list(/datum/patron/divine/necra)
	outfit = /datum/outfit/job/roguetown/voyager_undertaker
	cmode_music = 'sound/music/cmode/church/combat_necra.ogg'
	tutorial = "你侍奉内克拉，守护亡者的安宁。安葬死者，驱逐盗墓贼与死灵法师，用神术让不死者重归内克拉的怀抱。"
	job_traits = list(TRAIT_NOSTINK, TRAIT_STEELHEARTED, TRAIT_GRAVEROBBER, TRAIT_SOUL_EXAMINE, TRAIT_RITUALIST)
	job_stats = list(STATKEY_STR = 1, STATKEY_INT = 2, STATKEY_WIL = 2, STATKEY_CON = 1, STATKEY_PER = -1, STATKEY_LCK = -1)
	skills = list(
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/polearms = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/crafting = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/holy = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/masonry = SKILL_LEVEL_APPRENTICE,
	)

/datum/job/roguetown/voyager/undertaker/after_spawn(mob/living/H, mob/M, latejoin = FALSE)
	. = ..()
	if(!ishuman(H))
		return
	var/mob/living/carbon/human/undertaker = H
	for(var/skill in skills)
		undertaker.adjust_skillrank_up_to(skill, skills[skill], TRUE)
	undertaker.grant_language(/datum/language/celestial)
	undertaker.reset_clergy_devotion(CLERIC_T3, CLERIC_REGEN_MINOR, TRUE, CLERIC_REQ_3)

/datum/outfit/job/roguetown/voyager_undertaker
	name = "守墓人"
	jobtype = /datum/job/roguetown/voyager/undertaker
	head = /obj/item/clothing/head/roguetown/necrahood
	neck = /obj/item/clothing/neck/roguetown/psicross/necra
	pants = /obj/item/clothing/under/roguetown/trou/leather/mourning
	armor = /obj/item/clothing/suit/roguetown/shirt/robe/necra
	shoes = /obj/item/clothing/shoes/roguetown/boots
	belt = /obj/item/storage/belt/rogue/leather
	beltl = /obj/item/storage/keyring/churchie
	beltr = /obj/item/storage/belt/rogue/pouch/coins/poor
	backl = /obj/item/storage/backpack/rogue/satchel
	backr = /obj/item/rogueweapon/shovel/mort_staff
	backpack_contents = list(
		/obj/item/ritechalk = 1,
		/obj/item/necra_censer = 1,
		/obj/item/rogueweapon/hammer/wood = 1,
		/obj/item/rogueweapon/chisel = 1,
	)

// 沿用王冠的唯一性、传讯和继承机制。预览只显示普通三角帽。
/obj/item/clothing/head/roguetown/crown/serpcrown/voyager
	name = "船长的三角帽"
	desc = "船员们认得这顶帽子，也认得戴着它发号施令的人。"
	icon = 'icons/roguetown/clothing/head.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/head.dmi'
	icon_state = "tricorn"
	dynamic_hair_suffix = "+generic"
	visual_replacement = /obj/item/clothing/head/roguetown/helmet/tricorn

/datum/outfit/job/roguetown/lord/proc/apply_voyager_uniform(preview = FALSE)
	if(preview)
		head = /obj/item/clothing/head/roguetown/helmet/tricorn
	else if(head == /obj/item/clothing/head/roguetown/crown/serpcrown)
		head = /obj/item/clothing/head/roguetown/crown/serpcrown/voyager
	cloak = /obj/item/clothing/cloak/half
	l_hand = null
	armor = /obj/item/clothing/suit/roguetown/armor/silkcoat
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/puritan
	wrists = null
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather

/datum/outfit/job/roguetown/lord/visuals/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	apply_voyager_uniform(TRUE)

/datum/outfit/job/roguetown/lord/warrior/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	apply_voyager_uniform()

/datum/outfit/job/roguetown/lord/merchant/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	apply_voyager_uniform()

/datum/outfit/job/roguetown/lord/wizard/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	apply_voyager_uniform()

/datum/outfit/job/roguetown/lord/inbred/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	apply_voyager_uniform()

/datum/outfit/job/roguetown/farmer/basic/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/sailor
	pants = /obj/item/clothing/under/roguetown/tights/sailor
	wrists = null
	mask = null
	armor = null

/datum/outfit/job/roguetown/adventurer/miner/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/sailor
	pants = /obj/item/clothing/under/roguetown/tights/sailor
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather
	armor = null

/datum/outfit/job/roguetown/adventurer/blacksmith/voyager/pre_equip(mob/living/carbon/human/H)
	. = ..()
	// 原船铁匠铺改用本地行会门锁，铁匠不必等待行会工匠开门。
	backpack_contents = list(/obj/item/roguekey/crafterguild = 1) + backpack_contents

// 出生点以职业内部键匹配。保留到局末，供迟入、移民与重生使用。
/obj/effect/landmark/start/voyager
	delete_after_roundstart = FALSE

/obj/effect/landmark/start/voyager/miner
	name = "Miner"
	jobspawn_override = list("Miner")

/obj/effect/landmark/start/voyager/blacksmith
	name = "Blacksmith"
	jobspawn_override = list("Blacksmith")

/obj/effect/landmark/start/voyager/undertaker
	name = "Mortician"
	jobspawn_override = list("Mortician")

/obj/effect/landmark/start/voyager/arrival
	name = "Adventurer"
	jobspawn_override = list("Adventurer", "Refugee", "Pilgrim", "Migrant", "Skeleton", "Wretch", "Gnoll", "Assassin")

/obj/effect/landmark/start/voyager/crew
	name = "Towner"
	jobspawn_override = list("Towner")

/obj/effect/landmark/start/voyager/crew/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

// Ratwood 额外职业在原船没有专用舱室。载图后一次性补齐开局地标，避免落到全图第一个出生点。
/obj/effect/landmark/start/voyager/crew/LateInitialize()
	. = ..()
	var/list/berths = GLOB.jobspawn_overrides["Towner"]
	if(!length(berths) || berths[1] != src)
		return
	var/list/marked_roles = list()
	for(var/obj/effect/landmark/start/marker as anything in GLOB.start_landmarks_list)
		marked_roles[marker.name] = TRUE
	for(var/datum/job/job as anything in SSjob.occupations)
		if(!job.spawn_positions || marked_roles[job.title])
			continue
		var/list/starts = GLOB.jobspawn_overrides[job.title]
		var/obj/effect/landmark/start/seat = length(starts) ? pick(starts) : pick(berths)
		new /obj/effect/landmark/start/voyager/berth(get_turf(seat), job.title)

/obj/effect/landmark/start/voyager/berth/Initialize(mapload, role)
	name = role
	if(!length(GLOB.jobspawn_overrides[role]))
		jobspawn_override = list(role)
	return ..()
