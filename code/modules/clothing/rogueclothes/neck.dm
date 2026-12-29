/obj/item/clothing/neck/roguetown
	name = "项链"
	desc = ""
	icon = 'icons/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/neck.dmi'
	bloody_icon_state = "bodyblood"
	experimental_inhand = FALSE
	alternate_worn_layer = NECK_LAYER
	sewrepair = FALSE //most neck items are necklaces or armor
	var/overarmor

/obj/item/clothing/neck/roguetown/examine(mob/user)
	. = ..()
	if(bell)
		. += span_info("它上面系着一个<a href='?src=[REF(src)];removebell=1'>铃铛</a>。")
	if(is_snoutable())
		. += span_notice("按 Alt+鼠标右键 可以为兽鼻腾出空间。")

/obj/item/clothing/neck/roguetown/Topic(href, href_list)
	..()

	if(!usr)
		return

	if(href_list["removebell"])
		remove_bell(usr)

/obj/item/clothing/neck/roguetown/proc/remove_bell(mob/user)
	if(!bell)
		return
	if(!Adjacent(user))
		to_chat(user, span_warning("我倒是很想把那铃铛摘下来，可我离得不够近。"))
		return
	for(var/obj/item/catbell/bell in src)
		user.put_in_hands(bell)
		break
	bell = FALSE
	bellsound = FALSE
	qdel(src.GetComponent(/datum/component/squeak))
	to_chat(user, span_info("我把[src]上的铃铛取了下来。"))

/obj/item/clothing/neck/roguetown/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/catbell))
		var/obj/item/catbell/bell = I
		if(src.bellsound || src.bell) //Already has a bell, can't attach another one.
			to_chat(user, span_info("[src]已经挂着铃铛了！"))
			return
		to_chat(user, span_info("我把[bell]挂到了[src]上。"))
		src.bell = TRUE
		src.bellsound = TRUE
		src.AddComponent(/datum/component/squeak, bell.jingle_sounds, 50, 100, 1)
		I.forceMove(src)
	..()

/obj/item/clothing/neck/roguetown/MiddleClick(mob/user, params)
	. = ..()
	overarmor = !overarmor
	to_chat(user, span_info("我把[src]戴在护甲[overarmor ? "外面" : "里面"]。"))
	if(overarmor)
		alternate_worn_layer = NECK_LAYER
	else
		alternate_worn_layer = UNDER_ARMOR_LAYER
	user.update_inv_neck()
	user.update_inv_cloak()
	user.update_inv_armor()
	user.update_inv_shirt()

//unlike the masks, these cuts open up, so the wearer's snout shows through
/obj/item/clothing/neck/roguetown/on_snout_toggled()
	if(snouting)
		flags_inv &= ~HIDESNOUT
	else
		flags_inv |= (initial(flags_inv) & HIDESNOUT)
	persist_inv_flags(HIDESNOUT)

/obj/item/clothing/neck/roguetown/AltRightClick(mob/user)
	if(!istype(loc, /mob/living/carbon))
		return
	if(!toggle_snout())
		return
	to_chat(user, span_info("我[snouting ? "在[src]上为口鼻腾出空间" : "把[src]戴得更紧"]。"))
	user.update_inv_neck()
	user.update_inv_cloak()
	user.update_inv_armor()
	user.update_inv_shirt()

/obj/item/clothing/neck/roguetown/coif
	name = "护头巾"
	desc = "便宜又容易制作，总比让脖子裸露在外强。"
	icon_state = "coif"
	item_state = "coif"
	color = CLOTHING_BROWN
	flags_inv = HIDEHAIR
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HEAD
	blocksound = SOFTHIT
	body_parts_covered = NECK|HAIR|EARS|HEAD
	armor = ARMOR_PADDED
	max_integrity = ARMOR_INT_CHEST_LIGHT_BASE
	toggle_icon_state = TRUE
	sewrepair = TRUE
	cold_protection = HEAD
	min_cold_protection_temperature = BODYTEMP_COLD_LEVEL_ONE_MAX
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Soundless coif

/obj/item/clothing/neck/roguetown/coif/padded
	name = "衬垫护头巾"
	desc = "一顶便宜朴素的棉甲护头巾，可单独佩戴，也可戴在头盔下面。总比没有强。"
	icon_state = "ccoif"
	item_state = "ccoif"
	color = "#ad977d"
	body_parts_covered = NECK|HAIR|EARS|HEAD
	armor = ARMOR_PADDED //gambeson for head
	max_integrity = ARMOR_INT_CHEST_LIGHT_MEDIUM
	resistance_flags = FIRE_PROOF

/obj/item/clothing/neck/roguetown/coif/padded/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/coif/heavypadding
	name = "厚实衬垫护头巾"
	desc = "一顶更厚实的衬垫护头巾，可单独佩戴，也可戴在头盔下面。层层穿戴妥当后，哪怕在最繁忙的日子里也能撑住。"
	icon_state = "fullpadded"
	item_state = "fullpadded"
	color = "#976E6B"
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDEFACIALHAIR|HIDESNOUT
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HEAD
	body_parts_covered = NECK|HAIR|EARS|HEAD|MOUTH
	armor = ARMOR_PADDED //full padded gambeson basically
	max_integrity = ARMOR_INT_CHEST_LIGHT_MASTER
	resistance_flags = FIRE_PROOF
	adjust_states = list(
		/datum/clothing_adjust_state/padded_coif_lowered,
		/datum/clothing_adjust_state/padded_coif_neck,
	)

/obj/item/clothing/neck/roguetown/coif/heavypadding/ComponentInitialize()
	return

/datum/clothing_adjust_state/padded_coif_lowered
	coverage = NECK|HAIR|EARS|HEAD
	flags_inv = HIDEHAIR
	icon_state = "fullpadded_down"

/datum/clothing_adjust_state/padded_coif_neck
	coverage = NECK
	icon_state = "fullpadded_neck"

/obj/item/clothing/neck/roguetown/coif/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/leather
	name = "硬化皮革护喉"
	desc = "结实，耐用，能让你的脖子少挨几下狠的。"
	icon_state = "lgorget"
	slot_flags = ITEM_SLOT_NECK
	blocksound = SOFTHIT
	body_parts_covered = NECK
	body_parts_inherent = NECK
	armor = ARMOR_LEATHER
	sewrepair = TRUE
	sellprice = 10
	max_integrity = ARMOR_INT_SIDE_HARDLEATHER
	salvage_result = /obj/item/natural/hide/cured
	salvage_amount = 1
	resistance_flags = FIRE_PROOF

/obj/item/clothing/neck/roguetown/chaincoif
	name = "锁链护头巾"
	desc = "比普通护喉提供更全面的覆盖，但相应地也牺牲了一些防护。"
	icon_state = "chaincoif"
	item_state = "chaincoif"
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	flags_inv = HIDEHAIR
	armor = ARMOR_MAILLE
	max_integrity = ARMOR_INT_SIDE_STEEL
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HEAD
	body_parts_covered = NECK|HAIR|EARS|HEAD
	toggle_icon_state = TRUE
	blocksound = CHAINHIT
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Chain coif.
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/neck/roguetown/chaincoif/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/chaincoif/ancient
	name = "远古护头巾"
	desc = "打磨光亮的吉尔青铜环彼此相扣，组成一顶翻卷起伏的罩帽。愿拯救这垂死世界的不是荆棘冠冕，而是野心之冠；由束缚的金属与染污的骨骸构成，在齐佐的意志下焕发生机，宣告她迄今为止最伟大的造物即将到来。"
	icon_state = "achaincoif"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/neck/roguetown/chaincoif/ancient/decrepit
	name = "破旧护头巾"
	desc = "磨损的青铜环彼此相扣，组成一顶翻卷起伏的罩帽。连接处布满弹片、箭镞与矛尖，仿佛全都来自一片连历史与军团兵都已湮没于时光的战场。"
	max_integrity = ARMOR_INT_SIDE_DECREPIT
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	name = "锁链披肩"
	desc = "一件更厚实耐用的颈部防具，拉起时还能遮住口部。"
	icon_state = "chainmantle"
	armor = ARMOR_MAILLE
	body_parts_covered = NECK|MOUTH
	slot_flags = ITEM_SLOT_NECK
	flags_inv = HIDEFACE|HIDEFACIALHAIR|HIDESNOUT
	dropshrink = 0.8
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Chain coif.
	adjust_sound = 'sound/foley/equip/equip_armor_chain.ogg'

/obj/item/clothing/neck/roguetown/chaincoif/chainmantle/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/chaincoif/iron
	name = "铁锁链护头巾"
	desc = "一顶由精工铁环编成的护头巾。虽然不是钢，但金属就是金属，也许真能救你一命。"
	icon_state = "ichaincoif"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_SIDE_IRON
	adjust_states = /datum/clothing_adjust_state/pulled_down
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/neck/roguetown/chaincoif/iron/full
	name = "全覆式铁锁链护头巾"
	icon_state = "ifullchaincoif"
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDEFACIALHAIR|HIDESNOUT
	resistance_flags = FIRE_PROOF
	body_parts_covered = NECK|MOUTH|NOSE|HAIR|EARS|HEAD
	smeltresult = /obj/item/ingot/iron
	adjust_states = list(
		/datum/clothing_adjust_state/iron_full_coif_lowered,
		/datum/clothing_adjust_state/iron_full_coif_neck,
	)
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/neck/roguetown/chaincoif/iron/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)

/obj/item/clothing/neck/roguetown/chaincoif/iron/full/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)

/datum/clothing_adjust_state/iron_full_coif_lowered
	coverage = NECK|HAIR|EARS|HEAD
	flags_inv = HIDEEARS|HIDEHAIR
	icon_state = "ichaincoif"

/datum/clothing_adjust_state/iron_full_coif_neck
	coverage = NECK
	icon_state = "ichaincoif_t"

/obj/item/clothing/neck/roguetown/gorget/aventail/iron
	name = "铁制锁甲护颈帘"
	desc = "由厚实铁锁甲与衬垫制成的护具，传统上连接在盆盔下缘。没受过穿戴骑士甲胄训练的人，\
	很难扛住这份压在肩上的重量。"
	icon_state = "iaventailbase"
	body_parts_covered = NECK|MOUTH
	smeltresult = /obj/item/ingot/iron // 自定义修改：铁制锁甲护颈帘回炉时应产出铁锭，避免继承钢制护颈帘的回炉材料
	max_integrity = ARMOR_INT_SIDE_IRON + ARMOR_INT_SIDE_COVERAGE_BONUS
	flags_inv = HIDEFACE|HIDEFACIALHAIR|HIDESNOUT
	armor_class = ARMOR_CLASS_MEDIUM

/obj/item/clothing/neck/roguetown/gorget/aventail/iron/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/chaincoif/bronze
	name = "青铜锁链护头巾"
	desc = "一顶由相互扣连的青铜环制成的锁子头巾。正如万神殿所宣扬的，这种锁子头巾最初是仿照最早一批祭司所穿之物制作的。"
	icon_state = "bchaincoif"
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/bronze
	max_integrity = ARMOR_INT_SIDE_BRONZE
	armor = ARMOR_BRONZE

/obj/item/clothing/neck/roguetown/chaincoif/full
	name = "全覆式锁链护头巾"
	icon_state = "fchaincoif"
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDEFACIALHAIR|HIDESNOUT
	resistance_flags = FIRE_PROOF
	body_parts_covered = NECK|MOUTH|NOSE|HAIR|EARS|HEAD
	adjust_states = list(
		/datum/clothing_adjust_state/full_coif_lowered,
		/datum/clothing_adjust_state/full_coif_neck,
	)
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/neck/roguetown/chaincoif/full/ComponentInitialize()
	return

/datum/clothing_adjust_state/full_coif_lowered
	coverage = NECK|HAIR|EARS|HEAD
	flags_inv = HIDEHAIR
	icon_state = "chaincoif"

/datum/clothing_adjust_state/full_coif_neck
	coverage = NECK
	icon_state = "chaincoif_t"

/obj/item/clothing/neck/roguetown/chaincoif/full/black
	color = "#323232"

/obj/item/clothing/neck/roguetown/bevor
	name = "护颚"
	desc = "一组用于保护颈部的钢板。"
	icon_state = "bevor"
	armor = ARMOR_PLATE
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/steel
	equip_sound = 'sound/foley/equip/equip_armor.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	max_integrity = ARMOR_INT_SIDE_STEEL
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK
	body_parts_covered = NECK|MOUTH|NOSE
	toggle_icon_state = TRUE
	blocksound = PLATEHIT
	adjust_states = /datum/clothing_adjust_state/pulled_down	// adjustable falling buffe for the bevor
	adjust_sound = 'sound/items/visor.ogg'

/obj/item/clothing/neck/roguetown/bevor/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/bevor/zizo
	name = "阿凡泰因护颚"
	desc = "<font color='A50021'>在它们近旁，沙地之上，半埋着一张碎裂的面容。</font>"
	icon_state = "zizobevor"
	item_state = "zizobevor"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL
	chunkcolor = "#363030"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/neck/roguetown/bevor/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "护甲")

/obj/item/clothing/neck/roguetown/chaincoif/chainmantle/matthios
	name = "鎏金链披肩"
	desc = "世人说，世界属于你——可诸神为何仍将我们引向歧途？"
	icon_state = "matthioschainmantle"
	item_state = "matthioschainmantle"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL
	chunkcolor = "#fff385"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/neck/roguetown/chaincoif/chainmantle/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "护甲")
/obj/item/clothing/neck/roguetown/gorget/steel/graggar
	name = "凶暴护喉"
	desc = "弯曲的甲片护住脖颈。它们曾是锁链，如今却让你挣脱束缚。"
	icon_state = "graggargorget"
	item_state = "graggargorget"
	max_integrity = ARMOR_INT_SIDE_ANTAG
	armor = ARMOR_PLATE_BSTEEL	

/obj/item/clothing/neck/roguetown/gorget/steel/graggar/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "护甲")

/obj/item/clothing/neck/roguetown/bevor/iron
	name = "铁护颚"
	desc = "一组用于保护颈部的铁板。"
	icon_state = "ibevor"
	smeltresult = /obj/item/ingot/iron
	max_integrity = ARMOR_INT_SIDE_IRON

/obj/item/clothing/neck/roguetown/bevor/bronze
	name = "青铜护喉甲"
	desc = "一块向外突出的青铜板，传统上装配在整套甲胄之上，用以遮蔽颈部免遭精准打击。 </br>倒地时抬起下巴是一种古老的手势；那是在自愿乞求那份'慈悲之赐'。"
	icon_state = "bbevor"
	armor = ARMOR_PLATE
	max_integrity = ARMOR_INT_SIDE_BRONZE + 25//275, -25 compared to bronze neckguard
	smeltresult = /obj/item/ingot/bronze
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/neck/roguetown/gorget
	name = "护喉"
	desc = "一组用于保护颈部的铁板。"
	icon_state = "gorget"
	armor = ARMOR_PLATE
	smeltresult = /obj/item/ingot/iron
	anvilrepair = /datum/skill/craft/armorsmithing
	equip_sound = 'sound/foley/equip/equip_armor.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	max_integrity = ARMOR_INT_SIDE_IRON + 50
	resistance_flags = FIRE_PROOF
	body_parts_inherent = NECK
	slot_flags = ITEM_SLOT_NECK
	body_parts_covered = NECK
	blocksound = PLATEHIT

/obj/item/clothing/neck/roguetown/gorget/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/negative, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/neck/roguetown/gorget/steel
	name = "钢护喉"
	smeltresult = /obj/item/ingot/steel
	max_integrity = ARMOR_INT_SIDE_STEEL + 100
	icon_state = "sgorget"

/obj/item/clothing/neck/roguetown/gorget/aventail
	name = "锁甲护颈帘"
	desc = "由厚实钢锁甲与衬垫制成的护具，传统上连接在盆盔下缘。对于未经正规训练、\
	不习惯穿戴骑士甲胄的人而言，它会给肩膀带来沉重负担。"
	icon_state = "aventailbase"
	body_parts_covered = NECK|MOUTH
	slot_flags = ITEM_SLOT_NECK
	max_integrity = ARMOR_INT_SIDE_STEEL + 50 //In essence, a chainmail gorget.
	armor_class = ARMOR_CLASS_MEDIUM
	armor = ARMOR_MAILLE
	blocksound = CHAINHIT
	smeltresult = /obj/item/ingot/steel

/obj/item/clothing/neck/roguetown/gorget/steel/ancient
	name = "远古护喉"
	desc = "打磨光亮的吉尔布兰泽护片层层相叠，以守护颈部。脊柱是灵与肉之间的神圣脉络，绝不可断裂，否则她的赐福也将随之失落。"
	icon_state = "ancientgorget"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_CHAINMAIL

/obj/item/clothing/neck/roguetown/gorget/steel/ancient/decrepit
	name = "破旧护喉"
	desc = "磨损的青铜护片彼此交叠，覆盖住颈部。两侧布满原始粗陋的刮痕，而中央看起来却像是曾被长矛一击贯穿。"
	max_integrity = ARMOR_INT_SIDE_DECREPIT
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/neck/roguetown/gorget/gold
	is_gold = TRUE
	name = "黄金护喉"
	desc = "一系列光彩夺目的黄金甲片，用以保护颈部，传统上佩戴在短上衣或胸甲之上。扣合的两半之间的神圣徽记，承诺承载其佩戴者的火焰，无论何种打击正蓄势袭来。"
	icon_state = "goldgorget"
	armor_class = ARMOR_CLASS_HEAVY //Ceremonial. Heavy is the head that bears the burden.
	armor = ARMOR_INDESTRUCTIBLE //Renders its wearer completely invulnerable to damage. The caveat is, however..
	max_integrity = ARMOR_INT_SIDE_GOLD // ..is that it's extraordinarily fragile. To note, this is lower than even Decrepit-tier armor.
	anvilrepair = null
	smeltresult = /obj/item/ingot/gold
	smelt_bar_num = 1
	grid_height = 96
	grid_width = 96
	unenchantable = TRUE

/obj/item/clothing/neck/roguetown/gorget/gold/king
	name = "王室黄金护喉"
	max_integrity = ARMOR_INT_SIDE_GOLDPLUS // Doubled integrity.
	sellprice = 300
	unenchantable = TRUE

/obj/item/clothing/neck/roguetown/gorget/bronze
	name = "青铜护颈"
	desc = "一层由青铜甲片相互扣连而成的屏障，自时间之初起便守护咽喉免遭可怖创伤。刺击或许能击碎甲片，但 - 只要合金尚存 - 你便也尚存。"
	icon_state = "bronzegorget"
	armor = ARMOR_BRONZE
	smeltresult = /obj/item/ingot/bronze
	max_integrity = ARMOR_INT_SIDE_BRONZE

/obj/item/clothing/neck/roguetown/gorget/copper
	name = "护颈"
	icon_state = "copperneck"
	desc = "一种古旧而朴素的颈部防具，平民更多把它当成配饰。但再差的防护，也总比没有强。"
	armor = ARMOR_BRONZE
	smeltresult = /obj/item/ingot/copper

/obj/item/clothing/neck/roguetown/fencerguard
	name = "击剑守卫"
	icon_state = "fencercollar"
	armor = ARMOR_PLATE
	smeltresult = /obj/item/ingot/steel
	anvilrepair = /datum/skill/craft/armorsmithing
	max_integrity = ARMOR_INT_SIDE_STEEL
	body_parts_inherent = NECK
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK
	body_parts_covered = NECK
	blocksound = PLATEHIT
	allowed_race = NON_DWARVEN_RACE_TYPES
	detail_tag = "_detail"
	color = "#5058c1"
	detail_color = "#e98738"
	var/picked = FALSE

/obj/item/clothing/neck/roguetown/fencerguard/attack_right(mob/user)
	..()
	if(!picked)
		var/choice = input(user, "选择一种颜色。", "奥塔瓦配色") as anything in GLOB.colorlist
		var/playerchoice = GLOB.colorlist[choice]
		picked = TRUE
		detail_color = playerchoice
		detail_tag = "_detail"
		update_icon()
		if(is_worn_or_stored_by(user) && ishuman(user))
			var/mob/living/carbon/H = user
			H.update_inv_shirt()
			H.update_icon()

/obj/item/clothing/neck/roguetown/fencerguard/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

/obj/item/clothing/neck/roguetown/fencerguard/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/neck/roguetown/fencerguard/generic
	color = "#FFFFFF"
	detail_color = "#5E4440"

/obj/item/clothing/neck/roguetown/gorget/forlorncollar
	name = "弗雷卡勒"
	desc = "自然从不知何为怜悯。"
	icon_state = "iwolfcollaralt"

/obj/item/clothing/neck/roguetown/gorget/steel/kazengun
	name = "卡曾郡护喉"
	desc = "一圈圈相互咬合的金属环围住咽喉。卡曾郡的甲士佩戴它的理由，与普赛多尼亚的骑士们别无二致。"
	icon_state = "kazengunneckguard"

/obj/item/clothing/neck/roguetown/gorget/cursed_collar // minor flavor swap so people know it's a scam shitty knockoff.
	name = "次级诅咒颈圈"
	desc = "一条似乎散发着不祥气息的金属项圈，是其工造原型的拙劣仿品。\n看起来你得靠别人帮忙才能把它取下来。"
	icon_state = "cursed_collar"
	item_state = "cursed_collar"
	armor = ARMOR_CLOTHING
	smeltresult = /obj/item/ingot/iron
	anvilrepair = /datum/skill/craft/armorsmithing
	max_integrity = ARMOR_INT_SIDE_DECREPIT
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK
	body_parts_covered = NECK
	blocksound = PLATEHIT
	leashable = TRUE

/obj/item/clothing/neck/roguetown/gorget/cursed_collar/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NO_SELF_UNEQUIP, CURSED_ITEM_TRAIT)

/obj/item/clothing/neck/roguetown/psicross
	obj_flags = CAN_BE_HIT | UNIQUE_RENAME
	name = "教十字"
	desc = "'每断一根骨头，我都发誓自己仍活着！'"
	icon_state = "psycross"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS
	possible_item_intents = list(/datum/intent/use, /datum/intent/special/magicarc)
	sellprice = 10
	experimental_onhip = FALSE
	anvilrepair = /datum/skill/craft/armorsmithing
	grid_width = 32
	grid_height = 32
	nudist_approved = TRUE
	dropshrink = 0.6
	/// Used to see whether or not we display the wrist icon or the neck icon regardless.
	var/wrist_display = FALSE

/obj/item/clothing/neck/roguetown/psicross/mob_can_equip(mob/living/M, mob/living/equipper, slot, disable_warning = FALSE, bypass_equip_delay_self = FALSE)
	..()

	if(slot == SLOT_WRISTS || (wrist_display && slot != SLOT_NECK))
		mob_overlay_icon = 'icons/roguetown/clothing/onmob/wrists.dmi'
		sleeved = 'icons/roguetown/clothing/onmob/wrists.dmi'
	else
		mob_overlay_icon = initial(mob_overlay_icon)
		sleeved = initial(sleeved)

	return TRUE

/obj/item/clothing/neck/roguetown/psicross/attack_right(mob/user)
	if(!ismob(loc))
		return ..()

	wrist_display = !wrist_display
	to_chat(user, span_info("我把[src]调整成[wrist_display ? "展示在手腕上" : "展示在脖子上"]。"))
	if(wrist_display)
		mob_overlay_icon = 'icons/roguetown/clothing/onmob/wrists.dmi'
		sleeved = 'icons/roguetown/clothing/onmob/wrists.dmi'
	else
		mob_overlay_icon = initial(mob_overlay_icon)
		sleeved = initial(sleeved)

	if(isliving(loc))
		var/mob/living/L = loc
		L.regenerate_clothes()
	return ..()

/obj/item/clothing/neck/roguetown/psicross/inhumen
	name = "倒置普赛圣十字"
	desc = "一个来自仍有理由相信它的时代的野心象征。"
	icon_state = "zcross_iron"
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING

/obj/item/clothing/neck/roguetown/psicross/inhumen/ancient
	name = "远古齐佐十字"
	desc = "'野心。命运。升华。神所颁下、由人完成的诫命。她将我们自现实的边缘召来，又在临终前以嘶哑之息吐露最后的真相：火焰已逝，而世界也将很快步其后尘。'"
	icon_state = "zcross_a"
	color = "#bb9696"
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/neck/roguetown/psicross/inhumen/bronze
	name = "青铜倒置普赛圣十字"
	desc = "'仰望我的造物吧，你这强大者，然后陷入绝望！'"
	icon_state = "zcross_b"
	resistance_flags = FIRE_PROOF

/obj/item/clothing/neck/roguetown/psicross/undivided
	name = "圣座护符"
	desc = "一枚通常由圣座权势人物佩戴的护符。数百年来始终坚 \
	定地对抗黑暗。 既是地位的象征，也是恩典的标记。"
	icon_state = "undivided"

/obj/item/clothing/neck/roguetown/psicross/astrata
	name = "阿斯特拉塔护符"
	desc = "正如太阳必然升起，明日也终将到来。"
	icon_state = "astrata"

/obj/item/clothing/neck/roguetown/psicross/silver/astrata
	name = "祝圣阿斯特拉塔护符"
	desc = "与普通的阿斯特拉塔护符相似，只是这一枚由白银制成并受过祝福。女王不会讨价还价，也不会退让。她的追随者更不会如此，尤其是她的神职者们，因为随着普赛顿离去，阿斯特拉塔承担起了祂血脉延续的重担。万物皆在她的视界之内，而整个国度同样也在你的职责范围之中。坚定前行吧，否则一旦她移开目光，一切都将坠入异端的灾祸。"
	icon_state = "astrata"

/obj/item/clothing/neck/roguetown/psicross/noc
	name = "诺克护符"
	desc = "总有更多值得知晓，更多值得学习，更多值得成为。"
	icon_state = "noc"

/obj/item/clothing/neck/roguetown/psicross/noc/bronze
	name = "青铜诺克护符"
	desc = "知识先于生命与死亡本身而存在。你又是何人，竟敢断言笔杆子的造物不如刀剑或杰作神圣？"
	icon_state = "noc_b"

/obj/item/clothing/neck/roguetown/psicross/abyssor
	name = "阿比索尔护符"
	desc = "畏惧未知，便是背离了最伟大的奥秘。"
	icon_state = "abyssor"
	salvage_result = /obj/item/pearl/blue
	salvage_amount = 1

/obj/item/clothing/neck/roguetown/psicross/abyssor/g
	name = "黄金阿比索尔护符"
	desc = "好运眷顾勇者。"
	icon_state = "abyssor_g"
	item_state = "abyssor_g"
	resistance_flags = FIRE_PROOF

/obj/item/clothing/neck/roguetown/psicross/dendor
	name = "登多尔护符"
	desc = "如果你非要崇拜什么，那就崇拜生命吧，连最细微、最蠕动的一点都别落下。"
	icon_state = "dendor"

/obj/item/clothing/neck/roguetown/psicross/necra
	name = "内克拉护符"
	desc = "死亡的必然提醒着你，要珍惜自己仍握在手中的时光。"
	icon_state = "necra"

/obj/item/clothing/neck/roguetown/psicross/pestra
	name = "佩斯特拉护符"
	desc = "健康之人所戴的王冠，唯有病者方能看见。"
	icon_state = "pestra"

/obj/item/clothing/neck/roguetown/psicross/ravox
	name = "拉沃克斯护符"
	desc = "你究竟为何而战？"
	icon_state = "ravox"

/obj/item/clothing/neck/roguetown/psicross/malum
	name = "玛勒姆护符"
	desc = "自灰烬之中，万物再生。"
	icon_state = "malum"

/obj/item/clothing/neck/roguetown/psicross/eora
	name = "伊欧拉护符"
	desc = "在这充满恐惧与苦难的世界里，我们拥有的唯有彼此。"
	icon_state = "eora"

/obj/item/clothing/neck/roguetown/psicross/xylix
	name = "赛利克斯护符"
	desc = "在此生之中，笑容比任何刀锋都更锐利。"
	icon_state = "xylix"

/obj/item/clothing/neck/roguetown/psicross/wood
	name = "木制教十字"
	desc = "'一个一无所有的人，也依然可以怀有信仰！'"
	icon_state = "psycross_w"
	item_state = "psycross_w"
	sellprice = 0
	salvage_result = /obj/item/grown/log/tree/stick
	salvage_amount = 1

/obj/item/clothing/neck/roguetown/psicross/decrepit
	name = "破旧教十字"
	desc = "'那是一颗足以将人类的一切敌人撕裂殆尽的彗星；祂的力量何其优雅！祂的牺牲又何其高贵！可如今祂却沉眠不醒，不知晓自己的努力最终结出了怎样的果实。祂叹息着，也哭泣着。'"
	icon_state = "psycross_a"
	color = "#bb9696"
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/neck/roguetown/psicross/ravox/bronze
	name = "青铜拉沃克斯护符"
	desc = "'你打得很好，原初西昂的拉沃克斯。你的宽仁已获证明。现在投降，格拉加尔将-'</br>‎	</br>'不。' </br>‎	</br>'-什么？你要为一个对你毫无爱意的神抛弃自己的生命？' </br>‎	</br>'我们之中总会有一个。'"
	icon_state = "ravox_b"

/obj/item/clothing/neck/roguetown/psicross/astrata/bronze
	name = "青铜阿斯特拉塔护符"
	desc = "'我们是她的士兵，光之军团。' </br>'我们是中心，是太阳的深处。' </br>'火与焰 - 我们本是一体。'"
	icon_state = "astrata_b"
	item_state = "astrata_b"

/obj/item/clothing/neck/roguetown/psicross/malum/bronze
	name = "青铜玛勒姆护符"
	desc = "由石成钢，由骨成铜，由腐料成杰作。"
	icon_state = "malum_b"
	item_state = "malum_b"

/obj/item/clothing/neck/roguetown/psicross/inhumen/graggar/bronze
	name = "青铜格拉加尔护符"
	desc = "'一切 - 连同你所爱的每一个人 - 都会消失！当最后一团火焰也被彻底掐灭之后，你还剩下什么？！' </br>‎	</br>'……你。我至少还会有你。'"
	icon_state = "graggar_b"
	item_state = "graggar_b"

/obj/item/clothing/neck/roguetown/psicross/silver
	name = "银教十字"
	desc = "'恐怖仍在延续，而我也一样！'"
	icon_state = "psycross_s"
	item_state = "psycross_s"
	sellprice = 50
	is_silver = TRUE

/obj/item/clothing/neck/roguetown/psicross/silver/equipped(mob/user, slot)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(src in H.held_items)
		return
	if(H.l_store == src || H.r_store == src)
		return
	ADD_TRAIT(H, TRAIT_WORN_SILVER_PSICROSS, REF(src))

/obj/item/clothing/neck/roguetown/psicross/silver/dropped(mob/user)
	. = ..()
	if(isliving(user))
		REMOVE_TRAIT(user, TRAIT_WORN_SILVER_PSICROSS, REF(src))

/obj/item/clothing/neck/roguetown/psicross/silver/sojourner
	name = "镀金银质普赛圣十字"
	desc = "一枚覆着薄薄镀金层的银质普赛圣十字，既尊重纳莱迪传统，也不舍弃宗教裁判所推崇的白银。'让纯洁扬帆，天国正在前方！'"
	icon_state = "psycross_g"
	item_state = "psycross_g"
	is_gold = TRUE
	sellprice = 100

/obj/item/clothing/neck/roguetown/psicross/g
	is_gold = TRUE
	name = "金色教十字"
	desc = "'纯洁高悬，因为乐园正在彼岸等待！'"
	icon_state = "psycross_g"
	item_state = "psycross_g"
	sellprice = 100

/obj/item/clothing/neck/roguetown/psicross/reform
	name = "改革派普赛圣十字"
	desc = "'我忽然想到，我们的神或许已离我们而去，但我们承受苦难的能力并未随之消失。我说，在前往来世之前，我们要在这个世界上留下些什么。'"
	sellprice = 0
	icon_state = "psycross_reform"

/obj/item/clothing/neck/roguetown/psicross/bronze
	name = "青铜普赛圣十字"
	desc = "'直到我的心停止跳动，直到我的守望终结 - 我会带着你一起倒下！'"
	icon_state = "psycross_b"
	item_state = "psycross_b"

/obj/item/clothing/neck/roguetown/psicross/pearl //put it as a psycross so it can be used for miracles
	name = "珍珠护符"
	icon_state = "pearlcross"
	desc = "一枚由白珍珠制成的护符，通常由渔夫或水手佩戴。"
	sellprice = 80
	salvage_result = /obj/item/pearl
	salvage_amount = 3 // Pearls are easy to cut off from an amulet

/obj/item/clothing/neck/roguetown/psicross/bpearl
	name = "蓝色珍珠护符"
	icon_state = "bpearlcross"
	desc = "一枚由稀有蓝珍珠制成的护符，通常由祭司与阿比索尔信徒佩戴，也会被船长当作幸运护身符。"
	sellprice = 220
	salvage_result = /obj/item/pearl/blue
	salvage_amount = 3 // Pearls are easy to cut off from an amulet

/obj/item/clothing/neck/roguetown/psicross/shell
	name = "牡蛎贝壳项链"
	icon_state = "oyster_necklace"
	desc = "一串由海贝穿成的项链，它们相互碰撞时发出的平静声响，让人联想到甲壳类挥动的螯肢。它提醒着你，尽管人类早已不再生活于水中，阿比索尔却始终记得我们的起源。"
	sellprice = 25
	salvage_result = /obj/item/oystershell
	salvage_amount = 5

/obj/item/clothing/neck/roguetown/psicross/shell/bracelet
	name = "贝壳手环"
	icon_state = "oyster_bracelet"
	desc = "一只由海贝串成的手环，粗糙的外壳与光亮的内里提醒着你，阿比索尔的子嗣总会把最好的馈赠藏在海浪之下最深的地方。"
	sellprice = 15
	slot_flags = ITEM_SLOT_WRISTS
	salvage_result = /obj/item/oystershell
	salvage_amount = 3

/obj/item/clothing/neck/roguetown/talkstone
	name = "话石"
	desc = "在寂静时分，它会轻声低语，仿佛正试图解读沉默本身。"
	icon_state = "talkstone"
	item_state = "talkstone"
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	allowed_race = CLOTHED_RACES_TYPES
	sellprice = 70
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/neck/roguetown/horus
	name = "鉴价护符"
	desc = "一枚嵌着完美眼眸的护符。它对万物都视而不见，唯独看得到金光闪耀之物。"
	icon_state = "horus"
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	sellprice = 80
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/neck/roguetown/horus/examine(mob/user)
	. = ..()
	. += span_info("点击地面或物品即可查看其价值，别点桌子。")

/obj/item/clothing/neck/roguetown/horus/afterattack(atom/A, mob/user, params)
	. = ..()
	var/total_sellprice = 0
	if(isturf(A))
		for(var/obj/item/I in A.contents)
			total_sellprice += I.sellprice
		to_chat(user, span_notice("地上的所有东西一共值 [total_sellprice] 枚马蒙。"))
	else if(istype(A, /obj/item))
		var/obj/item/I = A
		total_sellprice += I.sellprice
		for(var/obj/item/item in I.contents)
			total_sellprice += item.sellprice
		to_chat(user, span_notice("该物品及其内容物一共值 [total_sellprice] 枚马蒙。"))

/obj/item/clothing/neck/roguetown/shalal
	name = "沙漠骑手徽章"
	desc = "以赞拜廷佣兵第一次军饷中的银子铸成。这些受雇刀兵之间保留着一项传统：把它送给某人，就象征自己欠了对方一份人情，而在需要之时，任何其他佣兵都应替其偿还。"
	icon_state = "shalal"
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING		//Hey I guess you could pretend it is wrapped around your hand? Just keep it on, don't be a hoe.
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	sellprice = 30		// what if the economy crashes...........
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/neck/roguetown/ornateamulet
	no_loot_taint = TRUE
	name = "华美护符"
	desc = "一枚由纯金打造而成的美丽护符。"
	icon_state = "ornateamulet"
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	sellprice = 100
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/neck/roguetown/ornateamulet/noble
	var/choicename = FALSE
	name = "传家护符"
	desc = "一枚代表显赫贵族家族的华美护符。"
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_WRISTS|ITEM_SLOT_HIP
	sellprice = 10

/obj/item/clothing/neck/roguetown/ornateamulet/noble/attack_right(mob/user)
	if(choicename)
		return
	var/current_time = world.time
	var/namechoice = input(user, "输入新名称", "重命名物品")
	if(namechoice)
		name = namechoice
		choicename = TRUE
	else
		return
	if(world.time > (current_time + 30 SECONDS))
		return

/obj/item/clothing/neck/roguetown/skullamulet
	name = "骷髅护符"
	desc = "黄金被塑造成骷髅的模样，再串成一枚护符。"
	icon_state = "skullamulet"
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	sellprice = 100
	anvilrepair = /datum/skill/craft/armorsmithing
	nudist_approved = TRUE

/obj/item/clothing/neck/roguetown/psicross/naledi
	name = "纳莱迪教十字手环"
	desc = "一件来自异乡的奇特信仰圣徽。它以圆环构成三叉的普赛顿教十字，体现着纳莱迪人对普赛顿永恒不灭的信念。"
	icon_state = "psybracelet"
	item_state = null

/obj/item/clothing/neck/roguetown/collar
	name = "项圈"
	icon = 'modular/icons/obj/leashes_collars.dmi'
	mob_overlay_icon = 'modular/icons/mob/collars_leashes.dmi'
	desc = "这是一个调试用父物品。如果你看到了它，请去朝程序员喵一声。"
	icon_state = "collar_rope"
	item_state = "collar_rope"
	resistance_flags = FIRE_PROOF
	dropshrink = 0.6
	leashable = TRUE
	bellsound = FALSE
	bell = FALSE
	salvage_result = null
	nudist_approved = TRUE

/obj/item/clothing/neck/roguetown/collar/leather
	name = "皮革颈圈"
	desc = "一条结实的皮革项圈。"
	icon = 'modular/icons/obj/leashes_collars.dmi'
	mob_overlay_icon = 'modular/icons/mob/collars_leashes.dmi'
	icon_state = "leathercollar"
	item_state = "leathercollar"
	leashable = TRUE
	resistance_flags = FIRE_PROOF
	bellsound = FALSE
	bell = FALSE

/obj/item/clothing/neck/roguetown/collar/cowbell
	name = "牛铃颈圈"
	desc = "一只皮革颈圈，上面挂着叮当作响的牛铃。"
	icon = 'modular/icons/obj/leashes_collars.dmi'
	mob_overlay_icon = 'modular/icons/mob/collars_leashes.dmi'
	icon_state = "cowbellcollar"
	item_state = "cowbellcollar"
	leashable = TRUE
	resistance_flags = FIRE_PROOF
	bellsound = TRUE

/obj/item/clothing/neck/roguetown/collar/cowbell/Initialize(mapload)
		. = ..()
		AddComponent(/datum/component/squeak, SFX_CBJINGLE, 50, 100, 1) //We want squeak so wearer jingles if touched while wearing collar

/obj/item/clothing/neck/roguetown/collar/catbell
	name = "猫铃颈圈"
	desc = "一只皮革颈圈，上面挂着叮铃作响的猫铃。"
	icon = 'modular/icons/obj/leashes_collars.dmi'
	mob_overlay_icon = 'modular/icons/mob/collars_leashes.dmi'
	icon_state = "catbellcollar"
	item_state = "catbellcollar"
	leashable = TRUE
	resistance_flags = FIRE_PROOF
	bellsound = TRUE

/obj/item/clothing/neck/roguetown/collar/catbell/Initialize(mapload)
		. = ..()
		AddComponent(/datum/component/squeak, SFX_COLLARJINGLE, 50, 100, 1) //We want squeak so wearer jingles if touched while wearing collar

/obj/item/clothing/neck/roguetown/collar/feldcollar
	name = "田工颈圈"
	icon = 'icons/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/neck.dmi'
	desc = "一条结实的皮革项圈，常由田间劳作的人佩戴。"
	icon_state = "feldcollar"
	item_state = "feldcollar"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_MASK
	body_parts_covered = NECK|FACE
	nudist_approved = TRUE

/obj/item/clothing/neck/roguetown/collar/surgcollar
	name = "医用颈圈"
	icon = 'icons/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/neck.dmi'
	desc = "一条为医疗从业者设计的专用项圈，带有加固衬垫。"
	icon_state = "surgcollar"
	item_state = "surgcollar"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_MASK
	body_parts_covered = NECK|FACE
	nudist_approved = TRUE

/obj/item/clothing/neck/roguetown/luckcharm
	name = "幸运护符"
	desc = "一条兔猫脚项链。有人说它会带来好运，而把它挂在脖子上时，这份好运似乎更灵验。"
	icon_state = "luckcharm"
	sellprice = 15
	possible_item_intents = list(/datum/intent/use, /datum/intent/special/magicarc)
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS
	grid_width = 32
	grid_height = 32
	var/goodluckactivated = FALSE
	salvage_result = /obj/item/natural/fibers
	salvage_amount = 1
	nudist_approved = TRUE

/obj/item/clothing/neck/roguetown/luckcharm/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if(slot == SLOT_NECK)
		user.change_stat(STATKEY_LCK, 1) //how much luck stat it gives when equipped
		goodluckactivated = TRUE
	return

/obj/item/clothing/neck/roguetown/luckcharm/dropped(mob/living/carbon/human/user)
	. = ..()
	if(goodluckactivated == TRUE)
		user.change_stat(STATKEY_LCK, -1) //how much luck stat taken away when unequipped
		goodluckactivated = FALSE
	return

/obj/item/clothing/neck/roguetown/skullamulet/gemerald
	name = "绿宝石骷髅护符"
	desc = "一块巨大的绿宝石被精细雕琢成骷髅，并固定在链条上。</br>它是在嘲笑我，对吧？"
	slot_flags = ITEM_SLOT_NECK
	icon_state = "skullamulet"
	color = "#00FF00"
	resistance_flags = FIRE_PROOF
	sellprice = 222
	smeltresult = /obj/item/roguegem/green

//

/obj/item/clothing/neck/roguetown/psicross/malum/secret
	name = "谜痕护符"
	desc = "一条熟悉的项链，触手灼热得惊人。然而无论它有多烫，金属都不会灼伤我的皮肉。</br>它低语着神启；我敢把它戴上吗？"
	icon_state = "malum"
	sellprice = 333
	edelay_type = 1
	equip_delay_self = 33
	smeltresult = /obj/item/riddleofsteel
	var/active_item

/obj/item/clothing/neck/roguetown/psicross/malum/secret/Initialize(mapload)
	. = ..()
	filter(type="drop_shadow", x=0, y=0, size=1, offset=2, color=rgb(rand(1,2),rand(127,128),rand(254,255)))

/obj/item/clothing/neck/roguetown/psicross/malum/secret/equipped(mob/living/user, slot)
	. = ..()
	if(slot == SLOT_NECK)
		active_item = TRUE
		to_chat(user, span_hypnophrase("……暖意流过我的血脉，而我却并未灼伤；恰恰相反，我的头脑比以往任何时候都更清明……</br>……发光的符文自我眼前掠过，渐渐解译为熔炉中最伟大的秘密……</br>'黑钢与黄金，萨菲拉与布洛兹，以白银教十字束缚，方能催发龙之怒火。'</br>'四枚附魔戒指，以白银相系。绿宝石、缟玛瑙、阿密索兹、龙红石，合而为一，即为全能。'</br>'五块白银锭，龙戒残片与泣血教十字，一截巨木，以及这枚护符中所蕴之物；足以诛灭维斯林的恶魔。'"))
		user.change_stat(STATKEY_INT, 3)
		user.change_stat(STATKEY_LCK, 3)
		user.change_stat(STATKEY_STR, -3)
		ADD_TRAIT(user, TRAIT_SMITHING_EXPERT, TRAIT_GENERIC)
		ADD_TRAIT(user, TRAIT_FORGEBLESSED, TRAIT_GENERIC)
	return

/obj/item/clothing/neck/roguetown/psicross/malum/secret/dropped(mob/living/user)
	..()
	if(active_item)
		to_chat(user, span_monkeyhive("……那些符文化作难以分辨的污痕，随后再次消散回这个世界。就在那一瞬间，你几乎忘了掌心中灼烧般的热度……</br>……也许，这东西更适合被放进炽热闷烧的熔炉里……"))
		user.change_stat(STATKEY_INT, -3)
		user.change_stat(STATKEY_LCK, -3)
		user.change_stat(STATKEY_STR, 3)
		REMOVE_TRAIT(user, TRAIT_SMITHING_EXPERT, TRAIT_GENERIC)
		REMOVE_TRAIT(user, TRAIT_FORGEBLESSED, TRAIT_GENERIC)
		active_item = FALSE
	return

//

/obj/item/clothing/neck/roguetown/psicross/weeping
	name = "泣血教十字"
	desc = "'让祂的名字就此被遗忘吧。'</br>这种合金很熟悉，却又不可言说。鲜血自教十字内部的裂缝中渗出，永远停留在半凝固的状态。致命的寒意扯住你的脖颈，你的脸颊也湿漉漉的，那是眼泪吗？"
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_WRISTS
	icon_state = "psicrossblood"
	max_integrity = 666
	edelay_type = 1
	equip_delay_self = 66
	smeltresult = /obj/item/ingot/weeping
	sellprice = 666
	var/active_item

/obj/item/clothing/neck/roguetown/psicross/weeping/Initialize(mapload)
	. = ..()
	filter(type="drop_shadow", x=0, y=0, size=1, offset=2, color=rgb(rand(254,255),rand(1,2),rand(1,2)))

/obj/item/clothing/neck/roguetown/psicross/weeping/equipped(mob/living/user, slot)
	. = ..()
	if(slot == SLOT_NECK)
		active_item = TRUE
		to_chat(user, span_red("当你戴上这枚教十字时，锁链如铁钳般骤然勒紧你的脖颈！可怕的痛苦感将你彻底吞没，仿佛人类的一切苦难都被强塞进了你的灵魂！你的胸口冰冷彻骨，血液却沸腾得比熔岩更炽热！普赛多尼亚的恶徒或许残暴无情，但你将比他们更甚！</br>你陷入狂暴了！"))
		user.change_stat(STATKEY_STR, 3)
		user.change_stat(STATKEY_CON, -3)
		user.change_stat(STATKEY_WIL, 3)
		ADD_TRAIT(user, TRAIT_PSYCHOSIS, TRAIT_GENERIC) //Imitates the fact that you are, in fact, going bonkers.
		ADD_TRAIT(user, TRAIT_NOCSHADES, TRAIT_GENERIC) //Roughly ~30% reduced vision with a sharp red overlay. Provides night vision in the visible tiles.
		ADD_TRAIT(user, TRAIT_DNR, TRAIT_GENERIC) //If you die while the necklace's on, that's it. Technically saveable if someone knows to remove the necklace, before attempting resurrection.
		ADD_TRAIT(user, TRAIT_STRONGKICK, TRAIT_GENERIC)
		ADD_TRAIT(user, TRAIT_STRENGTH_UNCAPPED, TRAIT_GENERIC)
	return

/obj/item/clothing/neck/roguetown/psicross/weeping/dropped(mob/living/user)
	..()
	if(active_item)
		to_chat(user, span_monkeyhive("……转瞬之间，那股狂乱便退去了。熟悉的暖意重新爬回你的胸口。尽管你的神志已经清明，那个念头却仍挥之不去：方才真只是某种不适，还是别的什么？</br>……也许，这东西更适合被放进炽热闷烧的熔炉里……"))
		user.change_stat(STATKEY_STR, -3)
		user.change_stat(STATKEY_CON, 3)
		user.change_stat(STATKEY_WIL, -3)
		REMOVE_TRAIT(user, TRAIT_PSYCHOSIS, TRAIT_GENERIC)
		REMOVE_TRAIT(user, TRAIT_NOCSHADES, TRAIT_GENERIC)
		REMOVE_TRAIT(user, TRAIT_DNR, TRAIT_GENERIC)
		REMOVE_TRAIT(user, TRAIT_STRONGKICK, TRAIT_GENERIC)
		REMOVE_TRAIT(user, TRAIT_STRENGTH_UNCAPPED, TRAIT_GENERIC)
		active_item = FALSE
	return

/obj/item/clothing/neck/roguetown/collar/prisoner
	name = "卡斯提菲科项圈"
	icon_state = "castifico_collar"
	item_state = "castifico_collar"
	desc = "一只会锁死在脖子上的金属项圈，几乎不可能自行摘下。它似乎被某种邪恶魔法附了咒……"
	var/active_item
	var/bounty_amount
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK
	body_parts_covered = NONE //it's not armor
	leashable = TRUE

/obj/item/clothing/neck/roguetown/collar/prisoner/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)

/obj/item/clothing/neck/roguetown/collar/prisoner/dropped(mob/living/carbon/human/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_PACIFISM, "castificocollar")
	REMOVE_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "castificocollar")
	if(QDELETED(src))
		return
	qdel(src)

/obj/item/clothing/neck/roguetown/collar/prisoner/proc/timerup(mob/living/carbon/human/user)
	REMOVE_TRAIT(user, TRAIT_PACIFISM, "castificocollar")
	REMOVE_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "castificocollar")
	visible_message(span_warning("卡斯提菲科项圈咔哒一声打开，从[user]颈上脱落，摔在地上四散开来，他们的赎罪结束了。"))
	say("你的赎罪已经完成。")
	for(var/name in GLOB.outlawed_players)
		if(user.real_name == name)
			GLOB.outlawed_players -= user.real_name
			priority_announce("[user.real_name] 已完成其赎罪。在拉沃克斯之眼中，正义已然得伸。", "赎罪", 'sound/misc/bell.ogg')
	playsound(src.loc, pick('sound/items/pickgood1.ogg','sound/items/pickgood2.ogg'), 5, TRUE)
	if(QDELETED(src))
		return
	qdel(src)

/obj/item/clothing/neck/roguetown/collar/prisoner/equipped(mob/living/user, slot)
	. = ..()
	if(active_item)
		return
	else if(slot == SLOT_NECK)
		active_item = TRUE
		to_chat(user, span_warning("这条受诅咒的项圈让我失去了反抗之意！"))
		ADD_TRAIT(user, TRAIT_PACIFISM, "castificocollar")
		ADD_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "castificocollar")
		if(HAS_TRAIT(user, TRAIT_RITUALIST))
			user.apply_status_effect(/datum/status_effect/debuff/ritesexpended)
		var/timer = 5 MINUTES //Base timer is 5 minutes, additional time added per bounty amount

		if(bounty_amount >= 10)
			var/additional_time = bounty_amount * 0.1 // 10 mammon = 1 minute
			additional_time = round(additional_time)
			timer += additional_time MINUTES

		var/timer_minutes = timer / 600

		addtimer(CALLBACK(src, PROC_REF(timerup), user), timer)
		say("你的赎罪将在 [timer_minutes] 分钟后完成。")
	return

/obj/item/clothing/neck/roguetown/collar/woolen
	name = "毛织颈圈"
	desc = "一条由毛料与布匹制成的厚实舒适项圈，虽然不提供防护，但确实能让你的脖子暖和起来。"
	icon_state = "woolencollar"
	item_state = "woolencollar"
	icon = 'icons/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/neck.dmi'
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_MOUTH
	salvage_result = /obj/item/natural/cloth
	salvage_amount = 1
	fiber_salvage = FALSE
	color = CLOTHING_BLACK
	muteinmouth = FALSE
	spitoutmouth = FALSE
	sewrepair = TRUE

//This is a super good neck slot item, granting +2LCK/Darkvision/HardDismember/NoDamageSlowdown.
//Horrible compared to +2 in all stats and the 10k durability it used to have. But you can't have it all.
//You can get these so easily that it's just dumb for them to be so absurd. Especially now with explosive bandits and the like.
//Now it self repairs as a funny kind of protection. Provides negatives to those who can't wear it, too.
/obj/item/clothing/neck/roguetown/dragon_scale
	name = "龙鳞项链"
	desc = "一条黑钢链子，串过了十余枚藏宝主的金牙。 它也许 \
	是赐予佩戴者的礼物，也许是在疯狂中夺来的纪念，已 \
	无关紧要。 只要被认定为值得之人，戴上这条项链便 \
	会得到藏宝主的恩赐。<br> 若是不配，那就……"
	icon_state = "bktrinket"
	max_integrity = 666
	armor = ARMOR_PLATE_BSTEEL
	//Provides the full array, since this isn't a +2 to literally everything stat wise now. Although armour does this anyways, I suppose.
	blocksound = PLATEHIT
	icon = 'icons/roguetown/clothing/special/blkknight.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/blkknight.dmi'
	dropshrink = 0.75
	resistance_flags = FIRE_PROOF
	sellprice = 666
	static_price = TRUE
	smeltresult = /obj/item/riddleofsteel
	anvilrepair = /datum/skill/craft/armorsmithing
	var/active_item = FALSE
	var/repair_amount = 40
	var/repair_time = 2 MINUTES
	var/last_repair

/obj/item/clothing/neck/roguetown/dragon_scale/equipped(mob/living/user, slot)
	. = ..()
	if(active_item)
		return
	if(slot == SLOT_NECK)
		active_item = TRUE
		if(user.mind.special_role == "Bandit")
			to_chat(user, span_suppradio("藏宝主的意志开始与我的意志交融。巨大的<b>贪欲</b>充斥着我的脑海。"))
			user.change_stat(STATKEY_LCK, 2)
			user.add_stress(/datum/stressevent/dragon_scale)
			ADD_TRAIT(user, TRAIT_DARKVISION, CULT_TRAIT)//Close enough to a cult. No duplicates beyond dreamer.
			ADD_TRAIT(user, TRAIT_HARDDISMEMBER, CULT_TRAIT)//Too angry to lose a limb, or something.
			ADD_TRAIT(user, TRAIT_IGNOREDAMAGESLOWDOWN, CULT_TRAIT)//Can't tag 'em to slow 'em.
			armor = getArmor(arglist(ARMOR_PLATE_BSTEEL))
		else
			to_chat(user, span_suicide("这条项链……我听见有个声音在嘲弄我！"))
			ADD_TRAIT(user, TRAIT_PSYCHOSIS, CULT_TRAIT)
			user.hallucination = INFINITY
			armor = getArmor(arglist(ARMOR_CLOTHING))

/obj/item/clothing/neck/roguetown/dragon_scale/dropped(mob/living/user)
	..()
	if(!active_item)
		return
	active_item = FALSE
	if(user.mind.special_role == "Bandit")
		to_chat(user, span_monkeyhive("藏宝主对我心智的掌控减弱了。难道我还不够吗？我能感受到那份失望。"))
		user.change_stat(STATKEY_LCK, -2)
		user.remove_stress(/datum/stressevent/dragon_scale)
		REMOVE_TRAIT(user, TRAIT_DARKVISION, CULT_TRAIT)
		REMOVE_TRAIT(user, TRAIT_HARDDISMEMBER, CULT_TRAIT)
		REMOVE_TRAIT(user, TRAIT_IGNOREDAMAGESLOWDOWN, CULT_TRAIT)
	else
		to_chat(user, span_suicide("<b>把它从我身边拿开！！</b>"))
		REMOVE_TRAIT(user, TRAIT_PSYCHOSIS, CULT_TRAIT)
		user.hallucination = 0
		armor = getArmor("blunt" = 100, "slash" = 100, "stab" = 100, "piercing" = 100, "fire" = 50, "acid" = 0)

/obj/item/clothing/neck/roguetown/dragon_scale/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration)
	. = ..()
	if(obj_integrity < max_integrity)
		START_PROCESSING(SSobj, src)
		return

/obj/item/clothing/neck/roguetown/dragon_scale/process()
	if(obj_integrity >= max_integrity)
		STOP_PROCESSING(SSobj, src)
		src.visible_message(span_notice("[src]在藏宝主的影响下修复着自己，扭曲又弯折。"), vision_distance = 1)
		return
	else if(world.time > src.last_repair + src.repair_time)
		src.last_repair = world.time
		obj_integrity = min(obj_integrity + src.repair_amount, src.max_integrity)
	..()

/obj/item/clothing/neck/roguetown/carved
	no_loot_taint = TRUE
	name = "雕刻护符"
	desc = "你本不该看到这个。"
	icon_state = "psycross_w"
	item_state = "psycross_w"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 0
	salvage_result = null
	smeltresult = null
	nudist_approved = TRUE
	dropshrink = 0.75

/obj/item/clothing/neck/roguetown/carved/jadeamulet
	name = "玉护符"
	desc = "一枚由玉雕成的护符。"
	icon_state = "amulet_jade"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 60

/obj/item/clothing/neck/roguetown/carved/turqamulet
	name = "天青石护符"
	desc = "一枚由天青石雕成的护符。"
	icon_state = "amulet_turq"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 85

/obj/item/clothing/neck/roguetown/carved/onyxaamulet
	name = "缟玛瑙护符"
	desc = "一枚由缟玛瑙雕成的护符。"
	icon_state = "amulet_onyxa"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 40

/obj/item/clothing/neck/roguetown/carved/coralamulet
	name = "心石护符"
	desc = "一枚由心石雕成的护符。"
	icon_state = "amulet_coral"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 70

/obj/item/clothing/neck/roguetown/carved/amberamulet
	name = "琥珀护符"
	desc = "一枚由琥珀雕成的护符。"
	icon_state = "amulet_amber"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 60

/obj/item/clothing/neck/roguetown/carved/opalamulet
	name = "欧泊护符"
	desc = "一枚由欧泊雕成的护符。"
	icon_state = "amulet_opal"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 90

/obj/item/clothing/neck/roguetown/carved/roseamulet
	name = "玫瑰石护符"
	desc = "一枚由玫瑰石雕成的护符。"
	icon_state = "amulet_rose"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 25

/obj/item/clothing/neck/roguetown/carved/shellamulet
	name = "贝壳护符"
	desc = "一枚由贝壳雕成的护符。"
	icon_state = "amulet_shell"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 25

/obj/item/clothing/neck/roguetown/carved/porcelainamulet
	name = "瓷护符"
	desc = "一枚用细瓷制成的小巧护符。"
	icon_state = "amulet_porcelain"
	obj_flags = CAN_BE_HIT|UNIQUE_RENAME
	pottery_fragile = TRUE
	worn_sprite_sex = MALE
	sellprice = 40

/obj/item/clothing/neck/roguetown/carved/porcelainamulet/throw_impact(atom/hit_atom, datum/thrownthing/thrownthing)
	if(pottery_throw_shatter(hit_atom, thrownthing))
		return
	return ..()

/obj/item/clothing/neck/roguetown/carved/porcelainamulet/attackby(obj/item/I, mob/living/carbon/human/user)
	if(porcelain_glaze(I, user))
		return
	return ..()

/obj/item/clothing/neck/roguetown/carved/chitinamulet
	name = "甲壳护符"
	desc = "一枚由甲虫甲壳雕成的护符。"
	icon_state = "amulet_shell"
	color = "#7B8C5E"
	slot_flags = ITEM_SLOT_NECK
	sellprice = 20

// AP port.

/obj/item/clothing/neck/roguetown/psicross/inhumen/g
	is_gold = TRUE
	name = "金色倒置教十字"
	desc = "'你可愿活得甘美纵情？死亡不过是一道镣铐；若你想挣脱它冰冷的钳握，你所要做的……不过是把信念托付于我。'"
	icon_state = "zcross_g"
	resistance_flags = FIRE_PROOF
	sellprice = 100

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios
	name = "马西奥斯护符"
	desc = "他曾只是黑暗中的一簇火焰。而今，他的信众将一同燃得比暴君般的太阳更炽烈。"
	icon_state = "matthios"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING
	smeltresult = null

/obj/item/clothing/neck/roguetown/psicross/inhumen/graggar
	name = "格拉加尔护符"
	desc = "鲜血只会通往荣耀，而暴力孕育神性。绝不止于此。征服，不过是胜利的另一种名字。"
	icon_state = "graggar"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING
	smeltresult = null

/obj/item/clothing/neck/roguetown/psicross/inhumen/graggar/bronze
	name = "青铜格拉加尔护符"
	desc = "'一切都会消失，连同你所爱的一切与每一个人！当最后一团火焰也被彻底掐灭之后，你还剩下什么？！'</br>‎  </br>'……你。我至少还会有你。'"
	icon_state = "graggar_b"
	item_state = "graggar_b"
	sellprice = 25

/obj/item/clothing/neck/roguetown/psicross/inhumen/baotha
	name = "巴欧萨护符"
	desc = "一个由黄金铸成的空洞承诺。它沉甸甸地压着甜酒化作毒药的记忆，也承载着那份迟迟不肯消散的悲伤所带来的慰藉。"
	icon_state = "baotha"
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING
	smeltresult = null

/obj/item/clothing/neck/roguetown/psicross/ten
	name = "十神护符"
	desc = "十神永恒不灭，团结即是力量。数百年来始终坚定地对抗黑暗。"
	icon_state = "undivided"
	slot_flags = ITEM_SLOT_NECK|ITEM_SLOT_HIP|ITEM_SLOT_WRISTS|ITEM_SLOT_RING

/obj/item/clothing/neck/roguetown/psicross/silver/undivided
	name = "银十神护符"
	desc = "白银为护，永恒为印；以十神之名，我命你滚回地狱！"
	icon_state = "undivided_s"
	sellprice = 50

/obj/item/clothing/neck/roguetown/collar/fur
	name = "毛皮领"
	desc = "用猎获毛皮制成的厚领子，披在肩头。"
	icon_state = "furscarf"
	item_state = "furscarf"
	salvage_result = /obj/item/natural/fur
	salvage_amount = 1
	sewrepair = TRUE
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/neck.dmi'

/obj/item/clothing/neck/roguetown/cravat
	name = "领巾"
	desc = "奥塔瓦的时尚。一条系在颈部的布巾，让人显得更为文雅。"
	icon_state = "cravat"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/neck.dmi'

/obj/item/clothing/neck/roguetown/ruffle
	name = "褶边领"
	desc = "滑稽的蕾丝领子，通常由弄臣佩戴。"
	icon_state = "ruffle"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/neck.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/neck.dmi'

/obj/item/clothing/neck/roguetown/metalamulet
	worn_sprite_sex = MALE
	name = "金属护符"
	slot_flags = ITEM_SLOT_NECK
	dropshrink = 0.75
	anvilrepair = /datum/skill/craft/armorsmithing
	resistance_flags = FIRE_PROOF
	nudist_approved = TRUE
	grid_width = 32
	grid_height = 32

/obj/item/clothing/neck/roguetown/metalamulet/gold
	name = "金护符"
	desc = "一枚式样简朴的金护符。"
	icon_state = "amuletg"
	item_state = "amuletg"
	sellprice = 60
	is_gold = TRUE

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem
	name = "金嵌宝护符"
	sellprice = 120
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/amber
	name = "金琥珀护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的琥珀。"
	icon_state = "gold_amber"
	sellprice = 120 + SELLPRICE_AMBER

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/onyxa
	name = "金缟玛瑙护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的缟玛瑙。"
	icon_state = "gold_onyxa"
	sellprice = 120 + SELLPRICE_ONYXA

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/jade
	name = "金玉护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的玉。"
	icon_state = "gold_jade"
	sellprice = 120 + SELLPRICE_JADE

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/rose
	name = "金玫瑰石护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的玫瑰石。"
	icon_state = "gold_rose"
	sellprice = 120 + SELLPRICE_ROSESTONE

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/shell
	name = "金贝壳护符"
	desc = "一枚奢华的金护符，镶着一片打磨光洁的贝壳。"
	icon_state = "gold_shell"
	sellprice = 120 + SELLPRICE_CLAMSHELL

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/coral
	name = "金心石护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的心石。"
	icon_state = "gold_coral"
	sellprice = 120 + SELLPRICE_HEARTSTONE

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/opal
	name = "金欧泊护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的欧泊。"
	icon_state = "gold_opal"
	sellprice = 120 + SELLPRICE_OPAL

/obj/item/clothing/neck/roguetown/metalamulet/gold/gem/turq
	name = "金天青石护符"
	desc = "一枚奢华的金护符，镶着一块打磨光洁的天青石。"
	icon_state = "gold_turq"
	sellprice = 120 + SELLPRICE_CERULITE

/obj/item/clothing/neck/roguetown/metalamulet/gold/tears
	name = "爱之泪护符"
	desc = "一件镶有黑钻石的首饰，象征着幸福与安宁的表象之下深藏的痛苦和悲伤。"
	icon_state = "loveamulet"
	sellprice = 120 + SELLPRICE_DORPEL
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/neck/roguetown/metalamulet/silver
	name = "银护符"
	desc = "一枚式样简朴的银护符。"
	icon_state = "amulets"
	item_state = "amulets"
	sellprice = 45
	is_silver = TRUE

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem
	name = "银嵌宝护符"
	sellprice = 90
	smeltresult = /obj/item/ingot/silver

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/amber
	name = "银琥珀护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的琥珀。"
	icon_state = "silver_amber"
	sellprice = 90 + SELLPRICE_AMBER

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/onyxa
	name = "银缟玛瑙护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的缟玛瑙。"
	icon_state = "silver_onyxa"
	sellprice = 90 + SELLPRICE_ONYXA

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/jade
	name = "银玉护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的玉。"
	icon_state = "silver_jade"
	sellprice = 90 + SELLPRICE_JADE

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/rose
	name = "银玫瑰石护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的玫瑰石。"
	icon_state = "silver_rose"
	sellprice = 90 + SELLPRICE_ROSESTONE

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/shell
	name = "银贝壳护符"
	desc = "一枚奢华的银护符，镶着一片打磨光洁的贝壳。"
	icon_state = "silver_shell"
	sellprice = 90 + SELLPRICE_CLAMSHELL

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/coral
	name = "银心石护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的心石。"
	icon_state = "silver_coral"
	sellprice = 90 + SELLPRICE_HEARTSTONE

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/opal
	name = "银欧泊护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的欧泊。"
	icon_state = "silver_opal"
	sellprice = 90 + SELLPRICE_OPAL

/obj/item/clothing/neck/roguetown/metalamulet/silver/gem/turq
	name = "银天青石护符"
	desc = "一枚奢华的银护符，镶着一块打磨光洁的天青石。"
	icon_state = "silver_turq"
	sellprice = 90 + SELLPRICE_CERULITE
