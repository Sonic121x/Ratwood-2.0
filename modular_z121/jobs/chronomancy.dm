/datum/advclass/z121_time_warden
	name = "时空守卫"
	tutorial = "你曾看见自己的死亡。在一条时间线上，你被箭矢贯穿；在另一条时间线上，你死于利刃之下。然而此刻，你仍然活着。你学会了穿梭于那些尚未发生的可能性之间，从另一个自己手中接过利刃，将尚未射出的箭矢送往敌人的胸膛。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	category_tags = list(CTAG_ADVENTURER)
	class_select_category = CLASS_CAT_NOMAD
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/adventurer/time_warden
	traits_applied = list(TRAIT_TIME_WARDEN, TRAIT_ARCYNE)
	subclass_mage_aspects = list(mastery = FALSE, major = 0, minor = 0, utilities = 4)
	subclass_stats = list(STATKEY_STR = 1, STATKEY_PER = 2, STATKEY_INT = 1, STATKEY_SPD = 1)
	subclass_skills = list(
		/datum/skill/combat/bows = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/swords = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/magic/arcane = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
	)

/datum/advclass/z121_paradox_mage
	name = "时空法师"
	tutorial = "世人相信昨日已经逝去，明日尚未到来。你却亲眼见过二者交汇的地方。你能够折叠距离、扭曲时间，甚至迫使已经发生的事情改变航向。但每一次干涉都会在现实中留下裂痕，而那些裂痕终将索取代价。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	category_tags = list(CTAG_ADVENTURER)
	class_select_category = CLASS_CAT_NOMAD
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/adventurer/paradox_mage
	traits_applied = list(TRAIT_TIME_WARDEN, TRAIT_ARCYNE, TRAIT_MAGEDEXTERITY)
	age_mod = /datum/class_age_mod/adv_mage
	subclass_mage_aspects = list(mastery = FALSE, major = 0, minor = 1, utilities = 6)
	subclass_stats = list(STATKEY_STR = -1, STATKEY_PER = 1, STATKEY_INT = 3, STATKEY_SPD = 1, STATKEY_CON = -1)
	subclass_skills = list(
		/datum/skill/magic/arcane = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/arcyne = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/staves = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/alchemy = SKILL_LEVEL_APPRENTICE,
	)

/proc/register_chronomancy_advclasses()
	var/datum/job/roguetown/adventurer/adventurer_job = SSjob.GetJobType(/datum/job/roguetown/adventurer)
	if(!adventurer_job)
		return
	adventurer_job.job_subclasses |= /datum/advclass/z121_time_warden
	adventurer_job.job_subclasses |= /datum/advclass/z121_paradox_mage

/datum/outfit/proc/chrono_apply_faith_kit(mob/living/carbon/human/H)
	if(!ishuman(H) || !chrono_is_ascendant_faith(H))
		return
	cloak = /obj/item/clothing/cloak/zero_sanctum/weathered
	mask = /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered
	if(!islist(backpack_contents))
		return
	var/list/filtered_contents = list()
	for(var/path in backpack_contents)
		if(path == /obj/item/chrono_hunt_writ)
			continue
		filtered_contents[path] = backpack_contents[path]
	backpack_contents = filtered_contents

/datum/outfit/job/roguetown/adventurer/time_warden
	head = /obj/item/clothing/head/roguetown/helmet/leather/armorhood
	neck = /obj/item/storage/belt/rogue/pouch/coins/poor
	cloak = /obj/item/clothing/cloak/zero_sanctum/embroidered
	mask = /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	gloves = /obj/item/clothing/gloves/roguetown/leather
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather
	backl = /obj/item/storage/backpack/rogue/satchel
	backr = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve
	belt = /obj/item/storage/belt/rogue/leather
	beltl = /obj/item/quiver/arrows
	beltr = /obj/item/rogueweapon/scabbard/sword
	r_hand = /obj/item/rogueweapon/sword/iron
	backpack_contents = list(
		/obj/item/rogueweapon/huntingknife/idagger = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/rogueweapon/spellbook = 1,
		/obj/item/chrono_hunt_writ = 1,
		/obj/item/roguegem/yellow = 1,
	)

/datum/outfit/job/roguetown/adventurer/paradox_mage
	head = /obj/item/clothing/head/roguetown/helmet/leather/armorhood
	neck = /obj/item/storage/belt/rogue/pouch/coins/poor
	cloak = /obj/item/clothing/cloak/zero_sanctum/embroidered
	mask = /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	gloves = /obj/item/clothing/gloves/roguetown/leather
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	pants = /obj/item/clothing/under/roguetown/trou/leather
	shoes = /obj/item/clothing/shoes/roguetown/boots
	backl = /obj/item/storage/backpack/rogue/satchel
	backr = /obj/item/rogueweapon/woodstaff/implement
	belt = /obj/item/storage/belt/rogue/leather
	backpack_contents = list(
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/reagent_containers/glass/bottle/rogue/manapot = 1,
		/obj/item/rogueweapon/spellbook = 1,
		/obj/item/chrono_hunt_writ = 1,
		/obj/item/roguegem/yellow = 1,
	)

/datum/outfit/proc/chrono_choose_starting_uniform(mob/living/carbon/human/H)
	if(chrono_is_ascendant_faith(H) || !H.client)
		return
	var/list/kit = chrono_choose_uniform(H)
	if(!kit)
		return
	cloak = kit[1]
	if(ispath(kit[2], /obj/item/clothing/head/roguetown/helmet))
		head = kit[2]
		mask = null
	else
		mask = kit[2]

/datum/outfit/job/roguetown/adventurer/time_warden/pre_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	..()
	chrono_apply_faith_kit(H)
	if(!visualsOnly && H.mind)
		H.choose_chronomancy(FALSE)
		chrono_choose_starting_uniform(H)

/datum/outfit/job/roguetown/adventurer/paradox_mage/pre_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	..()
	chrono_apply_faith_kit(H)
	if(!visualsOnly && H.mind)
		H.choose_chronomancy(TRUE)
		chrono_choose_starting_uniform(H)

/mob/living/carbon/human/proc/choose_chronomancy(mage)
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(C?.specialty)
		return
	var/list/openers
	var/list/main
	var/list/support
	var/list/trailing
	if(mage)
		openers = list()
		main = list(
			"物质操纵" = list(/datum/action/cooldown/spell/chrono/ashes, /datum/action/cooldown/spell/chrono/crystal, /datum/action/cooldown/spell/chrono/dust, /datum/action/cooldown/spell/chrono/wall),
			"引力操纵" = list(/datum/action/cooldown/spell/chrono/bolt, /datum/action/cooldown/spell/chrono/reverse, /datum/action/cooldown/spell/chrono/pull, /datum/action/cooldown/spell/chrono/well),
		)
		support = list(
			"空间折叠" = list(/datum/action/cooldown/spell/chrono/repel, /datum/action/cooldown/spell/chrono/attune),
			"时间编织" = list(/datum/action/cooldown/spell/chrono/freeze, /datum/action/cooldown/spell/chrono/delay),
		)
		trailing = list(/datum/action/cooldown/spell/chrono/stabilize, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow)
	else
		openers = list(/datum/action/cooldown/spell/chrono/warden/echo, /datum/action/cooldown/spell/chrono/warden/needle, /datum/action/cooldown/spell/chrono/warden/weave)
		main = list(
			"弓之编织" = list(/datum/action/cooldown/spell/chrono/warden/singularity, /datum/action/cooldown/spell/chrono/warden/volley),
			"刃之编织" = list(/datum/action/cooldown/spell/chrono/warden/latecut, /datum/action/cooldown/spell/chrono/warden/blades),
		)
		support = list(
			"时空猎犬" = list(/datum/action/cooldown/spell/chrono/warden/hound, /datum/action/cooldown/chrono_hunt_command),
			"守卫召唤" = list(/datum/action/cooldown/spell/chrono/warden/summon, /datum/action/cooldown/spell/chrono/warden/guard),
			"空间折叠" = list(/datum/action/cooldown/spell/chrono/warden/tether, /datum/action/cooldown/spell/chrono/warden/mine, /datum/action/cooldown/spell/chrono/attune),
		)
		trailing = list(/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden, /datum/action/cooldown/spell/chrono/warden/passive/shot, /datum/action/cooldown/spell/chrono/warden/passive/slash)
	var/major = choose_time_group(main, "选择主修")
	var/minor = choose_time_group(support, "选择辅修")
	if(QDELETED(src) || !mind || C?.specialty)
		return
	C = LoadComponent(/datum/component/chronomancy)
	C.mage = mage
	C.material_path = major == "物质操纵"
	C.hound_path = minor == "时空猎犬"
	C.sync_faith_policy()
	if(C.hunt_stage <= 0)
		C.paradox_max = C.paradox_base_cap()
	C.specialty = "[major] / [minor]"
	for(var/path in openers + main[major] + support[minor] + trailing)
		if(path == /datum/action/cooldown/chrono_hunt_command)
			C.hound_command = new
			C.hound_command.Grant(src)
		else
			mind.AddSpell(new path)
	addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, refresh_pinned_actions)), 1)
	to_chat(src, span_notice("你选择了[C.specialty]。回合信息自动显示时空状态，按 Shift 点击技能查看详情。"))

/mob/living/carbon/human/proc/choose_time_group(list/groups, title)
	var/list/options = list()
	for(var/group in groups)
		var/list/labels = list()
		for(var/datum/action/cooldown/path as anything in groups[group])
			labels += initial(path.name)
		options["[group]（[jointext(labels, "、")]）"] = group
	var/choice = input(src, title, "时空技艺") as anything in options
	return options[choice] || groups[1]

/obj/item/clothing/cloak/zero_sanctum
	name = "零点圣域征召者罩袍"
	desc = "深蓝罩袍的金线在胸前交织成一只沙漏。盯得久了，你会发现那粒青色的砂始终没有落下。"
	icon = 'modular_z121/spells/chronomancy/sanctum_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/sanctum_worn.dmi'
	color = null
	icon_state = "sanctum"
	item_state = "sanctum"
	alternate_worn_layer = TABARD_LAYER
	boobed = TRUE
	body_parts_covered = CHEST|GROIN
	flags_inv = HIDECROTCH|HIDEBOOB
	slot_flags = ITEM_SLOT_CLOAK

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum
	name = "零点圣域征召者兜帽"
	desc = "金边帽檐下藏着一道褪色的绣文。每当你拉低兜帽，耳畔便会响起圣域召集新兵的钟声。"
	icon = 'modular_z121/spells/chronomancy/sanctum_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/sanctum_worn.dmi'
	color = null
	icon_state = "sanctumhood"
	item_state = "sanctumhood"
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	armor = ARMOR_PADDED
	armor_class = ARMOR_CLASS_LIGHT
	max_integrity = 150
	blocksound = SOFTHIT
	nudist_approved = FALSE
