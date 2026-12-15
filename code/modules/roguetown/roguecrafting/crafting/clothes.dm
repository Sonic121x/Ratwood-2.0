/datum/crafting_recipe/roguetown/survival/skullmask
	display_category = ITEM_CAT_CLOTH_MASK
	name = "骷髅面具"
	category = "服饰"
	result = /obj/item/clothing/mask/rogue/skullmask
	reqs = list(
		/obj/item/natural/bone = 3,
		/obj/item/natural/fibers = 1,
		)
	sellprice = 10
	verbage_simple = "制作"
	verbage = "制作"
	craftdiff = 0


/datum/crafting_recipe/roguetown/survival/antlerhood
	display_category = ITEM_CAT_GARMENT_COMMON
	name = "鹿角兜帽"
	category = "服饰"
	result = /obj/item/clothing/head/roguetown/antlerhood
	reqs = list(
		/obj/item/natural/hide = 1,
		/obj/item/natural/bone = 2,
		)
	sellprice = 12
	tools = list(/obj/item/needle)
	skillcraft = /datum/skill/craft/sewing
	verbage_simple = "缝制"
	verbage = "缝制"
	craftdiff = 0

/datum/crafting_recipe/roguetown/survival/tribalrags
	display_category = ITEM_CAT_GARMENT_COMMON
	name = "部族破布衣"
	category = "服饰"
	result = /obj/item/clothing/suit/roguetown/shirt/tribalrag
	reqs = list(
		/obj/item/natural/hide = 1,
		/obj/item/natural/fibers = 1,
		)
	sellprice = 6
	tools = list(/obj/item/needle)
	skillcraft = /datum/skill/craft/sewing
	verbage_simple = "缝制"
	verbage = "缝制"
	craftdiff = 0

/datum/crafting_recipe/roguetown/leather/neck/leather_collar
	display_category = ITEM_CAT_ARMOR_NECK
	name = "皮革颈圈"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/collar/leather
	reqs = list(/obj/item/natural/hide/cured = 1)
	tools = list(/obj/item/needle)
	time = 8 SECONDS
	category = "皮革工艺"
	subcategory = CAT_NONE
	always_availible = TRUE

/datum/crafting_recipe/roguetown/leather/neck/catbell_collar
	display_category = ITEM_CAT_ARMOR_NECK
	name = "猫铃颈圈"
	result = /obj/item/clothing/neck/roguetown/collar/catbell
	reqs = list(/obj/item/natural/hide/cured = 1, /obj/item/catbell = 1)
	tools = list(/obj/item/needle)
	time = 10 SECONDS
	category = "皮革工艺"
	subcategory = CAT_NONE
	always_availible = TRUE

/datum/crafting_recipe/roguetown/leather/neck/cowbell_collar
	display_category = ITEM_CAT_ARMOR_NECK
	name = "牛铃颈圈"
	result = /obj/item/clothing/neck/roguetown/collar/cowbell
	reqs = list(/obj/item/natural/hide/cured = 1, /obj/item/catbell/cow = 1)
	tools = list(/obj/item/needle)
	time = 10 SECONDS
	category = "皮革工艺"
	subcategory = CAT_NONE
	always_availible = TRUE

/datum/crafting_recipe/roguetown/leather/neck/leather_leash
	display_category = ITEM_CAT_TAILOR_MISC
	name = "皮制牵绳"
	result = /obj/item/leash/leather
	reqs = list(/obj/item/natural/hide/cured = 1)
	tools = list(/obj/item/needle)
	time = 10 SECONDS
	category = "皮革工艺"
	subcategory = CAT_NONE
	always_availible = TRUE

/datum/crafting_recipe/roguetown/survival/goodluckcharm
	display_category = ITEM_CAT_TAILOR_MISC
	name = "幸运护符"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/luckcharm // +1 fortune when worn
	reqs = list(
		/obj/item/natural/rabbitsfoot = 1,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0

// BOUQUETS & CROWNS

/datum/crafting_recipe/roguetown/survival/bouquet_rosa
	display_category = ITEM_CAT_TAILOR_MISC
	name = "玫瑰花束"
	category = "服饰"
	result = /obj/item/bouquet/rosa
	reqs = list(
		/obj/item/alch/rosa = 4,
		/obj/item/natural/fibers = 2,
		/obj/item/paper/scroll = 1,
		)
	craftdiff = 0
	verbage_simple = "整理"
	verbage = "整理"

/datum/crafting_recipe/roguetown/survival/bouquet_rosa/alt
	name = "玫瑰花束（另一款）"
	result = /obj/item/bouquet/rosa/alt

/datum/crafting_recipe/roguetown/survival/bouquet_azurosa
	display_category = ITEM_CAT_TAILOR_MISC
	name = "蔚蓝玫瑰花束"
	category = "Clothes"
	result = /obj/item/bouquet/azurosa
	reqs = list(
		/obj/item/alch/azurosa = 4,
		/obj/item/natural/fibers = 2,
		/obj/item/paper/scroll = 1,
		)
	craftdiff = 0
	verbage_simple = "整理"
	verbage = "整理"

/datum/crafting_recipe/roguetown/survival/bouquet_azurosa/alt
	name = "蔚蓝玫瑰花束（另一款）"
	result = /obj/item/bouquet/rosa/blue

/datum/crafting_recipe/roguetown/survival/bouquet_salvia
	display_category = ITEM_CAT_TAILOR_MISC
	name = "鼠尾草花束"
	category = "服饰"
	result = /obj/item/bouquet/salvia
	reqs = list(
		/obj/item/alch/salvia = 4,
		/obj/item/natural/fibers = 2,
		/obj/item/paper/scroll = 1,
		)
	craftdiff = 0
	verbage_simple = "整理"
	verbage = "整理"

/datum/crafting_recipe/roguetown/survival/bouquet_matricaria
	display_category = ITEM_CAT_TAILOR_MISC
	name = "洋甘菊花束"
	category = "服饰"
	result = /obj/item/bouquet/matricaria
	reqs = list(
		/obj/item/alch/matricaria = 4,
		/obj/item/natural/fibers = 2,
		/obj/item/paper/scroll = 1,
		)
	craftdiff = 0
	verbage_simple = "整理"
	verbage = "整理"

/datum/crafting_recipe/roguetown/survival/bouquet_calendula
	display_category = ITEM_CAT_TAILOR_MISC
	name = "金盏花花束"
	category = "服饰"
	result = /obj/item/bouquet/calendula
	reqs = list(
		/obj/item/alch/calendula = 4,
		/obj/item/natural/fibers = 2,
		/obj/item/paper/scroll = 1,
		)
	craftdiff = 0
	verbage_simple = "整理"
	verbage = "整理"

/datum/crafting_recipe/roguetown/survival/flowercrown_rosa
	display_category = ITEM_CAT_TAILOR_MISC
	name = "玫瑰花冠"
	category = "服饰"
	result = /obj/item/flowercrown/rosa
	reqs = list(
		/obj/item/alch/rosa = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_salvia
	display_category = ITEM_CAT_TAILOR_MISC
	name = "鼠尾草花冠"
	category = "服饰"
	result = /obj/item/flowercrown/salvia
	reqs = list(
		/obj/item/alch/salvia = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_azurosa
	display_category = ITEM_CAT_TAILOR_MISC
	name = "蔚蓝玫瑰花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/azurosa
	reqs = list(
		/obj/item/alch/azurosa = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_azalea_blue
	display_category = ITEM_CAT_TAILOR_MISC
	name = "蓝杜鹃花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/azalea_blue
	reqs = list(
		/obj/item/alch/azalea = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_azalea_pink
	display_category = ITEM_CAT_TAILOR_MISC
	name = "粉杜鹃花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/azalea_pink
	reqs = list(
		/obj/item/alch/azalea/pink = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_azalea_mixed
	display_category = ITEM_CAT_TAILOR_MISC
	name = "双色杜鹃花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/azalea_mixed
	reqs = list(
		/obj/item/alch/azalea = 2,
		/obj/item/alch/azalea/pink = 2,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_matricaria
	name = "洋甘菊花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/matricaria
	reqs = list(
		/obj/item/alch/matricaria = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_calendula
	name = "金盏花花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/calendula
	reqs = list(
		/obj/item/alch/calendula = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_manabloom
	name = "法绽花花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/manabloom
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/manabloom = 4,
		/obj/item/natural/fibers = 2,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_rosa_thorns
	name = "带刺玫瑰花冠"
	category = "Clothes"
	result = /obj/item/flowercrown/rosa/thorns
	reqs = list(
		/obj/item/natural/fibers = 2,
		/obj/item/natural/thorn = 2,
		/obj/item/alch/rosa = 3,
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

/datum/crafting_recipe/roguetown/survival/flowercrown_rosa_gray
	name = "花冠（灰色）"
	category = "Clothes"
	result = /obj/item/flowercrown/rosa/dyecrown
	reqs = list(
		/obj/item/natural/fibers = 2
		)
	craftdiff = 0
	verbage_simple = "系扎"
	verbage = "系扎"

// Amulet
/datum/crafting_recipe/roguetown/survival/pearlcross
	display_category = ITEM_CAT_TAILOR_MISC
	name = "珍珠护符"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/pearl
	reqs = list(
		/obj/item/natural/fibers = 1,
		/obj/item/pearl = 3,
		)
	craftdiff = 2

/datum/crafting_recipe/roguetown/survival/bpearlcross
	display_category = ITEM_CAT_TAILOR_MISC
	name = "蓝色珍珠护符"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/bpearl
	reqs = list(
		/obj/item/natural/fibers = 1,
		/obj/item/pearl/blue = 3,
		)
	craftdiff = 2

/datum/crafting_recipe/roguetown/survival/shellnecklace
	display_category = ITEM_CAT_TAILOR_MISC
	name = "牡蛎贝壳项链"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/shell
	reqs = list(
		/obj/item/oystershell = 5,
		/obj/item/natural/fibers = 1,
		)

/datum/crafting_recipe/roguetown/survival/shellbracelet
	display_category = ITEM_CAT_TAILOR_MISC
	name = "贝壳手环"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/shell/bracelet
	reqs = list(
		/obj/item/oystershell = 3,
		/obj/item/natural/fibers = 1,
		)

/datum/crafting_recipe/roguetown/survival/abyssoramulet
	display_category = ITEM_CAT_TAILOR_MISC
	name = "阿比索尔护符"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/abyssor
	reqs = list(
		/obj/item/natural/fibers = 1,
		/obj/item/pearl/blue = 1,
		)

/datum/crafting_recipe/roguetown/survival/woodcross
	display_category = ITEM_CAT_TAILOR_MISC
	name = "木制教十字"
	category = "服饰"
	result = /obj/item/clothing/neck/roguetown/psicross/wood
	reqs = list(
		/obj/item/natural/fibers = 2,
		/obj/item/grown/log/tree/stick = 2,
		)

/datum/crafting_recipe/roguetown/survival/wickercloak
	display_category = ITEM_CAT_GARMENT_COMMON
	name = "柳枝斗篷"
	category = "服饰"
	result = /obj/item/clothing/cloak/wickercloak
	reqs = list(
		/obj/item/natural/dirtclod = 1,
		/obj/item/grown/log/tree/stick = 5,
		/obj/item/natural/fibers = 3,
		)
	craftdiff = 0

/datum/crafting_recipe/roguetown/survival/mentorhat
	name = "旧竹笠"
	category = "服饰"
	result = /obj/item/clothing/head/roguetown/mentorhat
	reqs = list(
		/obj/item/grown/log/tree/small = 1,
		/obj/item/grown/log/tree/stick = 2,
		/obj/item/natural/fibers = 2,
		)
	skillcraft = /datum/skill/craft/crafting
	craftdiff = 3

/datum/crafting_recipe/roguetown/survival/decorative_mentorhat
	name = "装饰竹笠"
	category = "Clothes"
	result = /obj/item/clothing/head/roguetown/mentorhat/decorative
	reqs = list(
		/obj/item/grown/log/tree/small = 1,
		/obj/item/grown/log/tree/stick = 2,
		/obj/item/natural/fibers = 2,
		)
	skillcraft = /datum/skill/craft/crafting
	craftdiff = 1
