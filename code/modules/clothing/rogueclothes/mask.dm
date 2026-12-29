/obj/item/clothing/mask/rogue/MiddleClick(mob/user)
	overarmor = !overarmor
	to_chat(user, span_info("我把[src]戴在头发[overarmor ? "下面" : "上面"]。"))
	if(overarmor)
		alternate_worn_layer = HOOD_LAYER //Below Hair Layer
	else
		alternate_worn_layer = BACK_LAYER //Above Hair Layer
	user.update_inv_wear_mask()

/obj/item/clothing/mask/rogue
	name = ""
	icon = 'icons/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/masks.dmi'
	body_parts_covered = FACE
	slot_flags = ITEM_SLOT_MASK
	experimental_inhand = FALSE
	experimental_onhip = FALSE
	var/overarmor = TRUE

/obj/item/clothing/mask/rogue/AltRightClick(mob/user)
	if(!istype(loc, /mob/living/carbon))
		return
	var/mob/living/carbon/H = user
	if(toggle_snout())
		to_chat(user, span_info("我[snouting ? "在[src]上为口鼻腾出空间" : "把[src]戴得更紧"]。"))
		H.update_inv_wear_mask()

/obj/item/clothing/mask/rogue/equipped(mob/user, slot)
	. = ..()
	restore_snout()

/obj/item/clothing/mask/rogue/examine(mob/user)
	. = ..()
	if(is_snoutable())
		. += span_notice("Alt+右键可为吻部腾出空间。")

/// Swaps the side of the face the item is worn on. Needs mirrored "_rev" sprites
/obj/item/clothing/mask/rogue/proc/swap_side()
	icon_state = icon_state == initial(icon_state) ? "[icon_state]_rev" : initial(icon_state)
	update_icon()
	update_slot_icon()

/obj/item/clothing/mask/rogue/spectacles
	name = "眼镜"
	icon_state = "glasses"
	break_sound = 'sound/combat/hits/onglass/glasses_break.ogg'
	attacked_sound = 'sound/combat/hits/onglass/glasshit.ogg'
	max_integrity = 20
	integrity_failure = 0.5
	resistance_flags = FIRE_PROOF
	body_parts_covered = EYES
	nudist_approved = TRUE
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HEAD
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
//	block2add = FOV_BEHIND

/obj/item/clothing/mask/rogue/spectacles/inq
	name = "奥塔瓦夜影镜片"
	icon_state = "bglasses"
	desc = "它既为耐用而造，也注定会在奥塔瓦那少数蒙受诺克圣恩之人中引发争论。究竟该不该在诺克之光下夜行？这些镜片看起来可以用右手食指小心一拨便移开。"
	max_integrity = 300
	integrity_failure = 0.5
	resistance_flags = FIRE_PROOF
	body_parts_covered = EYES
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HEAD
	anvilrepair = /datum/skill/craft/armorsmithing
	var/lensmoved = FALSE

/obj/item/clothing/mask/rogue/spectacles/inq/spawnpair
	lensmoved = TRUE

/obj/item/clothing/mask/rogue/spectacles/inq/equipped(mob/user, slot)
	..()

	if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		if(!lensmoved)
			ADD_TRAIT(user, TRAIT_NOCSHADES, "redlens")
			return

/obj/item/clothing/mask/rogue/spectacles/inq/update_icon(mob/user, slot)
	cut_overlays()
	..()
	if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		var/mutable_appearance/redlenses = mutable_appearance(mob_overlay_icon, "bglasses_glow")
		redlenses.layer = 19
		redlenses.plane = 20
		user.add_overlay(redlenses)

/obj/item/clothing/mask/rogue/spectacles/inq/attack_right(mob/user, slot)
	..()

	if(!lensmoved)
		to_chat(user, span_info("你悄悄将内层镜片拨到一边。"))
		REMOVE_TRAIT(user, TRAIT_NOCSHADES, "redlens")
		lensmoved = TRUE
		return
	to_chat(user, span_info("你悄悄将内层镜片拨回原位。"))
	ADD_TRAIT(user, TRAIT_NOCSHADES, "redlens")
	lensmoved = FALSE

/obj/item/clothing/mask/rogue/spectacles/inq/dropped(mob/user, slot)
	..()
	if(slot != SLOT_WEAR_MASK || slot == SLOT_HEAD)
		if(!lensmoved)
			REMOVE_TRAIT(user, TRAIT_NOCSHADES, "redlens")
			return
		lensmoved = FALSE

/obj/item/clothing/mask/rogue/spectacles/golden
	is_gold = TRUE
	name = "金色眼镜"
	icon_state = "goggles"
	max_integrity = 35
	integrity_failure = 0.5
	resistance_flags = FIRE_PROOF
	body_parts_covered = EYES
	anvilrepair = /datum/skill/craft/armorsmithing
	var/active_item = FALSE
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/spectacles/golden/equipped(mob/user, slot)
	..()
	if(active_item)
		return
	else if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		ADD_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, "[type]")
		if (user.get_skill_level(/datum/skill/craft/engineering) >= 2)
			ADD_TRAIT(user, TRAIT_ENGINEERING_GOGGLES, "[type]")
			user.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/engineeranalyze)
			to_chat(user, span_notice("该开工了。"))
			active_item = TRUE
			return
		else
			to_chat(user, span_notice("我看不懂眼前这些文字和数字。"))
			return
	else
		return

/obj/item/clothing/mask/rogue/spectacles/golden/dropped(mob/user, slot)
	..()
	if(HAS_TRAIT(src, TRAIT_SANDSTORM_GOGGLES))
		REMOVE_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, "[type]")
	if(active_item)
		active_item = FALSE
		REMOVE_TRAIT(user, TRAIT_ENGINEERING_GOGGLES, "[type]")
		user.mind.RemoveSpell(new /obj/effect/proc_holder/spell/invoked/engineeranalyze)
		to_chat(user, span_notice("该停工了。"))

/obj/item/clothing/mask/rogue/spectacles/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/spill, null, 'sound/blank.ogg')

/obj/item/clothing/mask/rogue/spectacles/Crossed(mob/crosser)
	if(isliving(crosser) && !obj_broken)
		take_damage(11, BRUTE, "blunt", 1)
	..()

/obj/item/clothing/mask/rogue/spectacles/goggles
	name = "防沙护目镜"
	icon_state = "goggles_sandstorm"
	desc = "一副样式较旧的护目镜，用来保护佩戴者免受沙暴侵袭。"
	max_integrity = 35
	integrity_failure = 0.5
	resistance_flags = FIRE_PROOF
	body_parts_covered = EYES
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/mask/rogue/spectacles/goggles/equipped(mob/user, slot)
	..()
	if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		ADD_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, "generic")
	user.update_fov_angles()

/obj/item/clothing/mask/rogue/spectacles/goggles/dropped(mob/user)
	..()
	if(HAS_TRAIT(user, TRAIT_SANDSTORM_GOGGLES))
		REMOVE_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, "generic")
	user.update_fov_angles()

/obj/item/clothing/mask/rogue/eyepatch
	name = "眼罩"
	desc = "一只适配右眼的眼罩。"
	icon_state = "eyepatch"
	max_integrity = 20
	integrity_failure = 0.5
	block2add = FOV_RIGHT
	body_parts_covered = EYES
	sewrepair = TRUE
	nudist_approved = TRUE

/obj/item/clothing/mask/rogue/eyepatch/left
	desc = "一只适配左眼的眼罩。"
	icon_state = "eyepatch_l"
	block2add = FOV_LEFT

/obj/item/clothing/mask/rogue/lordmask
	is_gold = TRUE
	name = "金色半面具"
	desc = "仿佛半张脸都化作了黄金。"
	icon_state = "lmask"
	sellprice = 50
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
	resistance_flags = FIRE_PROOF

/obj/item/clothing/mask/rogue/lordmask/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/mask/rogue/lordmask/l
	icon_state = "lmask_l"

/obj/item/clothing/mask/rogue/lordmask/tarnished
	name = "斑驳金色半面具"
	desc = "这些符文与护印本为恶魔而设；黄金却以一种违背常理的方式锈蚀，仿佛承受着不可能存在的痛苦。如今这黄金已不值分文，但纳莱迪人佩戴它们的理由从来不在这里。"
	sellprice = 20

/obj/item/clothing/mask/rogue/sack
	name = "麻袋面具"
	desc = "一个挖了眼洞的棕色麻袋。"
	icon_state = "sackmask"
	blocksound = SOFTHIT
	break_sound = 'sound/foley/cloth_rip.ogg'
	drop_sound = 'sound/foley/dropsound/cloth_drop.ogg'
	max_integrity = ARMOR_INT_MASK_CLOTH
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	flags_inv = HIDEFACE|HIDESNOUT|HIDEHAIR|HIDEEARS
	body_parts_covered = FACE|HEAD
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	armor = ARMOR_PADDED
	sewrepair = TRUE
	cold_protection = HEAD
	min_cold_protection_temperature = BODYTEMP_COLD_LEVEL_ONE_MAX

/obj/item/clothing/mask/rogue/sack/psy
	name = "普赛顿麻袋面具"
	desc = "一个普通的棕色麻袋。这一个被挖出了眼洞，表面还粗糙地用粉笔画着普赛顿的教十字，看上去足以令大多数人不安。"
	icon_state = "sackmask_psy"

/obj/item/clothing/mask/rogue/facemask/steel/confessor
	name = "古怪面具"
	desc = "据说这副面具的最初版本曾在圣赛勒斯提亚帝国覆灭前用于隐秘仪式，如今则被重新用作奥塔瓦正教密探的遮面之物。<br> <br>也有人说它本身就是一件异端之物，却又是必要之恶，能让佩戴者免遭左道邪法侵害。每当你呼吸时，口中都会泛起一股铜味。"
	icon_state = "confessormask"
	max_integrity = ARMOR_INT_MASK_STEEL
	equip_sound = 'sound/items/confessormaskon.ogg'
	smeltresult = /obj/item/ingot/steel
	var/worn = FALSE
	slot_flags = ITEM_SLOT_MASK

/obj/item/clothing/mask/rogue/facemask/steel/confessor/equipped(mob/living/carbon/human/user, slot)
	. = ..()
	if(user.wear_mask == src)
		worn = TRUE

/obj/item/clothing/mask/rogue/facemask/steel/confessor/dropped(mob/user)
	. = ..()
	if(worn)
		playsound(user, 'sound/items/confessormaskoff.ogg', 80)
		worn = FALSE

/obj/item/clothing/mask/rogue/facemask/steel/confessor/attackby(obj/item/I, mob/user, params)
	. = ..()
	if(istype(I, /obj/item/clothing/mask/rogue/spectacles/inq))
		user.visible_message(span_warning("[user]开始把[I]的镜片装进[src]里。"))
		if(do_after(user, 4 SECONDS))
			var/obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed/P = new /obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed(get_turf(src.loc))
			if(user.is_holding(src))
				user.dropItemToGround(src)
				user.put_in_hands(P)
			P.obj_integrity = src.obj_integrity
			qdel(src)
			qdel(I)
		else
			user.visible_message(span_warning("[user]停止把镜片装进[src]里。"))
		return

/obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed
	name = "更古怪面具"
	desc = "据说这副面具的最初版本曾在圣赛勒斯提亚帝国覆灭前用于隐秘仪式，如今则被重新用作奥塔瓦正教密探的遮面之物。<br> <br>也有人说它本身就是一件异端之物，却又是必要之恶，能让佩戴者免遭左道邪法侵害。每当你呼吸时，口中都会泛起一股铜味。"
	icon_state = "confessormask_lens"
	var/lensmoved = TRUE

/obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed/equipped(mob/user, slot)
	..()
	if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		if(!lensmoved)
			ADD_TRAIT(user, TRAIT_NOCSHADES, "redlens")
			return

/obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed/attack_right(mob/user, slot)
	..()
	if(!lensmoved)
		to_chat(user, span_info("你悄悄将内层镜片拨到一边。"))
		REMOVE_TRAIT(user, TRAIT_NOCSHADES, "redlens")
		lensmoved = TRUE
		return
	to_chat(user, span_info("你悄悄将内层镜片拨回原位。"))
	ADD_TRAIT(user, TRAIT_NOCSHADES, "redlens")
	lensmoved = FALSE

/obj/item/clothing/mask/rogue/facemask/steel/confessor/lensed/dropped(mob/user, slot)
	..()
	if(slot != SLOT_WEAR_MASK || slot == SLOT_HEAD)
		if(!lensmoved)
			REMOVE_TRAIT(user, TRAIT_NOCSHADES, "redlens")
			return

/obj/item/clothing/mask/rogue/wildguard
	name = "荒野守卫"
	desc = "一副仿照登多尔咆哮野兽制成的面具。"
	icon_state = "wildguard"
	blocksound = PLATEHIT
	break_sound = 'sound/foley/breaksound.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	max_integrity = ARMOR_INT_MASK_IRON
	resistance_flags = FIRE_PROOF
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE|HIDESNOUT
	body_parts_covered = FACE
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/iron
	sewrepair = FALSE

/obj/item/clothing/mask/rogue/facemask
	name = "铁面具"
	icon_state = "imask"
	max_integrity = ARMOR_INT_MASK_IRON
	blocksound = PLATEHIT
	break_sound = 'sound/foley/breaksound.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	resistance_flags = FIRE_PROOF
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE|HIDESNOUT
	body_parts_covered = FACE
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	experimental_onhip = TRUE
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/iron
	sewrepair = FALSE

/obj/item/clothing/mask/rogue/facemask/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_FENCERDEXTERITY)
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/mask/rogue/facemask/equipped(mob/user, slot)
	..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.update_fov_angles()

/obj/item/clothing/mask/rogue/facemask/dropped(mob/user)
	..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.update_fov_angles()

/obj/item/clothing/mask/rogue/facemask/shadowfacemask
	name = "蛛骑士面具"
	desc = "一副饰有蛛形纹样的金属面具。阴森的面容，出自阴森的种族之手。"
	icon_state = "shadowfacemask"

/obj/item/clothing/mask/rogue/facemask/ancient
	name = "远古面具"
	desc = "打磨光亮的吉尔布兰泽被塑成一张威吓十足的面容。指尖触及面颊时，它温热得宛如血肉。但那并不是血肉。至少现在还不是。"
	max_integrity = 200
	icon_state = "ancientmask"
	smeltresult = /obj/item/ingot/aaslag
	chunkcolor = "#532e25"
	material_category = ARMOR_MAT_PLATE

/obj/item/clothing/mask/rogue/facemask/ancient/decrepit
	name = "破旧面具"
	desc = "磨损的青铜被塑成一张永不眨眼的面容。唯有那些深埋于断首山腹地的雕像，才与它同样有着起皱的嘴角与冷酷发号施令的讥笑。"
	max_integrity = 75
	color = "#bb9696"
	anvilrepair = null

/obj/item/clothing/mask/rogue/facemask/copper
	name = "铜面具"
	icon_state = "cmask"
	desc = "一副厚重的铜面具，能遮蔽并保护面部，只是效果算不上好。"
	armor = ARMOR_BRONZE
	smeltresult = /obj/item/ingot/copper

/obj/item/clothing/mask/rogue/facemask/bronze
	name = "青铜面具"
	desc = "熠熠生辉的青铜，弯制成形，既能替佩戴者挡下他人的审视，也能护其免受伤害。"
	armor = ARMOR_PLATE
	armor_class = ARMOR_CLASS_LIGHT
	icon_state = "bronzemask"
	item_state = "bronzemask"
	max_integrity = ARMOR_INT_MASK_BRONZE
	smeltresult = /obj/item/ingot/bronze

/obj/item/clothing/mask/rogue/facemask/bronze/classic
	name = "青铜死亡面具"
	icon_state = "bronzemask_legacy"
	item_state = "bronzemask_legacy"
	desc = "熠熠生辉的青铜，被精心塑造成模仿他人容貌的模样。文明最古老的迷信之一，便是相信戴上这样的面具，能分得被模仿者的一丝力量。"

/obj/item/clothing/mask/rogue/facemask/bronze/anthro
	name = "青铜面具"
	icon_state = "bronzemask_snout"
	item_state = "bronzemask_snout"

/obj/item/clothing/mask/rogue/facemask/bronze/classic/anthro
	name = "青铜死亡面具"
	icon_state = "bronzemask_legacy_snout"
	item_state = "bronzemask_legacy_snout"

/obj/item/clothing/mask/rogue/facemask/hound
	name = "猎犬面具"
	icon_state = "imask_snout"
	max_integrity = 100
	blocksound = PLATEHIT
	break_sound = 'sound/foley/breaksound.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'

	flags_inv = HIDEFACE|HIDESNOUT
	body_parts_covered = FACE
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	experimental_onhip = TRUE
	smeltresult = /obj/item/ingot/iron

/obj/item/clothing/mask/rogue/facemask/psydonmask
	name = "普赛顿面具"
	desc = "一副银制面具，永远凝固着一种无可置疑的欢愉神情。圣赛利克斯教团至今拿不准，它究竟象征着普赛顿的“欢悦”、“戏剧性”，还是二者难以捉摸的交融。"
	icon_state = "psydonmask"
	item_state = "psydonmask"

/obj/item/clothing/mask/rogue/facemask/steel/graggar
	name = "凶暴颚面具"
	desc = "碎裂的颚骨、残缺的牙齿与凹陷的金属，正配得上同样残破的头颅。它模仿凶星的面容，龇牙咆哮。"
	icon_state = "graggarplatemask"
	body_parts_covered = MOUTH|NOSE
	flags_inv = HIDEFACE|HIDESNOUT

/obj/item/clothing/mask/rogue/facemask/steel/graggar/ComponentInitialize()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "ARMOR", "RENDERED ASUNDER")

/*
/obj/item/clothing/mask/rogue/facemask/prisoner
	name = "诅咒面具"
	icon_state = "cursemask"
	desc = "一副会锁死在头上的铁面具，几乎不可能自行摘下。看起来像是附着了某种邪恶魔法……"
	body_parts_covered = NONE //So that surgery can be done through the mask.
	var/active_item
	var/bounty_amount

/obj/item/clothing/mask/rogue/facemask/prisoner/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)

/obj/item/clothing/mask/rogue/facemask/prisoner/dropped(mob/living/carbon/human/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_PACIFISM, "cursedmask")
	REMOVE_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "cursedmask")
	if(QDELETED(src))
		return
	qdel(src)

/obj/item/clothing/mask/rogue/facemask/prisoner/proc/timerup(mob/living/carbon/human/user)
	REMOVE_TRAIT(user, TRAIT_PACIFISM, "cursedmask")
	REMOVE_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "cursedmask")
	visible_message(span_warning("诅咒面具咔哒一声开启，从[user]脸上脱落，掉到地上后自行散开；他们的赎罪已经完成。"))
	say("你的赎罪已经完成。")
	for(var/name in GLOB.outlawed_players)
		if(user.real_name == name)
			GLOB.outlawed_players -= user.real_name
			priority_announce("[user.real_name]已完成赎罪。于拉沃克斯眼中，正义已得伸张。", "赎罪", 'sound/misc/bell.ogg')
	playsound(src.loc, pick('sound/items/pickgood1.ogg','sound/items/pickgood2.ogg'), 5, TRUE)
	if(QDELETED(src))
		return
	qdel(src)


/obj/item/clothing/mask/rogue/facemask/prisoner/equipped(mob/living/user, slot)
	. = ..()
	if(active_item)
		return
	else if(slot == SLOT_WEAR_MASK)
		active_item = TRUE
		to_chat(user, span_warning("这副受诅咒的面具让我失去了争斗之心！"))
		ADD_TRAIT(user, TRAIT_PACIFISM, "cursedmask")
		ADD_TRAIT(user, TRAIT_SPELLCOCKBLOCK, "cursedmask")
		if(HAS_TRAIT(user, TRAIT_RITUALIST))
			user.apply_status_effect(/datum/status_effect/debuff/ritesexpended)
		var/timer = 5 MINUTES //Base timer is 5 minutes, additional time added per bounty amount

		if(bounty_amount >= 10)
			var/additional_time = bounty_amount * 0.1 // 10 mammon = 1 minute
			additional_time = round(additional_time)
			timer += additional_time MINUTES

		var/timer_minutes = timer / 600

		addtimer(CALLBACK(src, PROC_REF(timerup), user), timer)
		say("你的赎罪将在[timer_minutes]分钟后完成。")
	return
*/

/obj/item/clothing/mask/rogue/facemask/steel
	name = "钢面具"
	icon_state = "smask"
	max_integrity = ARMOR_INT_MASK_STEEL
	smeltresult = /obj/item/ingot/steel

/obj/item/clothing/mask/rogue/facemask/steel/hound
	name = "钢猎犬面具"
	desc = "一副为有吻部者打造的钢面具，可保护眼睛、鼻子与口鼻，同时遮住面容。"
	icon_state = "smask_snout"

/obj/item/clothing/mask/rogue/facemask/steel/steppesman
	name = "草原人战面具"
	desc = "一副钢制面具，被塑造成一张颇具魅力的汉子面孔！高耸的颧骨、挺直的鼻梁，还有一撇醒目的大胡子。不过嘛，阿夫尼克以外的人多半不会觉得戴上它的你有多迷人。"
	max_integrity = ARMOR_INT_MASK_STEEL + 50
	icon_state = "steppemask"
	layer = HEAD_LAYER

/obj/item/clothing/mask/rogue/facemask/steel/steppesman/anthro
	name = "草原人兽面具"
	desc = "一副钢制面具，被塑造成一张颇具魅力的兽人面孔！高耸的颧骨、鼻梁，以及充作胡须的细小尖刺一应俱全。不过嘛，阿夫纳尔以外的人多半不会觉得戴上它的你有多迷人。"
	icon_state = "steppemask_snout"

/obj/item/clothing/mask/rogue/facemask/goldmask
	is_gold = TRUE
	name = "黄金面具"
	icon_state = "goldmask"
	max_integrity = ARMOR_INT_MASK_GOLD
	sellprice = 100
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/mask/rogue/facemask/silver
	name = "银面具"
	desc = "一张冷峻的白银面孔，额前三枚尖饰可以折起。忏悔者戴上它来遮羞，猎人则用它来驱退畏惧白银的邪物。"
	icon_state = "silvermask"
	toggle_icon_state = FALSE
	max_integrity = ARMOR_INT_MASK_STEEL
	sellprice = 90
	smeltresult = /obj/item/ingot/silver
	is_silver = TRUE

/obj/item/clothing/mask/rogue/facemask/silver/examine(mob/user)
	. = ..()
	. += span_notice("右键点击可收起或展开尖饰。")

/// Folds the prongs in or out. Looks only, protection stays the same
/obj/item/clothing/mask/rogue/facemask/silver/attack_right(mob/user)
	..()
	var/folding = icon_state == initial(icon_state)
	icon_state = folding ? "silvermask_rimless" : initial(icon_state)
	playsound(src, folding ? 'sound/items/indexer_shut.ogg' : 'sound/items/indexer_open.ogg', 65, TRUE)
	update_icon()
	update_slot_icon()

/obj/item/clothing/mask/rogue/facemask/silver/decorative
	name = "锡面具"
	desc = "薄锡片压成一张冷峻的面孔，打磨得宛如白银，额前三枚尖饰可以折起。它能遮住面容，却挡不住刀刃，也吓不退吸血鬼。"
	armor = list("blunt" = 0, "slash" = 0, "stab" = 0, "piercing" = 0, "fire" = 0, "acid" = 0)
	block2add = null
	sellprice = 3
	smeltresult = null
	is_silver = FALSE

/obj/item/clothing/mask/rogue/facemask/yoruku_oni
	name = "鬼面具"
	desc = "一副木制面具，雕成据说游荡于卡曾郡山中的恶鬼模样。"
	icon_state = "oni"

/obj/item/clothing/mask/rogue/facemask/yoruku_kitsune
	name = "狐面具"
	desc = "一副木制面具，雕成据说在卡曾郡森林中施展恶作剧的狐灵模样。"
	icon_state = "kitsune"

/obj/item/clothing/mask/rogue/facemask/steel/kazengun
	name = "士兵半面具"
	desc = "战争的第一课，就是若能和平度日便再好不过。"
	block2add = null
	body_parts_covered = MOUTH|NOSE
	max_integrity = ARMOR_INT_MASK_STEEL
	icon_state = "kazengunmouthguard"
	item_state = "kazengunmouthguard"

/obj/item/clothing/mask/rogue/facemask/steel/kazengun/full
	name = "食人魔面具"
	desc = "\"第二课：富人做梦，穷人为让梦成真而死。\""
	block2add = FOV_BEHIND
	body_parts_covered = FACE
	max_integrity = ARMOR_INT_MASK_STEEL
	icon_state = "kazengunfaceguard"
	item_state = "kazengunfaceguard"

/obj/item/clothing/mask/rogue/shepherd
	name = "半面具"
	icon_state = "shepherd"
	flags_inv = HIDEFACE|HIDEFACIALHAIR|HIDESNOUT
	block2add = null
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	toggle_icon_state = TRUE
	experimental_onhip = TRUE
	sewrepair = TRUE
	nudist_approved = TRUE
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/shepherd/shadowmask
	name = "紫色半面具"
	icon_state = "shadowmask"
	desc = "适合那些以王冠之名行龌龊勾当时遮住自己面孔的人。"

/obj/item/clothing/mask/rogue/shepherd/shadowmask/delf
	desc = "前方点缀着细小的白色染斑，像极了牙齿，仿佛有一道笑容自阴影中狞望而来。"

/obj/item/clothing/mask/rogue/physician
	name = "瘟疫面具"
	desc = "还有什么实验室，能比血流成河的战场更合适呢？"
	icon_state = "physmask"
	flags_inv = HIDEFACE|HIDEFACIALHAIR|HIDESNOUT
	body_parts_covered = FACE|EYES|MOUTH
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	sewrepair = TRUE
	salvage_result = /obj/item/natural/hide/cured
	salvage_amount = 1
	nudist_approved = TRUE

/obj/item/clothing/mask/rogue/physician/head
	name = "首席医师面具"
	desc = "身份显赫之人，自然要配上最大的鸟喙。"
	icon_state = "head_phys" // shoutout the_hotline for allowing me to use this sprites. I love you.


/obj/item/clothing/mask/rogue/physician/equipped(mob/living/carbon/user, slot)
	. = ..()
	if(slot == SLOT_WEAR_MASK)
		ADD_TRAIT(user, TRAIT_NOSTINK, "[type]")

/obj/item/clothing/mask/rogue/physician/dropped(mob/living/carbon/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_NOSTINK, "[type]")

/obj/item/clothing/mask/rogue/skullmask
	name = "骷髅面具"
	desc = "一副骷髅造型的面具，专为恫吓旁人而制。"
	icon_state = "skullmask"
	max_integrity = ARMOR_INT_MASK_BONE
	blocksound = PLATEHIT
	break_sound = 'sound/foley/breaksound.ogg'
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'
	resistance_flags = FIRE_PROOF
	armor = ARMOR_PADDED_BAD
	flags_inv = HIDEFACE|HIDESNOUT
	body_parts_covered = FACE
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	experimental_onhip = TRUE
	smeltresult = /obj/item/natural/bone
	salvage_result = /obj/item/natural/bone
	salvage_amount = 1
	nudist_approved = TRUE
	sewrepair = FALSE

/obj/item/clothing/mask/rogue/ragmask
	name = "碎布面具"
	icon_state = "ragmask"
	flags_inv = HIDEFACE|HIDEFACIALHAIR|HIDESNOUT
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	toggle_icon_state = TRUE
	experimental_onhip = TRUE
	sewrepair = TRUE
	nudist_approved = TRUE
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/ragmask/red //predyed mask for NPCs
	color = CLOTHING_RED

/obj/item/clothing/mask/rogue/ragmask/azure  //predyed mask for gang
	color = CLOTHING_AZURE

/obj/item/clothing/mask/rogue/ragmask/black
	color = CLOTHING_BLACK

/obj/item/clothing/mask/rogue/lordmask/naledi
	name = "战学者面具"
	item_state = "naledimask"
	icon_state = "naledimask"
	desc = "这些符文与护印本为恶魔而设；黄金却以一种违背常理的方式锈蚀，仿佛承受着不可能存在的痛苦。其间最醒目的刻痕，是纳莱迪教十字的形状。它经过装甲加固，可保护佩戴者的面部。"
	max_integrity = ARMOR_INT_MASK_IRON
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE|HIDESNOUT
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	sellprice = 0
/obj/item/clothing/mask/rogue/lordmask/naledi/ComponentInitialize()
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_NALEDI, "naledi_mask")
	AddComponent(/datum/component/armour_filtering/positive, TRAIT_MAGEDEXTERITY)

/obj/item/clothing/mask/rogue/lordmask/naledi/build_worn_icon(default_layer = 0, default_icon_file = null, isinhands = FALSE, femaleuniform = NO_FEMALE_UNIFORM, override_state = null, female = FALSE, customi = null, sleeveindex, boobed_overlay = FALSE, icon/clip_mask = null)
	if(default_layer == BELT_LAYER)
		return
	return ..()

/obj/item/clothing/mask/rogue/lordmask/naledi/equipped(mob/living/user, slot)
	..()
	if(slot == SLOT_WEAR_MASK || slot == SLOT_HEAD)
		ADD_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, CLOTHING_TRAIT)
		flags_inv = initial(flags_inv)
	else
		flags_inv = NONE
	user.rebuild_obscured_flags()
	user.update_fov_angles()

/obj/item/clothing/mask/rogue/lordmask/naledi/dropped(mob/living/user)
	..()
	REMOVE_TRAIT(user, TRAIT_SANDSTORM_GOGGLES, CLOTHING_TRAIT)
	flags_inv = initial(flags_inv)
	user.update_fov_angles()


/obj/item/clothing/mask/rogue/lordmask/naledi/sojourner
	name = "旅者面具"
	item_state = "naledimask"
	icon_state = "naledimask"
	desc = "一副黄金面具，因灯灵腐化所带来的长期痛苦而扭曲变形；但只要其上的纳莱迪咒印仍在，佩戴者也会同样存续。两侧以手工贴合的甲片加固，用以弹开来袭打击。</br>'……典型的旅者总带着毫无预警便会突然消失的刻板印象，他们也始终在追求让自己的学识更加多元。有人会为了学习本地女巫净化颠茄萃取物的配方而来到此地，并在社区里耗费多年试图掌握它；也有人会与当地正教教团并肩作战，斩杀一位莱克领主以换取其藏书档案，却又在第二天悄然无踪……'"
	max_integrity = ARMOR_INT_MASK_IRON + 50
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE|HIDESNOUT
	sellprice = 0

/obj/item/clothing/mask/rogue/lordmask/zizite
	name = "宿命面容"
	item_state = "zizomask"
	icon_state = "zizomask"
	desc = "为了前行，不惜一切代价。"
	alternate_worn_layer = HOOD_LAYER
	max_integrity = ARMOR_INT_MASK_IRON + 50
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE|HIDESNOUT
	sellprice = 0

/obj/item/clothing/mask/rogue/exoticsilkmask
	name = "异域丝绸面纱"
	icon_state = "exoticsilkmask"
	flags_inv = HIDEFACE|HIDEFACIALHAIR
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	sewrepair = TRUE
	toggle_icon_state = FALSE
	nudist_approved = TRUE
	salvage_result = /obj/item/natural/silk
	salvage_amount = 2
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/blindfold
	name = "蒙眼布"
	desc = "一条系在眼前、用来遮蔽视线的布条。"
	icon_state = "blindfold"
	item_state = "blindfold"
	body_parts_covered = EYES
	sewrepair = TRUE
	tint = 3
	nudist_approved = TRUE
	mob_overlay_icon = 'icons/mob/clothing/eyes.dmi'
	icon = 'icons/obj/clothing/glasses.dmi'

/obj/item/clothing/mask/rogue/blindfold/fake
	desc = "一条系在眼前的布条，但过于透薄，挡不住视线。"
	tint = 0

/obj/item/clothing/mask/rogue/duelmask
	name = "决斗者面具"
	desc = "一副供蒙面决斗者佩戴的黑布面具，虽然不给任何防护，却不知怎地既遮住了你的眼睛，也遮住了你的身份……"
	icon_state = "duelmask"
	flags_inv = HIDEFACE
	body_parts_covered = EYES
	slot_flags = ITEM_SLOT_MASK
	color = COLOR_ALMOST_BLACK
	detail_tag = "_detail"
	detail_color = COLOR_SILVER
	sewrepair = TRUE
	nudist_approved = TRUE

/obj/item/clothing/mask/rogue/horsey
	name = "头部遮眼具"
	desc = "让佩戴者专注于前方。由加固皮革制成。"
	icon_state = "hblinders"
	item_state = "hblinders"
	body_parts_covered = HEAD
	sewrepair = TRUE

//gemcarved masks from Vanderlin

/obj/item/clothing/mask/rogue/facemask/carved
	name = "雕刻面具"
	icon_state = "ancientmask"
	desc = "你本不该看到这个。"
	max_integrity = ARMOR_INT_MASK_STONE
	blocksound = PLATEHIT
	break_sound = 'sound/foley/breaksound.ogg'
	drop_sound = 'sound/foley/dropsound/armor_drop.ogg'
	armor = ARMOR_PLATE
	flags_inv = HIDEFACE
	body_parts_covered = FACE
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	anvilrepair = /datum/skill/craft/armorsmithing //Maybe these shouldn't be repairable, someone else can do that if they want.
	clothing_flags = CANT_SLEEP_IN
	sellprice = 70
	smeltresult = null
	salvage_result = null

/obj/item/clothing/mask/rogue/facemask/carved/jademask
	name = "玉面具"
	icon_state = "mask_jade"
	desc = "一副既能遮蔽又能保护面部的玉面具。"
	sellprice = 70

/obj/item/clothing/mask/rogue/facemask/carved/turqmask
	name = "天青石面具"
	icon_state = "mask_turq"
	desc = "一副既能遮蔽又能保护面部的天青石面具。"
	sellprice = 95

/obj/item/clothing/mask/rogue/facemask/carved/rosemask
	name = "玫瑰石面具"
	icon_state = "mask_rose"
	desc = "一副既能遮蔽又能保护面部的玫瑰石面具。"
	sellprice = 35

/obj/item/clothing/mask/rogue/facemask/carved/shellmask
	name = "贝壳面具"
	icon_state = "mask_shell"
	desc = "一副既能遮蔽又能保护面部的贝壳面具。"
	sellprice = 30

/obj/item/clothing/mask/rogue/facemask/carved/coralmask
	name = "心石面具"
	icon_state = "mask_coral"
	desc = "一副既能遮蔽又能保护面部的心石面具。"
	sellprice = 80

/obj/item/clothing/mask/rogue/facemask/carved/ambermask
	name = "琥珀面具"
	icon_state = "mask_amber"
	desc = "一副既能遮蔽又能保护面部的琥珀面具。"
	sellprice = 70

/obj/item/clothing/mask/rogue/facemask/carved/onyxamask
	name = "缟玛瑙面具"
	icon_state = "mask_onyxa"
	desc = "一副既能遮蔽又能保护面部的缟玛瑙面具。"
	sellprice = 50

/obj/item/clothing/mask/rogue/facemask/carved/opalmask
	name = "欧泊面具"
	icon_state = "mask_opal"
	desc = "一副既能遮蔽又能保护面部的欧泊面具。"
	sellprice = 100

/obj/item/clothing/mask/rogue/xylixmask
	name = "丑角面具"
	item_state = "xylixmask"
	icon_state = "xylixmask"
	desc = "一副陶制面具，永远凝固着其所侍神明偏爱的欢快笑容。Alt+右键切换样式，Shift+右键切换吻部形态，Shift+中键切换身份隐藏。"
	max_integrity = ARMOR_INT_MASK_STONE
	armor = null
	resistance_flags = FIRE_PROOF
	flags_inv = HIDEFACE|HIDESNOUT
	body_parts_covered = FACE
	block2add = null
	slot_flags = ITEM_SLOT_MASK|ITEM_SLOT_HIP
	smeltresult = null
	anvilrepair = /datum/skill/craft/ceramics
	sewrepair = FALSE
	sellprice = 0
	var/hide_identity = TRUE
	var/next_honk = 0
	var/static/list/xylixmask_base_states = list("xylixmask", "xylixmask2", "xylixmask3", "xylixmask4", "xylixmask5", "xylixmask6")
	var/static/list/xylixmask_snout_states = list("xylixmask_snout", "xylixmask_snout2", "xylixmask_snout3", "xylixmask_snout4", "xylixmask_snout5", "xylixmask_snout6")
	var/static/list/xylixmask_special_states = list("xylixmask3", "xylixmask4", "xylixmask_snout3", "xylixmask_snout4")

/obj/item/clothing/mask/rogue/xylixmask/proc/is_special_state()
	return (icon_state in xylixmask_special_states)

/obj/item/clothing/mask/rogue/xylixmask/proc/update_identity_flags(mob/user)
	flags_inv = hide_identity ? (HIDEFACE|HIDESNOUT) : NONE
	block2add = hide_identity ? FOV_BEHIND : null
	if(ishuman(loc))
		var/mob/living/carbon/human/H = loc
		H.update_inv_wear_mask()
		H.update_fov_angles()
		H.update_vision_cone()

/obj/item/clothing/mask/rogue/xylixmask/proc/toggle_identity(mob/user)
	hide_identity = !hide_identity
	update_identity_flags(user)
	to_chat(user, span_notice("我用[src][hide_identity ? "隐藏" : "显露"]身份。"))
	return TRUE

/obj/item/clothing/mask/rogue/xylixmask/proc/apply_mask_style(style, mob/user)
	if(!style)
		return
	icon_state = style
	item_state = style
	update_icon()
	update_identity_flags(user)


/obj/item/clothing/mask/rogue/xylixmask/proc/open_style_menu(mob/user)
	var/list/states = xylixmask_base_states
	var/list/radial_choices = list()
	for(var/state in states)
		radial_choices[state] = icon(icon = 'icons/roguetown/clothing/masks.dmi', icon_state = state)

	var/choice = show_radial_menu(user, src, radial_choices, require_near = TRUE, tooltips = TRUE)
	if(!choice)
		return
	apply_mask_style(choice, user)

//pairs each style with its own snouted state via ShiftRMB, so the generic swap must not touch it
/obj/item/clothing/mask/rogue/xylixmask/is_snoutable()
	return FALSE

/obj/item/clothing/mask/rogue/xylixmask/AltRightClick(mob/user)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return
	open_style_menu(user)

/obj/item/clothing/mask/rogue/xylixmask/ShiftRightClick(mob/user)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return
	if(findtext(icon_state, "_snout"))
		var/snout_index = xylixmask_snout_states.Find(icon_state)
		if(!snout_index)
			return ..()
		var/base_state = xylixmask_base_states[snout_index]
		apply_mask_style(base_state, user)
		return
	var/base_index = xylixmask_base_states.Find(icon_state)
	if(!base_index)
		return ..()
	var/snout_state = xylixmask_snout_states[base_index]
	apply_mask_style(snout_state, user)
	return

/obj/item/clothing/mask/rogue/xylixmask/attack_right(mob/user)
	if(!is_special_state())
		return ..()
	if(world.time < next_honk)
		return
	next_honk = world.time + 1 SECONDS
	playsound(src, 'sound/misc/honkmask.ogg', 70, TRUE)
	to_chat(user, span_notice("面具的鼻子被捏了一下，发出吱吱的鸣响。"))
/obj/item/clothing/mask/rogue/xylixmask/dropped(mob/user)
	..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		hide_identity = initial(hide_identity)
		block2add = initial(block2add)
		H.update_fov_angles()
		H.update_vision_cone()
/obj/item/clothing/mask/rogue/xylixmask/MiddleClick(mob/user, params)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return
	var/list/modifiers = params2list(params)
	if(modifiers["shift"])
		if(toggle_identity(user))
			return
	return ..()

/obj/item/clothing/mask/rogue/xylixmask/examine(mob/user)
	. = ..()
	. += span_notice("按下 Alt+右键可打开样式环形菜单。")
	. += span_notice("按下 Shift+右键可切换所选样式的吻部版本。")
	. += span_notice("按下 Shift+中键可切换身份隐藏。")
	. += span_notice("使用丑角样式时：右键可以按响喇叭。")

// Duelist Goggles = New invention that protects your eyes against critical hits +  doesn't hide your identity

/obj/item/clothing/mask/rogue/spectacles/duelist
	name = "铁制决斗者护目镜"
	desc = "一副为击剑比试而制的硬质防护护目镜，能保护双眼且不遮挡面容。"
	icon_state = "iduelist"
	break_sound = "garrote_snap"
	blocksound = PLATEHIT
	max_integrity = ARMOR_INT_MASK_IRON_MAILLE
	body_parts_inherent = EYES//no peeling these
	armor = ARMOR_PLATE
	toggle_icon_state = TRUE
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ash
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/spectacles/duelist/steel
	name = "钢制决斗者护目镜"
	desc = "专为最激烈的交锋锻造的钢制决斗者护目镜，保护双眼的同时，无损尊严与身份。"
	icon_state = "sduelist"
	max_integrity = ARMOR_INT_MASK_STEEL_MAILLE

/obj/item/clothing/mask/rogue/spectacles/duelist/bronze
	name = "青铜制决斗者护目镜"
	desc = "青铜制决斗者护目镜，在不过度遮挡面容的同时提供适度的防护。每一次胜利都值得被见证。"
	icon_state = "bduelist"
	armor = ARMOR_BRONZE
	max_integrity = ARMOR_INT_MASK_BRONZE + 50//worse protection than iron goggles so it gets a slight buff

// PADDED MASKS, pretty much like the sack mask except is looking PRETTIER + has a state that's rolled down to show your identity.

/obj/item/clothing/mask/rogue/facemask/padded
	name = "软垫面罩"
	desc = "带有面部遮挡的软垫布面罩，挡臭味比挡伤害更有效。"
	icon_state = "gambesonmask"
	blocksound = SOFTHIT
	break_sound = 'sound/foley/cloth_rip.ogg'
	drop_sound = 'sound/foley/dropsound/cloth_drop.ogg'
	max_integrity = ARMOR_INT_MASK_CLOTH
	armor = ARMOR_PADDED
	sewrepair = TRUE
	salvage_result = /obj/item/natural/fibers
	salvage_amount = 1
	smeltresult = /obj/item/ash
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/facemask/padded/ComponentInitialize()
	return

/obj/item/clothing/mask/rogue/facemask/leather
	name = "软垫皮面罩"
	desc = "带有面部遮挡的软垫皮面罩，能阻挡臭味和部分伤害。"
	icon_state = "leathermask"
	blocksound = SOFTHIT
	break_sound = 'sound/foley/cloth_rip.ogg'
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	max_integrity = ARMOR_INT_MASK_LEATHER //slightly more durable than the padded mask
	armor = ARMOR_LEATHER
	sewrepair = TRUE
	salvage_result = /obj/item/natural/hide/cured
	salvage_amount = 1
	smeltresult = /obj/item/ash
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/facemask/leather/ComponentInitialize()
	return

//chainmaille masks = pretty much like a normal mask except is made to protect against cutting damage instead of blunt damage.

/obj/item/clothing/mask/rogue/facemask/maille
	name = "铁锁甲面罩"
	desc = "带衬垫的锁甲面罩，能抵挡部分伤害，也可以向下卷起以露出面容。"
	icon_state = "imaillemask"
	blocksound = CHAINHIT
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	max_integrity = ARMOR_INT_MASK_IRON_MAILLE
	armor = ARMOR_MAILLE
	toggle_icon_state = TRUE
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/mask/rogue/facemask/maille/ComponentInitialize()
	return

/obj/item/clothing/mask/rogue/facemask/steel/maille
	name = "钢锁甲面罩"
	desc = "带衬垫的锁甲面罩，能抵挡部分伤害，也可以向下卷起以露出面容。"
	icon_state = "smaillemask"
	blocksound = CHAINHIT
	drop_sound = 'sound/foley/dropsound/chain_drop.ogg'
	pickup_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	equip_sound = 'sound/foley/equip/equip_armor_chain.ogg'
	max_integrity = ARMOR_INT_MASK_STEEL_MAILLE //maille's get less defense but more durability than fullplate masks
	armor = ARMOR_MAILLE
	toggle_icon_state = TRUE
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/mask/rogue/facemask/steel/maille/ComponentInitialize()
	return

/obj/item/clothing/mask/rogue/facemask/steel/maille/fluted
	name = "钢制棱纹锁甲面罩"
	desc = "带衬垫的锁甲面罩，能抵挡部分伤害，也可以向下卷起以露出面容。棱纹设计有助于偏转打击并提升耐用性。"
	icon_state = "sflutedmask"
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/mask/rogue/facemask/maille/fluted
	name = "铁制棱纹锁甲面罩"
	desc = "带衬垫的锁甲面罩，能抵挡部分伤害，也可以向下卷起以露出面容。棱纹设计有助于偏转打击并提升耐用性。"
	icon_state = "iflutedmask"
	adjust_states = /datum/clothing_adjust_state/pulled_down	//Standard mask
	adjust_sound = 'sound/foley/equip/chain_equip.ogg'

/obj/item/clothing/mask/rogue/spectacles/fancy/dark
	name = "精致染色眼镜"
	desc = "异国制造的精巧薄镜片眼镜，工艺胜过大多数本地货品。这一款的镜片颜色更深。"
	icon_state = "glasses_dark"

/obj/item/clothing/mask/rogue/spectacles/monocle
	name = "银单片眼镜"
	desc = "一枚镶着银边的镜片，系在一条细链上。鉴价师很喜欢它，想装成鉴价师的人也一样。"
	icon_state = "monocle"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'
	max_integrity = 35
	sellprice = 3
	is_silver = TRUE
	toggle_icon_state = FALSE

/obj/item/clothing/mask/rogue/spectacles/monocle/examine(mob/user)
	. = ..()
	. += span_notice("右键点击可换到另一只眼睛上。")

/obj/item/clothing/mask/rogue/spectacles/monocle/attack_right(mob/user)
	..()
	swap_side()

/obj/item/clothing/mask/rogue/lordmask/naledi/lesser
	name = "纳莱迪符文面具"
	desc = "为恶魔而刻的符文与结界；黄金竟在违背常理的痛苦中锈蚀了。其中最醒目的是纳莱迪普赛圣十字形状的刻纹。轻型护甲能保护佩戴者的面部。"

/obj/item/clothing/mask/rogue/blindfold/psydon
	name = "受祝眼罩"
	desc = "你不会征服，你将忍耐。在痛苦中，你印证造物主的设计。"
	icon = 'modular_twilight_axis/icons/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_twilight_axis/icons/roguetown/clothing/onmob/masks.dmi'
	icon_state = "psyblindfold"
	item_state = "psyblindfold"
	tint = 1

/obj/item/clothing/mask/rogue/eyepatch/fake
	desc = "戴在右眼上的眼罩，留有几乎看不见的缝隙，让你还能看见些东西。"
	block2add = null
	icon = 'modular_twilight_axis/icons/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_twilight_axis/icons/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/eyepatch/left/fake
	desc = "戴在左眼上的眼罩，留有几乎看不见的缝隙，让你还能看见些东西。"
	block2add = null
	icon = 'modular_twilight_axis/icons/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_twilight_axis/icons/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/facemask/xylixmask
	name = "赛利克斯面具"
	desc = "陶瓷面具上永远定格着守护神喜爱的欢笑。虽不堪击打，其自鸣得意的表情却足以嘲弄敌人。"
	max_integrity = 50
	armor = null
	drop_sound = 'sound/foley/brickdrop.ogg'
	pickup_sound = 'sound/foley/brickdrop.ogg'
	icon = 'modular_twilight_axis/icons/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_twilight_axis/icons/roguetown/clothing/onmob/masks.dmi'
	icon_state = "xylixmask"
	item_state = "xylixmask"
	detail_tag = "_l"
	altdetail_tag = "_r"
	color = "#FFFFFF"
	detail_color = "#4756d8"
	altdetail_color = "#b8252c"
	anvilrepair = /datum/skill/craft/ceramics
	smeltresult = null

/obj/item/clothing/mask/rogue/facemask/xylixmask/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/clothing/mask/rogue/facemask/xylixmask/update_icon()
	cut_overlays()
	if(get_detail_tag())
		var/mutable_appearance/pic = mutable_appearance(icon, "[icon_state][detail_tag]")
		pic.appearance_flags = RESET_COLOR
		if(get_detail_color())
			pic.color = get_detail_color()
		add_overlay(pic)

	if(get_altdetail_tag())
		var/mutable_appearance/pic2 = mutable_appearance(icon, "[icon_state][altdetail_tag]")
		pic2.appearance_flags = RESET_COLOR
		if(get_altdetail_color())
			pic2.color = get_altdetail_color()
		add_overlay(pic2)

/obj/item/clothing/mask/rogue/faceveil
	name = "简朴面纱"
	desc = "极其朴素的遮面纱……戴上它，一阵风就足以暴露你的身份。"
	icon_state = "faceveil"
	flags_inv = HIDEFACE|HIDESNOUT
	toggle_icon_state = TRUE
	grid_width = 32
	grid_height = 32
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'
	adjust_states = /datum/clothing_adjust_state/pulled_down
	adjust_sound = 'sound/foley/equip/rummaging-03.ogg'

/obj/item/clothing/mask/rogue/physician/feld
	name = "外科医师面具"
	desc = "悲剧、平静与喜剧；大师的面容，历经庸医误治最悲惨、最突然的后果而淬炼。"
	icon_state = "pestramask"
	item_state = "pestramask"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/physician/phys
	name = "医师面具"
	desc = "塞满草药的鸟嘴面具，在骇人的工作中保护佩戴者的体液免受污染。"
	icon_state = "feldmask"
	item_state = "feldmask"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/shepherd/shadowmask/spymaster
	name = "执政之手的半面罩"
	icon_state = "handmask"
	desc = "光滑贴面的丝绸半面罩。"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/spectacles/sglasses
	name = "烟色缟玛瑙眼镜"
	desc = "死亡降临了你的小镇，治安官。现在，你可以选择视而不见，也可以帮我阻止它。"
	icon_state = "sglasses"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/spectacles/thin
	name = "薄镜片眼镜"
	icon_state = "glassesa"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/xylixmask/ceramic
	name = "陶瓷面具"
	item_state = "ceramicmask"
	icon_state = "ceramicmask"
	desc = "象牙白的陶瓷面具，朴素而空洞。没有笑容的笑话还算什么？曾经缤纷欢快的色彩，如今早已干涸。"
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/xylixmask/weathered
	name = "风化面具"
	item_state = "xylix_weathered"
	icon_state = "xylix_weathered"
	desc = "古老的陶瓷面容，饱经风霜，似是许多年前赛利克斯信徒捏制的款式。即便将其抛弃，仍觉得坚硬的陶土从未离开双手，仿佛它总能回到你的掌心。"

	max_integrity = 200
	icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/masks.dmi'
	mob_overlay_icon = 'modular_azurepeak/icons/clothing_port/roguetown/clothing/onmob/masks.dmi'

/obj/item/clothing/mask/rogue/nosechain
	name = "鼻链"
	desc = "一条时髦的鼻链，两端各有一枚圆环。"
	toggle_icon_state = FALSE
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
	resistance_flags = FIRE_PROOF
	nudist_approved = TRUE
	grid_width = 32
	grid_height = 32

/obj/item/clothing/mask/rogue/nosechain/examine(mob/user)
	. = ..()
	. += span_notice("右键点击可换到另一侧佩戴。")

/obj/item/clothing/mask/rogue/nosechain/attack_right(mob/user)
	..()
	swap_side()

/obj/item/clothing/mask/rogue/nosechain/gold
	name = "金鼻链"
	icon_state = "nosechain_g"
	item_state = "nosechain_g"
	sellprice = 60
	is_gold = TRUE

/obj/item/clothing/mask/rogue/nosechain/silver
	name = "银鼻链"
	icon_state = "nosechain_s"
	item_state = "nosechain_s"
	sellprice = 45
	is_silver = TRUE

/obj/item/clothing/mask/rogue/chainveil
	name = "链式面纱"
	flags_inv = HIDEFACE
	anvilrepair = /datum/skill/craft/armorsmithing
	sewrepair = FALSE
	resistance_flags = FIRE_PROOF
	grid_width = 32
	grid_height = 32

/obj/item/clothing/mask/rogue/chainveil/gold
	name = "金链面纱"
	desc = "一袭由金链串成的面纱。"
	icon_state = "veil_g"
	item_state = "veil_g"
	sellprice = 120
	smeltresult = /obj/item/ingot/gold
	is_gold = TRUE

/obj/item/clothing/mask/rogue/chainveil/silver
	name = "银链面纱"
	desc = "一袭由银链串成的面纱。"
	icon_state = "veil_s"
	item_state = "veil_s"
	sellprice = 90
	smeltresult = /obj/item/ingot/silver
	is_silver = TRUE
