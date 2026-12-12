/obj/item/clothing/head/roguetown/helmet/heavy/astratan
	name = "阿斯特拉塔头盔"
	desc = "鎏金与镀银的金属交相辉映，令这顶受过祝圣的头盔焕发出阿斯特拉塔圣战士特有的灿烂光彩。"
	icon_state = "astratanhelm"
	item_state = "astratahnelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/obj/item/clothing/head/roguetown/helmet/heavy/astratan/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]将[W]装到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		if(choice in GLOB.pridelist)
			detail_color = GLOB.pridelist[choice]
			detail_tag = "_detailp"
		else
			detail_color = GLOB.colorlist[choice]
			detail_tag = "_detail"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()
	if(istype(W, /obj/item/clothing/head/roguetown/veiled) && !altdetail_tag)
		var/choicealt = input(user, "选择一种颜色。", "面纱") as anything in GLOB.colorlist
		user.visible_message(span_warning("[user]将[W]装到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		altdetail_color = GLOB.colorlist[choicealt]
		altdetail_tag = "_detailalt"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/heavy/astratan/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon(icon, "[icon_state][detail_tag]"))
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)
	if(get_altdetail_tag())
		var/mutable_appearance/pic2 = mutable_appearance(icon(icon, "[icon_state][altdetail_tag]"))
		pic2.appearance_flags = RESET_COLOR
		if(get_altdetail_color())
			pic2.color = get_altdetail_color()
		add_overlay(pic2)

/obj/item/clothing/head/roguetown/helmet/heavy/astratan/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("桶盔、糖锥盔及其装饰款还可以用护士面纱装点。")


/obj/item/clothing/head/roguetown/helmet/heavy/malum
	name = "玛勒姆之盔"
	desc = "这顶头盔锻成煤黑之色，面甲上铭有一柄带徽记的利刃，时刻提醒着佩戴者玛勒姆那强而有力的注视。"
	icon_state = "malumhelm"
	item_state = "malumhelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2


/obj/item/clothing/head/roguetown/helmet/heavy/necran
	name = "内克拉头盔"
	desc = "这是最幽深的黑色。这顶带兜盔让人联想到刽子手的头颅，使见者不禁心生恐惧，仿佛自己也将很快面对冥下少女。"
	icon_state = "necranhelm"
	item_state = "necranhelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/obj/item/clothing/head/roguetown/helmet/heavy/pestran
	name = "佩斯特拉头盔"
	desc = "这是她的圣殿武士所佩戴的兜帽头盔，无论疫病横行之时还是鏖战正酣之际都极为合适。"
	icon_state = "pestranhelm"
	item_state = "pestranhelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/obj/item/clothing/head/roguetown/helmet/heavy/pestran/equipped(mob/living/carbon/user, slot)
	. = ..()
	if(slot == SLOT_HEAD)
		ADD_TRAIT(user, TRAIT_NOSTINK, "[type]")

/obj/item/clothing/head/roguetown/helmet/heavy/pestran/dropped(mob/living/carbon/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_NOSTINK, "[type]")

/obj/item/clothing/head/roguetown/helmet/heavy/eoran
	name = "伊欧拉头盔"
	desc = "这顶以柔和粉色与米色打造的头盔呈现出一副美丽面容，使人想起伊欧拉的优雅。"
	icon_state = "eorahelm"
	item_state = "eorahelm"
	emote_environment = 3
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/// Unused for now - Undivided rewrite pending!!
/obj/item/clothing/head/roguetown/helmet/heavy/silversallet
	name = "圣堂武士镀银萨雷特盔"
	desc = "合一派的费伦提亚支派将这顶镀银比武盔视为希望的象征。戴上它的人都曾立誓，为众生福祉甘愿献出生命。为捍卫诸神的意志，再大的代价也值得。"
	icon_state = "silversallet"
	item_state = "silversallet"

/obj/item/clothing/head/roguetown/helmet/heavy/silversallet/attackby(obj/item/attacked_item, mob/living/user, params)
	..()
	if(istype(attacked_item, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]将[attacked_item]装到了[src]上。"))
		user.transferItemToLoc(attacked_item, src, FALSE, FALSE)
		if(choice in GLOB.pridelist)
			detail_color = GLOB.pridelist[choice]
			detail_tag = "_detailp"
		else
			detail_color = GLOB.colorlist[choice]
			detail_tag = "_detail"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/heavy/silversallet/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon(icon, "[icon_state][detail_tag]"))
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/heavy/see_alt
	name = "圣堂武士桶盔"
	desc = "这顶镀金桶盔饰有阿斯特拉塔的圣徽，曾在圣战中为人们点亮希望。\
	舍身的英雄啊，莫惧眼前之敌，这才是第一轮交锋。"
	worn_x_dimension = 64
	worn_y_dimension = 64
	icon_state = "crusader_bucket"//Edit of a Stonekeep sprite
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	unenchantable = TRUE
	smeltresult = null
