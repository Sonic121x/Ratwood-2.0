/datum/crafting_recipe/roguetown/weaving
	abstract_type = /datum/crafting_recipe/roguetown/weaving
	display_category = ITEM_CAT_GARMENT_COMMON
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	subtype_reqs = TRUE		//For subtypes of fur

/datum/crafting_recipe/roguetown/weaving/rags
	name = "蛛丝上衣"
	result = list(/obj/item/clothing/suit/roguetown/shirt/undershirt/webs)
	reqs = list(/obj/item/natural/silk = 1)
	craftdiff = 1
	sellprice = 6

/datum/crafting_recipe/roguetown/weaving/webbing
	name = "蛛丝下装"
	result = list(/obj/item/clothing/under/roguetown/webs)
	reqs = list(/obj/item/natural/silk = 2)
	craftdiff = 1
	sellprice = 9

/datum/crafting_recipe/roguetown/weaving/cloak
	name = "半斗篷（丝质）"
	result = list(/obj/item/clothing/cloak/half)
	reqs = list(/obj/item/natural/cloth = 1,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 15

/datum/crafting_recipe/roguetown/weaving/puritan
	name = "披风（清教徒款）"
	result = list(/obj/item/clothing/cloak/cape/puritan)
	reqs = list(/obj/item/natural/silk = 4)
	craftdiff = 3
	sellprice = 25
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/shirt
	name = "丝质衬衣（礼服款）"
	result = list(/obj/item/clothing/suit/roguetown/shirt/undershirt/puritan)
	reqs = list(/obj/item/natural/silk = 5)
	craftdiff = 3
	sellprice = 25
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/shepardmask
	name = "半面具"
	result = list(/obj/item/clothing/mask/rogue/shepherd)
	reqs = list(/obj/item/natural/cloth = 1,
				/obj/item/natural/silk = 1)
	craftdiff = 1
	sellprice = 10
	display_category = ITEM_CAT_CLOTH_MASK

/datum/crafting_recipe/roguetown/weaving/astratarobe
	name = "日辉长袍"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/astrata)
	reqs = list(/obj/item/natural/cloth = 3,
				/obj/item/natural/silk = 1)
	craftdiff = 4
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/abyssorrobe
	name = "深渊长袍"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/abyssor)
	reqs = list(/obj/item/natural/cloth = 3,
				/obj/item/natural/silk = 1)
	craftdiff = 4
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/abyssorhood
	name = "深渊兜帽"
	result = list(/obj/item/clothing/head/roguetown/roguehood/abyssor)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/astratahood
	name = "太阳兜帽"
	result = list(/obj/item/clothing/head/roguetown/roguehood/astrata)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/nocrobe
	name = "月辉长袍"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/noc)
	reqs = list(/obj/item/natural/cloth = 3,
				/obj/item/natural/silk = 1)
	craftdiff = 4
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/nochood
	name = "月兜帽"
	result = list(/obj/item/clothing/head/roguetown/nochood)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/dendorrobe
	name = "荆棘长袍"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/dendor)
	reqs = list(/obj/item/natural/cloth = 3,
				/obj/item/natural/silk = 1)
	craftdiff = 4
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/necrarobe
	name = "悼亡长袍"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/necra)
	reqs = list(/obj/item/natural/cloth = 3,
				/obj/item/natural/silk = 1)
	craftdiff = 4
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/necrahood
	name = "死亡罩巾"
	result = list(/obj/item/clothing/head/roguetown/necrahood)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/barkeep
	name = "连衣裙（酒馆款）"
	result = list (/obj/item/clothing/suit/roguetown/shirt/dress)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 2)
	craftdiff = 5
	sellprice = 27
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/silkdress
	name = "丝质长裙"
	result = list (/obj/item/clothing/suit/roguetown/shirt/dress/silkdress/random)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 3)
	craftdiff = 5
	sellprice = 30
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/silkcoat
	name = "丝绸外衣"
	result = list (/obj/item/clothing/suit/roguetown/armor/silkcoat)
	reqs = list(/obj/item/natural/cloth = 1,
				/obj/item/natural/silk = 3,
				/obj/item/natural/fur = 2)
	craftdiff = 5
	sellprice = 60
	display_category = ITEM_CAT_GARMENT_FINE

//Eora content from Stonekeep
/datum/crafting_recipe/roguetown/weaving/eoramask
	name = "伊欧拉面具"
	result = list(/obj/item/clothing/head/roguetown/eoramask)
	reqs = list(/obj/item/natural/cloth = 1,
				/obj/item/natural/silk = 2)
	craftdiff = 3
	sellprice = 20
	display_category = ITEM_CAT_ARMOR_MASKS

/datum/crafting_recipe/roguetown/weaving/eorarobes
	name = "伊欧拉长袍（织布机）"
	result = list(/obj/item/clothing/suit/roguetown/shirt/robe/eora)
	reqs = list(/obj/item/natural/cloth = 2,
				/obj/item/natural/silk = 1)
	craftdiff = 3
	sellprice = 20

/datum/crafting_recipe/roguetown/weaving/cloak_rosa
	name = "华贵披风"
	result = /obj/item/clothing/cloak/rosa
	reqs = list(/obj/item/natural/silk = 2, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1 )
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/cloak_rosa_two
	name = "宫廷披风"
	result = /obj/item/clothing/cloak/rosa/two
	reqs = list(/obj/item/natural/silk = 2, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1 )
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/head_roguetown_roguehood_eorahood
	name = "戏剧兜帽"
	result = /obj/item/clothing/head/roguetown/roguehood/eorahood
	reqs = list(/obj/item/natural/cloth = 2, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 3
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/head_roguetown_roguehood_ravox
	name = "拉沃克斯兜帽"
	result = /obj/item/clothing/head/roguetown/roguehood/ravox
	reqs = list(/obj/item/natural/cloth = 2, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 3
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/head_roguetown_roguehood_see
	name = "教廷兜帽"
	result = /obj/item/clothing/head/roguetown/roguehood/see
	reqs = list(/obj/item/natural/cloth = 2, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_robe_ravox
	name = "拉沃克斯长袍"
	result = /obj/item/clothing/suit/roguetown/shirt/robe/ravox
	reqs = list(/obj/item/natural/cloth = 3, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_robe_see
	name = "教廷长袍"
	result = /obj/item/clothing/suit/roguetown/shirt/robe/see
	reqs = list(/obj/item/natural/cloth = 3, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_robe_seecleric
	name = "教廷司祭长袍"
	result = /obj/item/clothing/suit/roguetown/shirt/robe/seecleric
	reqs = list(/obj/item/natural/cloth = 3, /obj/item/natural/silk = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 3
	display_category = ITEM_CAT_GARMENT_COMMON

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_tunic_rosa
	name = "象牙白礼裙"
	result = /obj/item/clothing/suit/roguetown/shirt/tunic/rosa
	reqs = list(/obj/item/natural/silk = 3, /obj/item/natural/cloth = 2, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_tunic_rosa_five
	name = "墨黑礼裙"
	result = /obj/item/clothing/suit/roguetown/shirt/tunic/rosa/five
	reqs = list(/obj/item/natural/silk = 3, /obj/item/natural/cloth = 2, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_tunic_rosa_four
	name = "曜黑礼裙"
	result = /obj/item/clothing/suit/roguetown/shirt/tunic/rosa/four
	reqs = list(/obj/item/natural/silk = 3, /obj/item/natural/cloth = 2, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_tunic_rosa_six
	name = "栗红礼裙"
	result = /obj/item/clothing/suit/roguetown/shirt/tunic/rosa/six
	reqs = list(/obj/item/natural/silk = 3, /obj/item/natural/cloth = 2, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/suit_roguetown_shirt_tunic_rosa_three
	name = "天鹅绒礼裙"
	result = /obj/item/clothing/suit/roguetown/shirt/tunic/rosa/three
	reqs = list(/obj/item/natural/silk = 3, /obj/item/natural/cloth = 2, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/head_roguetown_rosa
	name = "曜黑礼帽"
	result = /obj/item/clothing/head/roguetown/rosa
	reqs = list(/obj/item/natural/silk = 1, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/head_roguetown_rosa_three
	name = "天鹅绒礼帽"
	result = /obj/item/clothing/head/roguetown/rosa/three
	reqs = list(/obj/item/natural/silk = 1, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/head_roguetown_rosa_five
	name = "墨黑礼帽"
	result = /obj/item/clothing/head/roguetown/rosa/five
	reqs = list(/obj/item/natural/silk = 1, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE

/datum/crafting_recipe/roguetown/weaving/head_roguetown_rosa_six
	name = "栗红礼帽"
	result = /obj/item/clothing/head/roguetown/rosa/six
	reqs = list(/obj/item/natural/silk = 1, /obj/item/natural/cloth = 1, /obj/item/alch/rosa = 1)
	structurecraft = /obj/machinery/loom
	skillcraft = /datum/skill/craft/sewing
	craftdiff = 4
	display_category = ITEM_CAT_GARMENT_FINE
