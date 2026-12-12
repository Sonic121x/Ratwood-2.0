/obj/item/clothing/wrists/roguetown
	slot_flags = ITEM_SLOT_WRISTS
	sleeved = 'icons/roguetown/clothing/onmob/wrists.dmi'
	icon = 'icons/roguetown/clothing/wrists.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/wrists.dmi'
	sleevetype = "shirt"
	resistance_flags = FLAMMABLE
	sewrepair = TRUE
	anvilrepair = null
	experimental_inhand = FALSE
	grid_width = 32
	grid_height = 64
	/// If TRUE, the bracer is worn but not drawn
	var/hide_worn = FALSE

/obj/item/clothing/wrists/roguetown/MiddleClick(mob/user, params)
	. = ..()
	if(!ishuman(user))
		return
	hide_worn = !hide_worn
	to_chat(user, span_info("我[hide_worn ? "藏起" : "露出"]了[src]。"))
	user.update_inv_wrists()

/obj/item/clothing/wrists/roguetown/bracers
	name = "臂甲"
	desc = "保护手臂的钢制臂甲。"
	body_parts_covered = ARMS
	icon_state = "bracers"
	item_state = "bracers"
	armor = ARMOR_PLATE
	blocksound = PLATEHIT
	resistance_flags = FIRE_PROOF
	max_integrity = ARMOR_INT_SIDE_STEEL
	pickup_sound = 'sound/foley/equip/equip_armor_plate.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_plate.ogg'
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
	smeltresult = /obj/item/ingot/steel

/obj/item/clothing/wrists/roguetown/bracers/get_mechanics_examine(mob/user)
	. = ..()
	. += span_notice("中键点击可显示或隐藏臂甲。")
	. += span_notice("允许徒手招架。招架时会损失耐久。")
	. += span_notice("徒手攻击采用迅捷平衡：攻击者速度越快，其攻击越难被招架或闪避。")

/obj/item/clothing/wrists/roguetown/bracers/ancient
	name = "远古臂甲"
	desc = "抛光的吉尔青铜护腕紧扣于手腕之上。唯有升格，凡躯的锁链方会断裂；唯有死亡，灵魂才有资格拥抱神性。"
	icon_state = "ancientbracers"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/wrists/roguetown/bracers/ancient/decrepit
	name = "残破臂甲"
	desc = "破旧的青铜护腕缠束在手腕上。别费心去数昔日军团士兵留下的刻痕了，因为他们没有一个从战场归来。"
	max_integrity = ARMOR_INT_SIDE_DECREPIT
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/wrists/roguetown/bracers/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/wrists/roguetown/bracers/bronze
	name = "青铜护腕"
	desc = "以兽皮衬垫、以箍环贴合关节，这些青铜甲片恰好包裹住双前臂。当护腕扣合就位时，你的手指因某种无言的目的而微微发麻；原始，却又始终澄明。"
	icon_state = "bronzebracers"
	body_parts_covered = ARMS | HANDS //Experimental, but should play well with the increased durability.
	smeltresult = /obj/item/ingot/bronze
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_SIDE_BRONZE

/obj/item/clothing/wrists/roguetown/bracers/gold
	is_gold = TRUE
	name = "黄金臂甲"
	desc = "一对光彩夺目的黄金护臂，其内还以丝绸衬里加垫。每一半都刻有一枚神圣徽记，并向上倾斜，以便捕捉并反射阳光，晃进毫无防备的袭击者眼中。"
	icon_state = "goldbracers"
	item_state = "goldbracers"
	body_parts_covered = ARMS | HANDS //Experimental, but should compliment the cost. Let all handhitters fear your presence.. for exactly five strikes.
	armor_class = ARMOR_CLASS_HEAVY //Ceremonial. Heavy is the head that bears the burden.
	armor = ARMOR_INDESTRUCTIBLE //Renders its wearer completely invulnerable to damage. The caveat is, however..
	max_integrity = ARMOR_INT_SIDE_GOLD // ..is that it's extraordinarily fragile. To note, this is lower than even Decrepit-tier armor.
	anvilrepair = null
	smeltresult = /obj/item/ingot/gold
	smelt_bar_num = 1
	grid_height = 96
	grid_width = 96
	unenchantable = TRUE

/obj/item/clothing/wrists/roguetown/bracers/gold/king
	name = "王室黄金臂甲"
	max_integrity = ARMOR_INT_SIDE_GOLDPLUS // Doubled integrity.
	sellprice = 300
	unenchantable = TRUE

/obj/item/clothing/wrists/roguetown/bracers/psythorns
	name = "普赛顿荆棘腕甲"
	desc = "以柔韧而耐用的黑钢制成的荆棘，彼此编织扣连，缠绕于双腕之上。"
	icon_state = "psybarbs"
	item_state = "psybarbs"
	armor = ARMOR_PLATE_BSTEEL
	max_integrity = ARMOR_INT_SIDE_BLACKSTEEL
	alternate_worn_layer = WRISTS_LAYER

/obj/item/clothing/wrists/roguetown/bracers/psythorns/equipped(mob/user, slot)
	. = ..()
	user.update_inv_wrists()
	user.update_inv_gloves()
	user.update_inv_armor()
	user.update_inv_shirt()

/obj/item/clothing/wrists/roguetown/bracers/psythorns/attack_self(mob/living/user)
	. = ..()
	user.visible_message(span_warning("[user]开始重塑[src]。"))
	if(do_after(user, 4 SECONDS))
		var/obj/item/clothing/head/roguetown/helmet/blacksteel/psythorns/P = new /obj/item/clothing/head/roguetown/helmet/blacksteel/psythorns(get_turf(src.loc))
		if(user.is_holding(src))
			user.dropItemToGround(src)
			user.put_in_hands(P)
		P.obj_integrity = src.obj_integrity
		user.adjustBruteLoss(25)
		qdel(src)
	else
		user.visible_message(span_warning("[user]停止重塑[src]。"))
		return

/obj/item/clothing/wrists/roguetown/bracers/leather
	name = "皮臂甲"
	desc = "标准皮臂甲，能为手臂提供些许聊胜于无的保护。"
	icon_state = "lbracers"
	item_state = "lbracers"
	max_integrity = ARMOR_INT_SIDE_LEATHER
	armor = ARMOR_LEATHER
	blocksound = SOFTHIT
	equip_sound = 'sound/foley/equip/rummaging-01.ogg'
	break_sound = 'sound/foley/cloth_rip.ogg'
	drop_sound = 'sound/foley/dropsound/cloth_drop.ogg'
	anvilrepair = null
	smeltresult = null
	sewrepair = TRUE
	smeltresult = null
	dropshrink = null
	salvage_amount = 0 // sry
	salvage_result = /obj/item/natural/hide/cured
	color = "#684338"
	cold_protection = ARM_LEFT | ARM_RIGHT
	min_cold_protection_temperature = BODYTEMP_COLD_LEVEL_ONE_MAX

/obj/item/clothing/wrists/roguetown/bracers/leather/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	name = "硬化皮臂甲"
	desc = "硬化皮护臂，能让你的手腕免受钝击之苦。"
	icon_state = "albracers"
	armor = ARMOR_PADDED
	max_integrity = ARMOR_INT_SIDE_HARDLEATHER
	sellprice = 10
	salvage_amount = 1
	salvage_result = /obj/item/natural/hide/cured
	color = "#4d4d4d"
	cold_protection =  ARM_RIGHT | ARM_LEFT
	min_cold_protection_temperature = 50
	dropshrink = 0.8

/obj/item/clothing/wrists/roguetown/bracers/copper
	name = "铜臂甲"
	desc = "铜制前臂护甲，既能提供一些防护，又颇具风格。"
	icon_state = "copperarm"
	item_state = "copperarm"
	smeltresult = /obj/item/ingot/copper
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_SIDE_BRONZE

/obj/item/clothing/wrists/roguetown/wrappings
	name = "日辉缠腕"
	slot_flags = ITEM_SLOT_WRISTS
	icon_state = "wrappings"
	item_state = "wrappings"
	nudist_approved = TRUE

/obj/item/clothing/wrists/roguetown/nocwrappings
	name = "月辉缠腕"
	slot_flags = ITEM_SLOT_WRISTS
	icon_state = "nocwrappings"
	item_state = "nocwrappings"
	nudist_approved = TRUE

/obj/item/clothing/wrists/roguetown/allwrappings
	name = "缠腕布"
	desc = "一条条布带，紧紧缠绕在你的手臂上。"
	slot_flags = ITEM_SLOT_WRISTS
	icon_state = "nocwrappings" //Greyscale. Accessable in the loadout.
	item_state = "nocwrappings"
	nudist_approved = TRUE

/obj/item/clothing/wrists/roguetown/bracers/cloth
	name = "布臂甲"
	desc = "这个本不该在代码里被直接使用。"
	smeltresult = null
	armor = ARMOR_PADDED
	icon_state = "nocwrappings"
	item_state = "nocwrappings"
	max_integrity = ARMOR_INT_SIDE_STEEL //Heavy leather-tier protection and critical resistances, steel-tier integrity. Integrity boost encourages hand-to-hand parrying. Weaker than the Psydonic Thorns. Uncraftable.
	blocksound = SOFTHIT
	anvilrepair = null
	sewrepair = TRUE
	cold_protection = ARM_LEFT | ARM_RIGHT
	min_cold_protection_temperature = BODYTEMP_COLD_LEVEL_ONE_MAX

/obj/item/clothing/wrists/roguetown/bracers/cloth/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/wrists/roguetown/bracers/cloth/monk
	name = "僧侣缠腕"
	desc = "裁切好的麻布与布料被细致缠在前臂上。绷紧的纤维能把流血的创口变成布面上的裂痕，让僧侣更有底气用空手去格挡刀刃。"
	color = "#BFB8A9"
	nudist_approved = TRUE

/obj/item/clothing/wrists/roguetown/bracers/cloth/naledi
	name = "旅者缠腕"
	desc = "裁切好的麻布与布料被细致缠在前臂上。接受纳莱迪训练的僧侣，很少像他们的奥塔瓦同门那样怀有宿命论心态，因此往往不愿把手腕缠进锯齿般的荆棘里。未染血的手指对秘法也确实更好使。</br>'……于是，当祂吐出最后一息时，他们所流下的巨大泪水，哀哭者之雨，标记了这寂静纪元的开端。愚人会告诉你普赛顿已经死去，碎成了“十块更小的碎片”，可那说不通。祂们是内与外的一切，超越大小与形状。既然是一切，又怎会变成某物？不，祂们只是把耳朵从我们这里转开了。祂们在哀悼，为祂们最伟大的孩子，也为最糟的那个……'"
	color = "#48443B"
	nudist_approved = TRUE

/obj/item/clothing/wrists/roguetown/bracers/cloth/gladiator
	name = "衬垫缠腕"
	desc = "剪碎的粗麻布与布料，被细致地缠在前臂上。绷紧的纤维能把泣血的深创化为布面上的一道裂痕。 </br>"
	color = "#BFB8A9"

//Queensleeves
/obj/item/clothing/wrists/roguetown/royalsleeves
	name = "皇家袖套"
	desc = "与华丽礼裙相称的袖套。"
	slot_flags = ITEM_SLOT_WRISTS
	icon_state = "royalsleeves"
	item_state = "royalsleeves"
	detail_tag = "_detail"
	detail_color = CLOTHING_BLACK

/obj/item/clothing/wrists/roguetown/royalsleeves/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/wrists/roguetown/royalsleeves/lordcolor(primary,secondary)
	detail_color = primary
	update_icon()

/obj/item/clothing/wrists/roguetown/royalsleeves/Initialize(mapload)
	. = ..()
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary,GLOB.lordsecondary)
	else
		GLOB.lordcolor += src

/obj/item/clothing/wrists/roguetown/royalsleeves/Destroy()
	GLOB.lordcolor -= src
	return ..()

/obj/item/clothing/wrists/roguetown/splintarms
	name = "板条护臂"
	desc = "由板甲臂甲、肩甲与一组金属肘甲组成，在保护手臂的同时几乎不妨碍动作。"
	body_parts_covered = ARMS
	icon_state = "splintarms"
	item_state = "splintarms"
	armor = ARMOR_BRIGANDINE
	blocksound = SOFTHIT
	max_integrity = ARMOR_INT_SIDE_STEEL
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	w_class = WEIGHT_CLASS_NORMAL
	resistance_flags = FIRE_PROOF
	sewrepair = FALSE

/obj/item/clothing/wrists/roguetown/splintarms/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/wrists/roguetown/bracers/zizo
	name = "阿凡泰因臂铠"
	desc = "<font color='A50021'>这些情感镌刻在无生命之物上，至今犹存，比雕摹它们的手与滋养它们的心更为长久：</font>"
	icon_state = "zizobracers"
	item_state = "zizobracers"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/wrists/roguetown/bracers/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "护甲")

/obj/item/clothing/wrists/roguetown/bracers/graggar
	name = "凶暴护臂"
	desc = "啊，将双手浸入冷水；在象牙琴键上奏出旋律；看蒸汽从沸腾扭曲的内脏中升起……"
	icon_state = "graggarbracers"
	item_state = "graggarbracers"
	max_integrity = ARMOR_INT_SIDE_ANTAG - 100
	armor = ARMOR_PLATE_BSTEEL

/obj/item/clothing/wrists/roguetown/bracers/graggar/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "护甲")

/obj/item/clothing/wrists/roguetown/bracers/graggar/heavy
	name = "凶暴护腕"
	desc = "摇曳的锁链内衬麻绳、皮革与内脏，外覆钢铁与骨骼。它经不起猛攻，但它\
	本就不是为此而造。</br>祂所做的一切，都是为了拉沃克斯。眼见对方为凡人的枷锁舍弃这般力量，祂崩溃了。多年积蓄的怨恨、\
	嫉妒与挫败一并倾泻而出。泪流满面之中，祂剖开神性之丝，彻底击碎自身的锁链……\
	既然得不到爱，那便以恨替代。"
	icon_state = "graggarplatebracer_heavy"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL

/obj/item/clothing/wrists/roguetown/bracers/graggar/heavy/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "护甲")

/obj/item/clothing/wrists/roguetown/splintarms/iron
	name = "拼铁臂甲"
	desc = "一对皮护袖，背衬铁条、肘甲与肩片，既能保护双臂，又保持相当轻便。"
	body_parts_covered = ARMS
	icon_state = "ironsplintarms"
	item_state = "ironsplintarms"
	armor = ARMOR_BRIGANDINE
	max_integrity = ARMOR_INT_SIDE_IRON
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/wrists/roguetown/bracers/matthios
	name = "鎏金护腕"
	desc = "走开，讨厌的乞丐！"
	icon_state = "matthiosbracers"
	item_state = "matthiosbracers"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL
	chunkcolor = "#fff385"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/wrists/roguetown/bracers/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "护甲")

/obj/item/clothing/wrists/roguetown/bracers/iron
	name = "铁臂甲"
	desc = "保护手臂的铁制臂甲。"
	body_parts_covered = ARMS
	icon_state = "ibracers"
	item_state = "ibracers"
	max_integrity = ARMOR_INT_SIDE_IRON
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/wrists/roguetown/bracers/jackchain
	name = "护臂链条"
	desc = "连接在小型肩甲与肘甲上的细钢条，佩戴于手臂外侧以防斩击。"
	icon_state = "jackchain"
	item_state = "jackchain"
	armor = ARMOR_BRIGANDINE
	max_integrity = ARMOR_INT_SIDE_IRON// less expensive than proper brig bracers so less integ
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	smeltresult = null

/obj/item/clothing/wrists/roguetown/bracers/jackchain/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/wrists/roguetown/gem
	name = "宝石手镯底件"
	desc = "你本不该看见这个。"
	slot_flags = ITEM_SLOT_WRISTS
	icon = 'icons/roguetown/clothing/wrists.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/gembracelet.dmi'
	sleeved = 'icons/roguetown/clothing/onmob/helpers/sleeves_gembracelet.dmi'
	salvage_result = null
	sewrepair = FALSE

/obj/item/clothing/wrists/roguetown/gem/jadebracelet
	name = "玉石手镯"
	desc = "一套以玉石雕成的手镯。"
	icon_state = "br_jade"
	sellprice = 65

/obj/item/clothing/wrists/roguetown/gem/turqbracelet
	name = "蔚蓝石手镯"
	desc = "一套以蔚蓝石雕成的手镯。"
	icon_state = "br_turq"
	sellprice = 90

/obj/item/clothing/wrists/roguetown/gem/onyxabracelet
	name = "缟玛瑙手镯"
	desc = "一套以缟玛瑙雕成的手镯。"
	icon_state = "br_onyxa"
	sellprice = 45

/obj/item/clothing/wrists/roguetown/gem/coralbracelet
	name = "心石手镯"
	desc = "一套以心石雕成的手镯。"
	icon_state = "br_coral"
	sellprice = 75

/obj/item/clothing/wrists/roguetown/gem/amberbracelet
	name = "琥珀手镯"
	desc = "一套以琥珀雕成的手镯。"
	icon_state = "br_amber"
	sellprice = 65

/obj/item/clothing/wrists/roguetown/gem/shellbracelet
	name = "贝壳手镯"
	desc = "一套以贝壳雕成的手镯。"
	icon_state = "br_shell"
	sellprice = 25

/obj/item/clothing/wrists/roguetown/gem/rosebracelet
	name = "玫石手镯"
	desc = "一套以玫石雕成的手镯。"
	icon_state = "br_rose"
	sellprice = 30

/obj/item/clothing/wrists/roguetown/gem/chitinbracelet
	name = "甲壳手镯"
	desc = "一套以甲虫壳质雕成的手镯。"
	icon_state = "br_shell"
	color = "#7B8C5E"
	sellprice = 25

/obj/item/clothing/wrists/roguetown/gem/opalbracelet
	name = "欧泊手镯"
	desc = "一套以欧泊雕成的手镯。"
	icon_state = "br_opal"
	sellprice = 95

/obj/item/clothing/wrists/roguetown/bracers/chain/ancient/decrepit
	name = "破旧锁链袖套"
	desc = "由数百个相互扣连的环编成的磨损青铜锁子护套。一股衰朽的娼妓气息自这些袖套中散 \
	发出来。  </br>我可以调整这些袖套，让它们垂得更低，而不只是紧贴手腕。"
	icon_state = "ancientchainsleevesalt"
	item_state = "ancientchainsleevesalt"
	max_integrity = ARMOR_INT_SIDE_DECREPIT

/obj/item/clothing/wrists/roguetown/bracers/chain/ancient/decrepit/attack_right(mob/user)
	. = ..()
	if(!wrapped)
		icon_state = "ancientchainsleeves"
		item_state = "ancientchainsleeves"
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = TRUE
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/chain/ancient
	name = "远古锁链袖套"
	desc = "由数百个相互扣连的环编成的抛光吉尔青铜锁子护套。一股不死的娼妓气息自这些袖套中 \
	散发出来。  </br>我可以调整这些袖套，让它们垂得更低，而不只是紧贴手腕。"
	icon_state = "ancientchainsleevesalt"
	item_state = "ancientchainsleevesalt"

/obj/item/clothing/wrists/roguetown/bracers/chain/ancient/attack_right(mob/user)
	. = ..()
	if(!wrapped)
		icon_state = "ancientchainsleeves"
		item_state = "ancientchainsleeves"
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = TRUE
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/chain/bronze
	name = "青铜锁链袖套"
	desc = "由数百个相互扣连的环编成的青铜锁子护套。一股古旧的娼妓气息自这些袖套中散发 \
	出来。  </br>我可以调整这些袖套，让它们垂得更低，而不只是紧贴手腕。"
	icon_state = "bchainsleevesalt"
	item_state = "bchainsleevesalt"
	blocksound = CHAINHIT
	armor = ARMOR_BRONZE

/obj/item/clothing/wrists/roguetown/bracers/chain/bronze/attack_right(mob/user)
	. = ..()
	if(!wrapped)
		icon_state = "bchainsleeves"
		item_state = "bchainsleeves"
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = TRUE
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/chain
	name = "锁链袖套"
	desc = "由数百个相互扣连的环编成的钢制锁子护套。一股难以解释的娼妓气息自这些袖套中散 \
	发出来。  </br>我可以调整这些袖套，让它们垂得更低，而不只是紧贴手腕。"
	icon_state = "chainsleevesalt"
	item_state = "chainsleevesalt"
	blocksound = CHAINHIT
	armor = ARMOR_MAILLE
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	var/wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/chain/attack_right(mob/user)
	. = ..()
	if(!wrapped)
		icon_state = "chainsleeves"
		item_state = "chainsleeves"
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = TRUE
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/iron/chain
	name = "铁制锁链袖套"
	desc = "一对由数百枚铁环相扣编成的锁甲袖套，透着一股老派的风尘气。\
	</br>我可以把袖套往下放，让它们垂下来，不必紧裹着手腕。"
	icon_state = "ichainsleevesalt"
	item_state = "ichainsleevesalt"
	blocksound = CHAINHIT
	armor = ARMOR_MAILLE
	material_category = ARMOR_MAT_CHAINMAIL
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	var/wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/iron/chain/attack_right(mob/user)
	. = ..()
	if(!wrapped)
		icon_state = "ichainsleeves"
		item_state = "ichainsleeves"
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = TRUE
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)
		user.update_inv_wrists()
		user.update_inv_gloves()
		user.update_inv_armor()
		user.update_inv_shirt()
		playsound(user, 'sound/foley/equip/chain_equip.ogg', 50, TRUE)
		wrapped = FALSE

/obj/item/clothing/wrists/roguetown/bracers/iron/chain/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)

/obj/item/clothing/wrists/roguetown/bracers/arbiter
	name = "黑钢护腕"
	desc = "审时度势也是勇气。袖中藏有底牌的人最懂这层道理。"
	color = null
	armor = ARMOR_PLATE_BSTEEL //chausses parity, unique
	icon = 'icons/roguetown/clothing/special/hand.dmi'
	icon_state = "bracersheath"

/obj/item/clothing/wrists/roguetown/bracers/arbiter/ComponentInitialize()
	. = ..()
	AddComponent(/datum/component/holster, /obj/item/rogueweapon/huntingknife, null, list(/obj/item/rogueweapon/huntingknife/idagger/stake, /obj/item/rogueweapon/huntingknife/idagger/silver/stake))

/obj/item/clothing/wrists/roguetown/artificedbracers
	name = "护腕"
	desc = "保护手臂的钢护腕。"
	body_parts_covered = ARMS
	icon_state = "artibracers"
	item_state = "bracers"
	armor = ARMOR_PLATE
	blocksound = PLATEHIT
	resistance_flags = FIRE_PROOF
	max_integrity = ARMOR_INT_SIDE_STEEL
	pickup_sound = 'sound/foley/equip/equip_armor_plate.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_plate.ogg'
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
	smeltresult = /obj/item/ingot/steel

/obj/item/clothing/wrists/roguetown/artificedbracers/ComponentInitialize()
	AddComponent(/datum/component/hidden_blades, 'sound/misc/grapple_attach.ogg', 'sound/misc/grapple_reel.ogg', "里面的机关卡住了！", "[src]里响起了机械转动声！")

/obj/item/clothing/wrists/roguetown/artificedbracers/attackby(obj/item/storing_item, mob/living/carbon/user, params)
	var/datum/component/hidden_blades/hidden_blades = GetComponent(/datum/component/hidden_blades)
	if(hidden_blades && hidden_blades.stow(storing_item, user))
		return TRUE
	return ..()

/obj/item/clothing/wrists/roguetown/artificedbracers/attack_right(mob/user)
	var/datum/component/hidden_blades/hidden_blades = GetComponent(/datum/component/hidden_blades)
	if(hidden_blades)
		return hidden_blades.deploy(user)
	return ..()

/obj/item/clothing/wrists/roguetown/sheathebracers
	name = "皮护腕"
	desc = "普通的皮护腕，能给手臂提供些许保护。"
	body_parts_covered = ARMS
	icon_state = "hiddenbracers"
	item_state = "lbracers"
	max_integrity = ARMOR_INT_SIDE_LEATHER
	armor = ARMOR_LEATHER
	blocksound = SOFTHIT
	blade_dulling = DULLING_BASHCHOP
	equip_sound = 'sound/foley/equip/rummaging-01.ogg'
	break_sound = 'sound/foley/cloth_rip.ogg'
	drop_sound = 'sound/foley/dropsound/cloth_drop.ogg'
	anvilrepair = null
	smeltresult = null
	sewrepair = TRUE
	smeltresult = null
	dropshrink = null
	salvage_amount = 0 // sry
	salvage_result = /obj/item/natural/hide/cured
	color = "#684338"
	cold_protection = ARM_LEFT | ARM_RIGHT
	min_cold_protection_temperature = BODYTEMP_COLD_LEVEL_ONE_MAX

/obj/item/clothing/wrists/roguetown/sheathebracers/ComponentInitialize()
	AddComponent(/datum/component/hidden_blades, 'sound/foley/equip/scabbard_holster.ogg', 'sound/foley/equip/swordsmall1.ogg', "刀鞘卡住了！", "[src]里传出利刃出鞘的声音！")

/obj/item/clothing/wrists/roguetown/sheathebracers/attackby(obj/item/storing_item, mob/living/carbon/user, params)
	var/datum/component/hidden_blades/hidden_blades = GetComponent(/datum/component/hidden_blades)
	if(hidden_blades && hidden_blades.stow(storing_item, user))
		return TRUE
	return ..()

/obj/item/clothing/wrists/roguetown/sheathebracers/attack_right(mob/user)
	var/datum/component/hidden_blades/hidden_blades = GetComponent(/datum/component/hidden_blades)
	if(hidden_blades)
		return hidden_blades.deploy(user)
	return ..()
