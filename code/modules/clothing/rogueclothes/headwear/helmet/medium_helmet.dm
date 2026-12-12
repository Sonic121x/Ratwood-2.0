/obj/item/clothing/head/roguetown/helmet
	icon = 'icons/roguetown/clothing/head.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/head.dmi'
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_HIP
	name = "简易头盔"
	desc = "一顶设计再朴素不过的头盔。"
	body_parts_covered = HEAD|HAIR|NOSE
	icon_state = "nasal"
	sleevetype = null
	sleeved = null
	resistance_flags = FIRE_PROOF
	armor = ARMOR_PLATE
	clothing_flags = CANT_SLEEP_IN
	dynamic_hair_suffix = "+generic"
	bloody_icon_state = "helmetblood"
	equip_sound = 'sound/foley/equip/equip_armor.ogg'
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	sewrepair = FALSE
	blocksound = PLATEHIT
	max_integrity = ARMOR_INT_HELMET_STEEL
	grid_height = 64
	grid_width = 64
	experimental_onhip = TRUE
	experimental_inhand = TRUE
	chunkcolor = "#8c9599"
	material_category = ARMOR_MAT_LEATHER

/obj/item/clothing/head/roguetown/helmet/getonmobprop(tag)
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -5,"sy" = -3,"nx" = 0,"ny" = 0,"wx" = 0,"wy" = -3,"ex" = 2,"ey" = -3,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 8)
			if("onbelt")
				return list("shrink" = 0.42,"sx" = -3,"sy" = -8,"nx" = 6,"ny" = -8,"wx" = -1,"wy" = -8,"ex" = 3,"ey" = -8,"nturn" = 180,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 1,"sflip" = 0,"wflip" = 0,"eflip" = 8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/clothing/head/roguetown/helmet/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/skullcap
	name = "铁制骷髅帽"
	desc = "一顶护住头顶的铁盔。"
	icon_state = "iskullcap"
	body_parts_covered = HEAD|HAIR
	max_integrity = ARMOR_INT_HELMET_IRON
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/head/roguetown/helmet/skullcap/steel
	name = "钢制骷髅帽"
	desc = "一顶护住头顶的钢盔。"
	icon_state = "skullcap"
	body_parts_covered = HEAD|HAIR
	max_integrity = ARMOR_INT_HELMET_STEEL
	smeltresult = /obj/item/ingot/steel

// Copper lamellar cap
/obj/item/clothing/head/roguetown/helmet/coppercap
	name = "札甲帽"
	desc = "一顶由铜制成的厚重札甲帽。尽管材质原始，但这种设计依然有效，足以保护头部。"
	icon_state = "lamellar"
	smeltresult = /obj/item/ingot/copper
	armor = ARMOR_LEATHER
	max_integrity = ARMOR_INT_HELMET_LEATHER

/obj/item/clothing/head/roguetown/helmet/horned
	name = "角饰帽"
	desc = "一顶两侧伸出双角的铁盔。"
	icon_state = "hornedcap"
	body_parts_covered = HEAD|HAIR
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/winged
	name = "翼饰帽"
	desc = "一顶两侧饰有双翼的头盔。"
	icon_state = "wingedcap"
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	worn_x_dimension = 64
	worn_y_dimension = 64
	body_parts_covered = HEAD|HAIR
	dropshrink = null

/obj/item/clothing/head/roguetown/helmet/kettle
	name = "锅盔"
	desc = "一顶保护头顶与两侧的钢盔。"
	icon_state = "kettle"
	body_parts_covered = HEAD|HAIR|EARS
	armor = ARMOR_PLATE

/obj/item/clothing/head/roguetown/helmet/kettle/shadow
	color = "#323232"

/obj/item/clothing/head/roguetown/helmet/kettle/iron
	name = "铁锅盔"
	desc = "一顶铁制锅盔，可保护头顶与头部两侧。"
	icon_state = "ikettle"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/kettle/ancient
	name = "古老的锅盔"
	desc = "一顶经过打磨的吉尔青铜锅盔，保护着头顶和两侧。当涉及不洁之战时，绝不能阻挡齐佐的凝视。不死弩炮手们践行着一种奇特的方法，将染色的布料系在盔檐周围；难道他们，也能思考和产生联想吗？"
	icon_state = "ancientkettle"
	smeltresult = /obj/item/ingot/aaslag
	material_category = ARMOR_MAT_PLATE
	chunkcolor = "#532e25"

/obj/item/clothing/head/roguetown/helmet/kettle/ancient/decrepit
	name = "破旧的锅盔"
	desc = "一顶磨损的青铜锅盔，保护着头顶和两侧。戴在复活的征召兵头皮上，这是极恶势力即将围城的前兆；而戴在毫无血肉的弩炮手头骨上，这多半意味着你该趴下了。"
	max_integrity = ARMOR_INT_HELMET_DECREPIT
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/head/roguetown/helmet/kettle/wide
	name = "宽檐锅盔"
	desc = "一顶保护头顶与两侧的钢盔。这顶看起来比其他同类更宽。"
	icon_state = "kettlewide"

/obj/item/clothing/head/roguetown/helmet/kettle/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		if(choice in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/kettle/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/sallet
	name = "萨雷特盔"
	icon_state = "sallet"
	desc = "一顶保护耳部的钢盔。"
	smeltresult = /obj/item/ingot/steel
	body_parts_covered = HEAD|HAIR|EARS

/obj/item/clothing/head/roguetown/helmet/sallet/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/feather) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "羽饰") as anything in GLOB.colorlist + GLOB.pridelist
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detailalt"
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		if(choice in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/sallet/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/sallet/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/sallet/iron
	name = "铁萨勒盔"
	icon_state = "isallet"
	desc = "一顶保护耳部的铁盔。"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/sallet/visored
	name = "带面罩萨勒盔"
	desc = "一顶保护耳朵、鼻子与眼睛的钢盔。"
	icon_state = "sallet_visor"
	adjustable = CAN_CADJUST
	flags_inv = HIDEFACE|HIDEHAIR
	flags_cover = HEADCOVERSEYES
	body_parts_covered = HEAD|EARS|HAIR|NOSE|EYES
	block2add = FOV_BEHIND
	smelt_bar_num = 2
	armor = ARMOR_PLATE

/obj/item/clothing/head/roguetown/helmet/sallet/visored/ComponentInitialize()
	..()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/sallet/visored/gilded
	name = "镀金面甲萨莱特盔"
	desc = "饰有镀金边缘的钢盔，可保护耳朵、鼻子和双眼。"
	icon_state = "gildedsallet_visor"
	item_state = "gildedsallet_visor"

/obj/item/clothing/head/roguetown/helmet/sallet/visored/shadow
	color = "#323232"

/obj/item/clothing/head/roguetown/helmet/sallet/shishak
	name = "钢希沙克盔"
	desc = "一顶阿夫尼克风格的平顶装饰钢盔，顶部带有尖刺，垂落的锁子甲层可保护头部两侧甚至颈部。"
	body_parts_covered = HEAD|EARS|HAIR|NECK
	max_integrity = ARMOR_INT_HELMET_STEEL + 50
	icon_state = "shishak"

/obj/item/clothing/head/roguetown/helmet/sallet/shishak
	name = "钢希沙克盔"
	desc = "一顶阿夫尼克风格的平顶装饰钢盔，顶部带有尖刺，垂落的锁子甲层可保护头部两侧甚至颈部。"
	body_parts_covered = HEAD|EARS|HAIR|NECK
	max_integrity = ARMOR_INT_HELMET_STEEL + 50
	icon_state = "shishak"

/obj/item/clothing/head/roguetown/helmet/sallet/hussarhelm
	name = "骠骑兵头盔"
	desc = "一顶由察瓦尔泰基骠骑兵佩戴的头盔，造型华丽，设计用于在冲锋时保护佩戴者免受流矢与弩箭袭击。"
	body_parts_covered = HEAD|EARS|HAIR|NECK
	max_integrity = ARMOR_INT_HELMET_STEEL + 50
	icon_state = "hussarhelm"

/obj/item/clothing/head/roguetown/helmet/sallet/visored/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), HIDEHAIR, null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Sallet. Does not hide anything when opened.

/obj/item/clothing/head/roguetown/helmet/sallet/visored/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/feather) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "羽饰") as anything in GLOB.colorlist + GLOB.pridelist
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detailalt"
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		if(choice in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/sallet/visored/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/sallet/visored/iron
	name = "铁带面罩萨勒盔"
	icon_state = "isallet_visor"
	desc = "一顶保护耳朵、鼻子与眼睛的铁盔。"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/sallet/visored/snouted
	name = "带吻部面罩萨雷特盔"
	desc = "一顶钢制“萨雷特”式头盔，配有可调面罩，其护颌前伸成口鼻状。深受有吻部者喜爱。滚开，你这卑贱的乞丐！"
	icon_state = "sallet_visor_s"

/obj/item/clothing/head/roguetown/helmet/sallet/visored/iron/snouted
	name = "带吻部面罩铁制萨雷特盔"
	desc = "一顶铁制“萨雷特”式头盔，配有可调面罩，其护颌前伸以容纳吻部，深受有吻部者喜爱。怎么，这是出来散步了？"
	icon_state = "isallet_visor_s"

/// The raised visor hides part of the plume, so these keep their own raised visor overlays
/obj/item/clothing/head/roguetown/helmet/sallet/visored/snouted/get_detail_state(base_state)
	if(base_state == "[initial(icon_state)]_t")
		return base_state
	return ..()

/obj/item/clothing/head/roguetown/helmet/sallet/visored/iron/snouted/get_detail_state(base_state)
	if(base_state == "[initial(icon_state)]_t")
		return base_state
	return ..()

/obj/item/clothing/head/roguetown/helmet/sallet/elven
	desc = "一顶覆有薄金镀层、专为精灵林地守卫打造的钢盔。"
	icon_state = "bascinet_novisor"
	item_state = "bascinet_novisor"
	color = COLOR_ASSEMBLY_GOLD

/obj/item/clothing/head/roguetown/helmet/sallet/zyb
	name = "库拉赫德"
	desc = "一顶结实的锥形头盔，在帝国历次征战中都立下过功劳。成千上万顶这样的头盔随军起伏前行时，蔚为壮观。比丢了它更丢脸的，只有把自己的勋章也弄丢。"
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	icon_state = "raneshen"
	worn_x_dimension = 64
	worn_y_dimension = 64
	bloody_icon = 'icons/effects/blood64.dmi'

/obj/item/clothing/head/roguetown/helmet/bronze
	name = "青铜伊利里亚头盔"
	desc = "一顶青铜头盔，其设计古老得超乎想象。盔顶装有一枚装饰性徽记，千年来 \
	一直引发学术争论——它究竟是星辰、漩涡，还是太阳？</br>徽记后方 \
	有一处凹槽，用于安装羽饰。插上一根羽毛，就能展示你所属阵营的色彩。"
	armor = ARMOR_PLATE
	max_integrity = ARMOR_INT_HELMET_HEAVY_BRONZE - 25 //Close, but no cigar.
	body_parts_covered = HEAD|HAIR|EARS
	icon_state = "bronzehelmet"
	item_state = "bronzehelmet"
	worn_x_dimension = 64
	worn_y_dimension = 64
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	smeltresult = /obj/item/ingot/bronze

/obj/item/clothing/head/roguetown/helmet/bronze/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/feather) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "巨羽饰") as anything in GLOB.colorlist
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/bronze/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/bronzegladiator
	name = "青铜穆尔米洛盔"
	desc = "一顶青铜头盔，以布满孔洞的面罩遮蔽佩戴者的面容；它既是萨雷特盔的远祖，也是萨伏依盔的远祖，  \
	 既能提供极佳的防护，又能确保佩戴者不会因为自己喷出的战意热气而窒息。 </br>在所有演艺 \
	劳作中，没有什么比  在乌尔-西昂废墟之巅重演拉沃克斯与格拉加尔的对决更盛大——那传说中并非 \
	一尊触须星辰，而是一位高耸的替身斗士；  由大魔君雕凿而成，是一切正义与骑士精神之人的反面。"
	armor = ARMOR_PLATE
	max_integrity = ARMOR_INT_HELMET_HEAVY_BRONZE - 100
	armor_class = ARMOR_CLASS_LIGHT
	body_parts_covered = FULL_HEAD
	icon_state = "bronzemurmillo"
	item_state = "bronzemurmillo"
	smeltresult = /obj/item/ingot/bronze

/obj/item/clothing/head/roguetown/helmet/bronzegladiator/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		if(choice in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/bronzegladiator/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)


/obj/item/clothing/head/roguetown/helmet/sallet/beastskull
	name = "兽首骨盔"
	desc = "一颗长角野兽的头骨，被雕琢并制成头盔，内侧还嵌入了一顶钢制护顶帽。"
	icon_state = "marauder_head"
	body_parts_covered = HEAD|EARS|HAIR
	max_integrity = ARMOR_INT_HELMET_STEEL + 50
	smeltresult = /obj/item/ingot/steel
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	worn_x_dimension = 64
	worn_y_dimension = 64
	bloody_icon = 'icons/effects/blood64.dmi'

/obj/item/clothing/head/roguetown/helmet/otavan
	name = "奥塔瓦头盔"
	desc = "一顶奥塔瓦制式的头盔，结构类似赛顿式阿米特盔，但配有棱角分明的开缝面罩。"
	icon_state = "otavahelm"
	item_state = "otavahelm"
	adjustable = CAN_CADJUST
	emote_environment = 3
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

	detail_tag = "_detail"
	color = "#FFFFFF"
	detail_color = "#e08828"

/obj/item/clothing/head/roguetown/helmet/otavan/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/otavan/getonmobprop(tag)
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.4,"sx" = -5,"sy" = -3,"nx" = 0,"ny" = 0,"wx" = 0,"wy" = -3,"ex" = 2,"ey" = -3,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 8)
			if("onbelt")
				return list("shrink" = 0.32,"sx" = -3,"sy" = -8,"nx" = 6,"ny" = -8,"wx" = -1,"wy" = -8,"ex" = 3,"ey" = -8,"nturn" = 180,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 1,"sflip" = 0,"wflip" = 0,"eflip" = 8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/clothing/head/roguetown/helmet/otavan/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), HIDEEARS, null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Otavan. Only hides ears when open.
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/elvenbarbute
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_HIP
	name = "精灵巴尔布特盔"
	desc = "它能紧贴精灵的头部轮廓，并为他们更尖的耳朵留有专门的开槽。"
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	icon_state = "elven_barbute_full"
	item_state = "elven_barbute_full"
	armor = ARMOR_PLATE
	clothing_flags = 0
	block2add = FOV_BEHIND
	detail_tag = "_detail"
	detail_color = "#FFFFFF"

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/shadow
	color = "#402c56"
	detail_color = "#cb9d06"

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/shadow/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged
	name = "翼饰精灵巴尔布特盔"
	desc = "精灵巴尔布特盔的翼饰版本。他们一向以虚荣闻名。"
	icon_state = "elven_barbute_winged"
	item_state = "elven_barbute_winged"

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged/shadow
	color = "#402c56"
	detail_color = "#cb9d06"

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged/shadow/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/blackoak
	desc = "一顶覆有薄金镀层、专为精灵林地守卫打造的精灵巴尔布特盔。"
	color = COLOR_ASSEMBLY_GOLD
	detail_color = COLOR_ASSEMBLY_GOLD

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/blackoak/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged/blackoak
	desc = "覆有薄金镀层、专为精灵林地守卫打造的翼饰精灵巴尔布特盔。"
	color = COLOR_ASSEMBLY_GOLD
	detail_color = COLOR_ASSEMBLY_GOLD

/obj/item/clothing/head/roguetown/helmet/elvenbarbute/winged/blackoak/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/head/roguetown/helmet/bascinet
	name = "盆盔"
	desc = "一顶钢制盆盔。虽然没有面罩，但仍能保护头部与耳朵。"
	icon_state = "bascinet_novisor"
	item_state = "bascinet_novisor"
	emote_environment = 3
	body_parts_covered = HEAD|HAIR|EARS
	flags_inv = HIDEHAIR
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel

/obj/item/clothing/head/roguetown/helmet/bascinet/ComponentInitialize()
	..()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/bascinet/aventail
	name = "护颈帘盆盔"
	desc = "附有厚实锁甲护颈帘的钢制盆盔。对于未经锁甲负重训练的人，它会加重肩部负担，\
	但防护范围与耐用性均十分出色。"
	icon_state = "aventail"
	item_state = "aventail"
	body_parts_covered = HEAD|HAIR|EARS|MOUTH|NECK
	block2add = FOV_BEHIND
	armor_class = ARMOR_CLASS_HEAVY

/obj/item/clothing/head/roguetown/helmet/bascinet/iron
	name = "铁制盆盔"
	desc = "许多带面甲的大盔都由这种铁制盆盔演变而来。它虽没有面甲，仍能护住头部和双耳。"
	icon_state = "ibascinet"
	item_state = "ibascinet"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/bascinet/iron/aventail
	name = "铁制护颈帘盆盔"
	desc = "铁制盆盔配上厚实的锁甲护颈帘，防护周全，也十分耐用。\
	只是没受过锁甲负重训练的人戴上它，肩膀可要吃些苦头。"
	icon_state = "iaventail"
	item_state = "iaventail"
	body_parts_covered = HEAD|HAIR|EARS|MOUTH|NECK
	block2add = FOV_BEHIND
	armor_class = ARMOR_CLASS_MEDIUM

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface
	name = "猪面盆盔"
	desc = "一顶带猪面面罩的钢制盆盔，可保护整个头部与面部。插上一根羽毛，展示你的家族或效忠色彩。"
	icon_state = "hounskull"
	item_state = "hounskull"
	adjustable = CAN_CADJUST
	emote_environment = 3
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), (HIDEEARS|HIDEHAIR), null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Standard helmet
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/feather) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "羽饰") as anything in GLOB.colorlist + GLOB.pridelist
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull
	name = "犬首盆盔"
	desc = "一顶带锥形面罩的盆盔，深受有吻部和须毛者喜爱。可在边缘插上一根羽毛以展示你的效忠色彩。"
	icon_state = "bascinet"


/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), (HIDEEARS|HIDEHAIR), null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Standard helmet
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/feather) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "羽饰") as anything in GLOB.colorlist
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()
	if(istype(W, /obj/item/natural/cloth) && !altdetail_tag)
		var/choicealt = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		altdetail_color = GLOB.colorlist[choicealt]
		altdetail_tag = "_detailalt"
		if(choicealt in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()


/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)
	if(get_altdetail_tag())
		var/mutable_appearance/pic2 = mutable_appearance(icon, "[get_detail_state(icon_state)][altdetail_tag]")
		pic2.appearance_flags = RESET_COLOR
		if(get_altdetail_color())
			pic2.color = get_altdetail_color()
		add_overlay(pic2)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/shadowplate
	name = "笑面盆盔"
	desc = "一顶由卓尔匠人打造的头盔，饰有金色花冠，面甲呈咧嘴笑脸状。"
	icon_state = "drowhelm"
	item_state = "drowhelm"

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface
	name = "圆面盆盔"
	desc = "一顶带锥形面罩的盆盔，深受没有吻部与须毛者喜爱。可在边缘插上一根羽毛或一段布料，以展示你的效忠色彩。"
	icon_state = "roundface"
	item_state = "roundface"
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/64x64/head.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	worn_x_dimension = 64
	worn_y_dimension = 64

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), (HIDEEARS|HIDEHAIR), null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Standard helmet
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !altdetail_tag)
		var/choicealt = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		altdetail_color = GLOB.colorlist[choicealt]
		altdetail_tag = "_detailalt"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)
	if(get_altdetail_tag())
		var/mutable_appearance/pic2 = mutable_appearance(icon, "[get_detail_state(icon_state)][altdetail_tag]")
		pic2.appearance_flags = RESET_COLOR
		if(get_altdetail_color())
			pic2.color = get_altdetail_color()
		add_overlay(pic2)

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/snouted
	name = "带吻部圆面盆盔"
	desc = "一顶带锥形面罩的盆盔，为有吻部者将面罩前伸成口鼻状。可在边缘插上一根羽毛或一段布料，以展示你的效忠色彩。"
	icon_state = "roundface_s"
	item_state = "roundface_s"

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/iron
	name = "铁制圆面盆盔"
	desc = "一顶带锥形面罩的铁制盆盔，深受没有吻部与触须者喜爱。可在盔缘插上一根羽毛或一段布料，以表明你的效忠对象。"
	icon_state = "iroundface"
	item_state = "iroundface"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/iron/snouted
	name = "带吻部铁制圆面盆盔"
	desc = "一顶带锥形面罩的铁制盆盔，面罩前伸以容纳吻部。可在盔缘插上一根羽毛或一段布料，以表明你的效忠对象。"
	icon_state = "iroundface_s"
	item_state = "iroundface_s"

/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan
	name = "\proper 伊特鲁斯卡盆盔"
	desc = "一顶带直式面罩的钢制盆盔，也就是\"掀面式盆盔\"，会大幅限制视野。它虽最早诞生于伊特鲁斯卡，如今也在格伦泽尔霍夫特广为使用。"
	icon_state = "klappvisier"
	item_state = "klappvisier"
	adjustable = CAN_CADJUST
	emote_environment = 3
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2

/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan/attackby(obj/item/W, mob/living/user, params)
	..()
	if(istype(W, /obj/item/natural/cloth) && !detail_tag)
		var/choice = input(user, "选择一种颜色。", "盔饰环") as anything in GLOB.colorlist + GLOB.pridelist
		user.visible_message(span_warning("[user]把[W]加到了[src]上。"))
		user.transferItemToLoc(W, src, FALSE, FALSE)
		detail_color = GLOB.colorlist[choice]
		detail_tag = "_detail"
		if(choice in GLOB.pridelist)
			detail_tag = "_detailp"
		update_icon()
		if(loc == user && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), (HIDEEARS|HIDEHAIR), null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Standard helmet
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/kettle/jingasa
	name = "阵笠"
	desc = "一顶以钢加固的锥形帽，边缘饰有布料装饰。它在保护头部与耳朵的同时，也能为眼睛遮挡阳光。"
	icon_state = "kazengunmedhelm"
	item_state = "kazengunmedhelm"
	detail_tag = "_detail"
	detail_color = "#FFFFFF"

/obj/item/clothing/head/roguetown/helmet/kettle/jingasa/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[get_detail_state(icon_state)][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/nasal
	name = "护鼻盔"

/obj/item/clothing/head/roguetown/helmet/nasal/iron
	name = "铁制护鼻盔"
	icon_state = "inasal"
	desc = "一顶式样再简单不过的铁盔。"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/winged/iron
	name = "铁制翼饰盔"
	desc = "一顶两侧各饰有一只羽翼的头盔。"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON
	icon_state = "iwingedcap"

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/iron
	name = "铁制猪面盆盔"
	desc = "铁制盆盔配有猪面状的面甲，可护住整个头部和面部。插上一根羽毛，用它的颜色表明你的家族或效忠对象。"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON
	icon_state = "ipigface"

/obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull/iron
	name = "铁制犬首盆盔"
	desc = "这种铁制盆盔配有锥形面甲，深受有吻部和须毛者喜爱。可在盔缘别上一根羽毛或一截布条，表明你的效忠对象。"
	icon_state = "ihounskull"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

/obj/item/clothing/head/roguetown/helmet/bascinet/etruscan/iron
	name = "铁制伊特鲁斯卡盆盔"
	desc = "一顶配有直式面甲的铁制盆盔，俗称\"掀面式盆盔\"，会大幅限制视野。它最早出自伊特鲁斯卡，如今在格伦泽尔霍夫特也很常见。"
	icon_state = "iklappvisier"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_HELMET_IRON

//............... Eora Helmet ............... //
/obj/item/clothing/head/roguetown/helmet/sallet/eoran
	name = "伊欧拉头盔"
	desc = "一顶朴素却可靠的头盔，锻造风格很典型地属于伊欧拉信徒。其上饰有数圈花环与其他彩色装饰，并附有记述佩戴者所属支部功绩与惩戒的符记。"
	icon_state = "eorahelmsallet"
	item_state = "eorahelmsallet"

// Warden Helmets
/obj/item/clothing/head/roguetown/helmet/bascinet/antler
	name = "守林人头盔"
	desc = "一顶野性十足、带吻部的阿米特盔，向外伸出老赛加羚的大角。山谷居民在荒野中见到这副模样并不会恐惧，因为它只与罗特伍德守林人相关。"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden64.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	icon_state = "wardenhelm"
	adjustable = CAN_CADJUST
	worn_x_dimension = 64
	worn_y_dimension = 64
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2
	experimental_inhand = FALSE
	experimental_onhip = FALSE

/obj/item/clothing/head/roguetown/helmet/bascinet/antler/ComponentInitialize()
	AddComponent(/datum/component/adjustable_clothing, (HEAD|EARS|HAIR), (HIDEEARS|HIDEHAIR), null, 'sound/items/visor.ogg', null, UPD_HEAD)	//Standard helmet
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/head/roguetown/helmet/bascinet/antler/melee
	name = "守林人鹿角盔"
	desc = "一顶野性十足、带吻部的阿米特盔，向外伸出老赛加羚的大角，并以额外钢板加固，用于前线作战。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON + 50

/obj/item/clothing/head/roguetown/helmet/sallet/warden
	flags_inv = HIDEFACE
	body_parts_covered = FULL_HEAD
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND

/obj/item/clothing/head/roguetown/helmet/sallet/warden/wolf
	name = "守林人狼首骨盔"
	desc = "一具巨大而骇人的白色沃尔夫头骨，内侧覆钢并加上衬垫，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生狩猎守林人及其后裔联系在一起。"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden.dmi'
	icon_state = "skullmet_volf"

/obj/item/clothing/head/roguetown/helmet/sallet/warden/goat
	name = "守林人羊首骨盔"
	desc = "一具巨大而骇人的山谷巨公羊角骨，内侧覆钢并加上衬垫，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生林务守卫及其后裔联系在一起。"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden.dmi'
	icon_state = "skullmet_goat"

/obj/item/clothing/head/roguetown/helmet/sallet/warden/bear
	name = "守林人熊首骨盔"
	desc = "一具巨大而骇人的恐熊头骨，内侧覆钢并加上衬垫，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生猎人及其后裔联系在一起。"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden.dmi'
	icon_state = "skullmet_bear"

/obj/item/clothing/head/roguetown/helmet/sallet/warden/rat
	name = "守林人鼠首骨盔"
	desc = "罕见巨鼠的大型骇人头骨，内衬钢板与软垫，配以钢制锁甲面罩和亚麻头巾。这类战利品常见于终生居住在下水道的人及其后裔。"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden.dmi'
	icon_state = "skullmet_rat"

/obj/item/clothing/head/roguetown/helmet/sallet/warden/wolf/melee
	name = "守林人狼首骨盔"
	desc = "一具巨大而骇人的白色沃尔夫头骨，以额外钢板加固用于前线作战，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生猎人及其后裔联系在一起。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON + 50

/obj/item/clothing/head/roguetown/helmet/sallet/warden/goat/melee
	name = "守林人羊首骨盔"
	desc = "一具巨大而骇人的山谷巨公羊角骨，以额外钢板加固用于前线作战，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生猎人及其后裔联系在一起。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON + 50

/obj/item/clothing/head/roguetown/helmet/sallet/warden/bear/melee
	name = "守林人熊首骨盔"
	desc = "一具巨大而骇人的恐熊头骨，以额外钢板加固用于前线作战，再配以钢制链甲面罩与亚麻罩巾一同穿戴。这类战利品常与终生猎人及其后裔联系在一起。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON + 50

/obj/item/clothing/head/roguetown/helmet/sallet/warden/rat/melee
	name = "守林人鼠首骨盔"
	desc = "罕见巨鼠的大型骇人头骨，为前线作战额外加固了钢板，配以钢制锁甲面罩和亚麻头巾。这类战利品常见于终生居住在下水道的人及其后裔。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON + 50

/obj/item/clothing/head/roguetown/roguehood/warden
	name = "守林人兜帽"
	desc = "一顶猎人用皮革兜帽，内有两层亚麻衬里，缝制得比平时更大，好容纳头盔或兽骨头罩。"
	color = null
	icon_state = "wardenhood"
	item_state = "wardenhood"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden.dmi'
	body_parts_covered = NECK
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	dynamic_hair_suffix = ""
	edelay_type = 1
	adjustable = CAN_CADJUST
	toggle_icon_state = TRUE
	max_integrity = 200

/obj/item/clothing/head/roguetown/roguehood/warden/antler
	name = "守林人鹿角兜帽"
	desc = "一顶猎人用皮革兜帽，内有两层亚麻衬里，缝制得比平时更大以容纳头盔，并装上了老赛加羚的大角。"
	icon_state = "wardenhoodalt"
	item_state = "wardenhoodalt"
	icon = 'icons/roguetown/clothing/special/warden.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/warden64.dmi'
	worn_x_dimension = 64
	worn_y_dimension = 64
	bloody_icon = 'icons/effects/blood64.dmi'

//Gronn
/obj/item/clothing/head/roguetown/helmet/nomadhelmet
	name = "游牧头盔"
	desc = "一顶带有皮革护颈的铁盔。"
	icon_state = "nomadhelmet"
	item_state = "nomadhelmet"
	max_integrity = ARMOR_INT_HELMET_LEATHER
	flags_inv = HIDEHAIR
	body_parts_covered = HEAD|HAIR|EARS|NOSE|NECK
	max_integrity = 250
	smeltresult = /obj/item/ingot/iron
	dropshrink = null


	//----------------- CITYWATCH ---------------------
/obj/item/clothing/head/roguetown/helmet/citywatch
	name = "城卫头盔"
	desc = "一顶厚重的头盔，尤为坚固耐用，配发给城卫使用。"
	icon = 'icons/roguetown/clothing/head.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/head.dmi'
	icon_state = "citywatch_helmet"
	item_state = "citywatch_helmet"
	armor_class = ARMOR_CLASS_MEDIUM
	body_parts_covered = FULL_HEAD
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	flags_cover = HEADCOVERSEYES | HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	smeltresult = /obj/item/ingot/steel
	emote_environment = 3
	dropshrink = null
	detail_tag = "_detail"
	var/ducal_color = TRUE

/obj/item/clothing/head/roguetown/helmet/citywatch/Initialize(mapload)
	. = ..()
	if(ducal_color == TRUE)
		if(GLOB.lordprimary)
			lordcolor(GLOB.lordprimary,GLOB.lordsecondary)
		GLOB.lordcolor += src

/obj/item/clothing/head/roguetown/helmet/citywatch/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/head/roguetown/helmet/citywatch/lordcolor(primary,secondary)
	detail_color = primary
	update_icon()
	if(ismob(loc))
		var/mob/L = loc
		L.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/citywatch/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/item/clothing/head/roguetown/helmet/citywatch/captain
	name = "守望队长头盔"
	desc = "一顶素灰色调的重型头盔。正义不偏不倚，理论上你也是如此。"
	ducal_color = FALSE
	detail_color = "#36454F"

/obj/item/clothing/head/roguetown/helmet/sallet/iron/banded
	name = "箍铁头盔"
	desc = "一顶面貌狰狞的半覆面铁角盔，常见于格隆恩与铁锤堡边境的佣兵。他们来自一块战乱不断、不归任何一方管辖的飞地。\
	据传，那个在铁锤堡群山中杀死最后一头大龙裔的无名之辈，戴的正是这种头盔。"
	max_integrity = ARMOR_INT_HELMET_HEAVY_IRON
	armor_class = ARMOR_CLASS_MEDIUM
	flags_inv = HIDEEARS|HIDEFACE
	flags_cover = HEADCOVERSEYES
	body_parts_covered = HEAD|EARS|HAIR|NOSE|EYES
	block2add = FOV_BEHIND
	smelt_bar_num = 1
	icon_state = "ibandedhelm"
	item_state = "ibandedhelm"
	drop_sound = 'sound/foley/dropsound/scrap_drop.ogg'
	pickup_sound = 'sound/foley/equip/scrap_equip.ogg'
	equip_sound = 'sound/foley/equip/scrap_equip.ogg'

/obj/item/clothing/head/roguetown/helmet/sallet/iron/banded/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)
