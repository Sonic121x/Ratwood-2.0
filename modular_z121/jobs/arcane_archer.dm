#define TRAIT_Z121_MAGIC_BOW_HOST "魔弓宿主"

/proc/register_z121_magic_bow_host()
	GLOB.all_traits["TRAIT_Z121_MAGIC_BOW_HOST"] = TRAIT_Z121_MAGIC_BOW_HOST
	GLOB.roguetraits[TRAIT_Z121_MAGIC_BOW_HOST] = span_info("嗜血魔弓会回应你的手。你能凝聚魔箭，并调整弓上的猎物特性。")

/datum/advclass/z121_arcane_archer
	name = "魔弓手"
	tutorial = "商队雇你追猎袭扰山道的魔物。你能从泥里的蹄印认出猎物，循着折断的树枝追上它。雇主收下猎物的头颅，你的嗜血魔弓则记住它的本领。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	outfit = /datum/outfit/job/roguetown/adventurer/z121_arcane_archer
	category_tags = list(CTAG_MERCENARY)
	class_select_category = CLASS_CAT_RANGER
	subclass_social_rank = SOCIAL_RANK_PEASANT
	cmode_music = 'sound/music/cmode/adventurer/combat_outlander3.ogg'
	traits_applied = list(
		TRAIT_Z121_MAGIC_BOW_HOST,
		TRAIT_DODGEEXPERT,
		TRAIT_EXPERT_HUNTER,
	)
	subclass_stats = list(
		STATKEY_PER = 3,
		STATKEY_WIL = 2,
		STATKEY_SPD = 1,
	)
	subclass_skills = list(
		/datum/skill/combat/bows = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/hunting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/labor/butchering = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/tanning = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
	)
	extra_context = "你以 3 级弓术、狩猎和追踪起步。挎包里的野猪踪迹图能帮你找到荆棘獠猪。用魔箭直接射杀同类猎物可累计解锁特性，每把弓最多同时装配两种。"

/datum/advclass/z121_arcane_archer/post_equip(mob/living/carbon/human/H)
	. = ..()
	var/shot_cost = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic::shot_cost
	to_chat(H, span_notice("从左背取下嗜血魔弓，空着另一只手即可拉弦凝箭。你也可以使用「切换握法」双手持弓，再次使用即可松开副手。每射出一箭消耗 [shot_cost] 点精力。"))
	to_chat(H, span_notice("这把新弓的猎杀记录为零，两个特性槽都是空的。用魔箭直接射杀猎物，同类击杀合计达到门槛便会解锁特性。持弓使用「魔弓调整」可查看进度、装配特性。第一次出猎，可按挎包里的野猪踪迹图寻找荆棘獠猪。"))

/datum/outfit/job/roguetown/adventurer/z121_arcane_archer
	head = /obj/item/clothing/head/roguetown/roguehood/random
	cloak = /obj/item/clothing/cloak/raincloak/blue
	backl = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic
	backr = /obj/item/storage/backpack/rogue/satchel
	neck = /obj/item/storage/belt/rogue/pouch/coins/poor
	armor = /obj/item/clothing/suit/roguetown/armor/leather/hide
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	belt = /obj/item/storage/belt/rogue/leather
	beltl = /obj/item/rogueweapon/huntingknife
	pants = /obj/item/clothing/under/roguetown/trou/leather
	shoes = /obj/item/clothing/shoes/roguetown/boots
	backpack_contents = list(
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/roguekey/mercenary = 1,
		/obj/item/hunting_map/boars = 1,
	)
