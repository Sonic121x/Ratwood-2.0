//intent datums ฅ^•ﻌ•^ฅ

/datum/intent/mace/strike
	name = "打击"
	blade_class = BCLASS_BLUNT
	attack_verb = list("打击", "击打")
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	chargetime = 0
	penfactor = PEN_NONE
	damfactor = 1.1
	swingdelay = 0
	icon_state = "instrike"
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR

/datum/intent/mace/smash
	name = "猛砸"
	blade_class = BCLASS_SMASH
	attack_verb = list("猛砸")
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	penfactor = PEN_NONE
	damfactor = 1 // It now has CC effective
	chargedrain = 1 // Slight stamina drain on use
	chargetime = 5 // Half a second of charge for a bit of a warning.
	icon_state = "insmash"
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR
	desc = "一次强力蓄力打击，造成正常伤害的同时，还会根据你的力量把站立目标击退并拖慢。力量低于 10 时无效。减速与击退效果会随力量提升，最高按 14 力量计算（1 到 4 格）。对同一目标每 5 秒最多连续生效一次。倒地目标的击退距离减半。若未完全蓄力，则击退最多只有 1 格。"

/datum/intent/mace/smash/spec_on_apply_effect(mob/living/H, mob/living/user, params)
	var/chungus_khan_str = user.STASTR
	if(H.has_status_effect(/datum/status_effect/debuff/yeetcd))
		return // Recently knocked back, cannot be knocked back again yet
	if(chungus_khan_str < 10)
		return // Too weak to have any effect
	var/scaling = CLAMP((chungus_khan_str - 10), 1, 4)
	H.apply_status_effect(/datum/status_effect/debuff/yeetcd)
	H.Slowdown(scaling)
	// Copypasta from knockback proc cuz I don't want the math there
	var/knockback_tiles = scaling // 1 to 4 tiles based on strength
	if(H.resting)
		knockback_tiles = max(1, knockback_tiles / 2)
	if(user?.z121_melee_charge() < 100) // 自定义修改：对练角色蓄满后触发钝器效果。
		knockback_tiles = 1 // Minimal knockback on non-charged smash.
	var/turf/edge_target_turf = get_edge_target_turf(H, get_dir(user, H))
	if(istype(edge_target_turf))
		H.safe_throw_at(edge_target_turf, \
		knockback_tiles, \
		scaling, \
		user, \
		spin = FALSE, \
		force = H.move_force)
// Do not call handle_knockback like in knockback cuz that means it will hardstun

/datum/intent/mace/strike/goden
	reach = 2
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR_HEAVY

/datum/intent/mace/smash/goden
	reach = 2
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR_HEAVY

/datum/intent/mace/rangedthrust
	name = "刺击"
	blade_class = BCLASS_STAB
	attack_verb = list("突刺")
	animname = "stab"
	icon_state = "instab"
	reach = 2
	clickcd = CLICK_CD_CHARGED
	recovery = 30
	warnie = "mobwarning"
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_MEDIUM
	damfactor = 0.9
	item_d_type = "stab"
	effective_range = 2
	effective_range_type = EFF_RANGE_EXACT


/datum/intent/mace/rangedthrust/short
	reach = 1
	swingdelay = 8
	damfactor = 0.5

//blunt objs ฅ^•ﻌ•^ฅ

/obj/item/rogueweapon/mace
	force = 20
	force_wielded = 25
	possible_item_intents = list(/datum/intent/mace/strike)
	gripped_intents = list(/datum/intent/mace/strike, /datum/intent/mace/smash, /datum/intent/effect/daze)
	name = "钉头锤"
	desc = "能帮任何人快速入睡。"
	icon_state = "mace"
	icon = 'icons/roguetown/weapons/blunt32.dmi'
	item_state = "mace_greyscale"
	lefthand_file = 'icons/mob/inhands/weapons/melee_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/melee_righthand.dmi'
	sharpness = IS_BLUNT
	//dropshrink = 0.75
	wlength = WLENGTH_NORMAL
	w_class = WEIGHT_CLASS_BULKY
	slot_flags = ITEM_SLOT_HIP | ITEM_SLOT_BACK
	associated_skill = /datum/skill/combat/maces
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	parrysound = list('sound/combat/parry/parrygen.ogg')
	swingsound = BLUNTWOOSH_MED
	minstr = 7
	wdefense = 2
	wbalance = WBALANCE_HEAVY
	icon_angle_wielded = 50
	special = /datum/special_intent/ground_smash

/obj/item/rogueweapon/mace/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -11,"sy" = -8,"nx" = 12,"ny" = -8,"wx" = -5,"wy" = -8,"ex" = 6,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.7,"sx" = 5,"sy" = -4,"nx" = -5,"ny" = -4,"wx" = -5,"wy" = -3,"ex" = 7,"ey" = -4,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -45,"sturn" = 45,"wturn" = -45,"eturn" = 45,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.5,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/mace/bronze
	force = 23
	force_wielded = 29
	name = "青铜钉头锤"
	icon_state = "bronzemace"
	desc = "一根古老的长杖，顶端镶有嵌着钉粒的青铜球。钝器是人类最早专为杀戮同类而打造的工具；恰如其分的是，这便是紧随其后的第二种。"
	smeltresult = /obj/item/ingot/bronze
	max_integrity = 250

/obj/item/rogueweapon/mace/church
	force = 25
	force_wielded = 30
	name = "鸣钟锤"
	desc = "这把重锤是用来敲响教堂大钟的。"
	icon_state = "churchmace"
	wbalance = WBALANCE_HEAVY
	smeltresult = /obj/item/ingot/steel
	wdefense = 3

/obj/item/rogueweapon/mace/steel
	force = 25
	force_wielded = 32
	name = "钢钉头锤"
	desc = "这把钢制钉头锤客观上比铁制款更好。"
	icon_state = "smace"
	wbalance = WBALANCE_HEAVY
	smeltresult = /obj/item/ingot/steel
	wdefense = 3
	smelt_bar_num = 2

/obj/item/rogueweapon/mace/blacksteel
	force = 30
	force_wielded = 35
	max_integrity = 300
	name = "黑钢钉头锤"
	desc = "一柄华丽的黑钢钉头锤。握柄上系着深红丝绸，这是那个时代流行的样式。"
	icon_state = "bs_mace"
	smeltresult = /obj/item/ingot/blacksteel
	wdefense = 3
	smelt_bar_num = 2

/obj/item/rogueweapon/mace/steel/ancient
	name = "远古钉头锤"
	desc = "抛光吉尔青铜锻成的锤头，立于加固长柄之上。把愚昧者砸成碎肉，就像陶匠的器皿被狠狠摔在岩石上一样。"
	icon_state = "amace"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/mace/steel/ancient/decrepit
	name = "破旧钉头锤"
	desc = "残旧青铜锤头立于腐朽木柄之上。祂的牺牲淹没了旧西昂，也让人类在余波中失去了曾经创造的一切。当其他祈祷都落入无声之耳后，人类便打造了这尊献给新神的偶像：暴力。"
	force = 17
	force_wielded = 21
	max_integrity = 180
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null

/obj/item/rogueweapon/mace/steel/silver
	force = 30
	force_wielded = 35
	name = "白银钉头锤"
	desc = "一把由纯银锻成的沉重翼棱钉头锤。对领主而言，它是完美的权威象征，是宫廷中的装饰之物；但对圣武士而言，没有比它更适合把阿凡廷链甲砸成一堆恶臭碎片的武器了。"
	icon_state = "silvermace"
	wbalance = WBALANCE_HEAVY
	smeltresult = /obj/item/ingot/silver
	minstr = 10
	wdefense = 5
	smelt_bar_num = 2
	is_silver = TRUE

/obj/item/rogueweapon/mace/steel/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/mace/steel/silver/decorated
	name = "装饰钉头锤"
	desc = "一柄华丽的钉头锤，镶银并饰以金色纹章。在纳莱迪贵族之间，它的正式名称是“加达”； \
	这根沉重的权杖  会逼得任何人屈膝下跪；若非出于敬意，那便是因为被打碎了股骨。"
	icon_state = "gada"
	smeltresult = /obj/item/ingot/gold
	smelt_bar_num = 1
	sellprice = 150
	is_silver = TRUE

/obj/item/rogueweapon/mace/steel/silver/decorated/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 2,\
	)

// Holy See equipment

/obj/item/rogueweapon/mace/steel/holyseemace
	name = "圣座钉头锤"
	desc = "一柄受过祝圣的钉头锤，教廷的圣堂武士用它击退黑暗中的恶魔。\
			教廷中许多人不忍见人流血，一位古时的匠师因此蒙受神启，\
			造出了这柄神圣钝器。它远不如利刃那样容易见血，一旦挟着义愤挥下，\
			却连钢铁、异端与尸鬼都能一并砸碎。当邪恶叩响家门，握紧十神的恩赐，切记，\
			你挥锤是为了守护身后之人。"
	icon_state = "churchmace2"
	wdefense = 5
	is_silver = TRUE

/obj/item/rogueweapon/mace/steel/holyseemace/sunburst
	name = "日耀"
	desc = "一柄熠熠生辉的长柄钢制钉头锤。锤缘打磨得银光隐现，镶有灿金饰边，\
			厚重的锤头上伸出根根尖刺，刺尖闪耀着阿斯特拉塔的光芒。每当日渐壮大的魔物大军胆敢挑战女神，\
			教廷便将此锤交予战士，让它重重砸进敌阵，教那些怪物领受女神的怒火与审判。"
	icon = 'icons/roguetown/weapons/blunt32.dmi'
	icon_state = "astratamace"
	force_wielded = 35
	max_integrity = 250
	wdefense = 5
	is_silver = TRUE

/obj/item/rogueweapon/mace/gold
	name = "黄金钉头锤"
	desc = "一根以丝绸包裹的罗莎木制天赐权杖，顶端饰有象征王权的金色纹章。正如那些必定参与设计此物的肥腹贵族一样，它沉得令人难以承受。"
	icon_state = "goldmace"
	force = 35
	force_wielded = 40
	max_integrity = 50
	anvilrepair = null //Ceremonial. This should break comedically easily, but still have just enough toughness to work with a few strikes.
	minstr = 11
	smeltresult = /obj/item/ingot/gold
	unenchantable = TRUE

/obj/item/rogueweapon/mace/gold/king
	name = "皇家黄金钉头锤"
	desc = "一根以丝绸包裹的罗莎木制天赐权杖，顶端饰有象征王权的金色纹章，并镶有一颗多佩尔石。正如那些必定参与设计此物的肥腹贵族一样，它沉得令人难以承受。"
	icon_state = "goldmaceking"
	max_integrity = 75
	sellprice = 300

/obj/item/rogueweapon/mace/woodclub
	force = 15
	force_wielded = 18
	name = "木棍"
	desc = "一根由结实枯木削成的原始棍棒。"
	icon_state = "club1"
	//dropshrink = 0.75
	wbalance = WBALANCE_NORMAL
	wdefense = 1
	possible_item_intents = list(/datum/intent/mace/strike/wood)
	gripped_intents = list(/datum/intent/mace/strike/wood, /datum/intent/mace/smash/wood)
	smeltresult = /obj/item/ash
	anvilrepair = /datum/skill/craft/carpentry
	minstr = 7
	resistance_flags = FLAMMABLE

/obj/item/rogueweapon/mace/woodclub/New()
	..()
	icon_state = "club[rand(1,2)]"

/datum/intent/mace/strike/wood
	hitsound = list('sound/combat/hits/blunt/woodblunt (1).ogg', 'sound/combat/hits/blunt/woodblunt (2).ogg')
	penfactor = PEN_NONE

/datum/intent/mace/smash/wood
	hitsound = list('sound/combat/hits/blunt/woodblunt (1).ogg', 'sound/combat/hits/blunt/woodblunt (2).ogg')
	penfactor = PEN_NONE

/datum/intent/mace/smash/wood/ranged
	reach = 2

/obj/item/rogueweapon/mace/cudgel
	name = "警棍"
	desc = "一根短粗的小棍棒，常被卫兵、强盗和各类罪犯使用。想省钱把人打残时再合适不过。"
	force = 22
	icon_state = "cudgel"
	force_wielded = 25
	possible_item_intents = list(/datum/intent/mace/strike, /datum/intent/mace/strike/wallop)
	gripped_intents = list(/datum/intent/mace/strike, /datum/intent/mace/strike/wallop, /datum/intent/mace/smash, /datum/intent/effect/daze)
	smeltresult = /obj/item/ash
	wlength = WLENGTH_SHORT
	w_class = WEIGHT_CLASS_NORMAL
	wbalance = WBALANCE_HEAVY
	minstr = 7
	wdefense = 1
	resistance_flags = FLAMMABLE
	grid_width = 32
	grid_height = 96

// Non-lethal mace-striking (Made for cudgel specifically. Don't put this on everything. Yeah, I mean you.)
/datum/intent/mace/strike/wallop
	name = "重殴"
	blade_class = BCLASS_TWIST	//I know, it's weird, but this lets you dislocate limbs and works fine w/ -100 pen factor of blunt weapons.
	attack_verb = list("猛拍", "狠敲", "痛击")
	damfactor = 1.3		// High damage mod to give high chance of dislocation against unarmored targets.
	intent_intdamage_factor = 0.5	// Purposefully bad at damaging armor.
	icon_state = "inbash"	// Wallop is too long for a button; placeholder.

/obj/item/rogueweapon/mace/cudgel/shellrungu
	name = "贝壳棍"
	desc = "一根由蛤壳雕成的仪式用棍，不是为了战斗而造。它常用于海精灵与沿海精灵的各类仪式和庆典。"
	icon = 'icons/roguetown/gems/gem_shell.dmi'
	icon_state = "rungu_shell"

	max_integrity = 75
	sellprice = 35

/obj/item/rogueweapon/mace/cudgel/flanged/psy
	name = "普赛顿翼棱锤"
	desc = "祂的子民所持的祝圣银锤。弯曲的花梨木柄上刻着指槽，手指握上去便不愿再松开，\
	无论风雨与胜算如何。</br>「请不要等我……」</br>「我虽离去，我的魔法却永不消亡……」</br>「在潺潺溪水中听我的笑声……」\
	</br>「在诗人的吟唱中听我的歌……」</br>「在晨曦中感受我的温度……」</br>「在夜星中看见我的光……」\
	</br>「要知道，我的灵魂永远与你同在……」</br>「织进了我们一同珍爱的世界。」"
	force = 30
	minstr = 9
	wdefense = 5
	resistance_flags = FIRE_PROOF
	icon_state = "psyflangedmace"
	swingsound = BLUNTWOOSH_LARGE
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/mace/cudgel/flanged/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/cudgel/flanged/psy/preblessed/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/cudgel/flanged/psy/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -11,"sy" = -8,"nx" = 12,"ny" = -8,"wx" = -5,"wy" = -8,"ex" = 6,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.4,"sx" = -3,"sy" = -4,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 70,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 1,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/mace/cudgel/flanged/psy/old
	name = "耐战翼棱锤"
	desc = "一把历尽岁月的翼棱锤，散发着奇异的力量，遥远又短暂，却如此熟悉。</br>「请不要等我……」\
	</br>「我虽离去，我的魔法却永不消亡……」</br>「在潺潺溪水中听我的笑声……」</br>「在诗人的吟唱中听我的歌……」\
	</br>「在晨曦中感受我的温度……」</br>「在夜星中看见我的光……」</br>「要知道，我的灵魂永远与你同在……」\
	</br>「织进了我们一同珍爱的世界。」"
	force_wielded = 25
	wbalance = WBALANCE_NORMAL
	icon_state = "opsyflangedmace"
	smeltresult = /obj/item/ingot/iron

/obj/item/rogueweapon/mace/cudgel/flanged/psy/old/ComponentInitialize()
	return

/obj/item/rogueweapon/mace/cudgel/psy
	name = "普赛顿手锤"
	desc = "翼棱银锤的短柄型，重心经过调整，便于单手挥舞。这种副武器常从裁律骑士的腰带上神秘「消失」，再被某位告解官「找回」，从此就留在了后者手里。"
	possible_item_intents = list(/datum/intent/mace/strike, /datum/intent/mace/strike/wallop)
	gripped_intents = list(/datum/intent/mace/strike, /datum/intent/mace/strike/wallop, /datum/intent/mace/smash, /datum/intent/effect/daze)
	force = 25
	force_wielded = 30
	minstr = 7
	wdefense = 5
	wbalance = WBALANCE_SWIFT
	resistance_flags = FIRE_PROOF
	icon_state = "psycudgel"
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/mace/cudgel/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/cudgel/psy/preblessed/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/cudgel/psy/old
	name = "耐战手锤"
	desc = "一把短柄钉头锤，也是一件方便的催眠工具。它随着年月渐长而更难挥舞，但可靠性丝毫未减。"
	force = 20
	force_wielded = 25
	wbalance = WBALANCE_NORMAL
	icon_state = "opsycudgel"
	is_silver = FALSE
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/mace/cudgel/psy/old/ComponentInitialize()
	return

/obj/item/rogueweapon/mace/cudgel/copper
	name = "铜棒"
	desc = "一件极其粗陋的武器，专为更粗陋的混账准备。"
	force = 15
	icon_state = "cbludgeon"
	force_wielded = 20
	smeltresult = /obj/item/ingot/copper
	wdefense = 2

/obj/item/rogueweapon/mace/cudgel/justice
	name = "“正义”"
	desc = "元帅职权的象征。尽管设计上更偏礼仪用途，但拿来施以急需的正义也并非不行。"
	force = 30
	icon_state = "justice"
	force_wielded = 30
	gripped_intents = list(/datum/intent/mace/strike,/datum/intent/mace/smash)
	smeltresult = /obj/item/ingot/steel
	wlength = WLENGTH_SHORT
	w_class = WEIGHT_CLASS_NORMAL
	wbalance = WBALANCE_SWIFT
	resistance_flags = FIRE_PROOF
	minstr = 7
	wdefense = 5

/obj/item/rogueweapon/mace/cudgel/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -8,"sy" = -7,"nx" = 10,"ny" = -7,"wx" = -1,"wy" = -8,"ex" = 1,"ey" = -7,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 91,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.4,"sx" = -3,"sy" = -4,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 70,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 1,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/mace/wsword
	name = "木剑"
	desc = "这把木剑非常适合训练。"
	force = 5
	force_wielded = 8
	icon_state = "wsword"
	//dropshrink = 0.75
	possible_item_intents = list(/datum/intent/mace/strike/wood)
	gripped_intents = list(/datum/intent/mace/strike/wood, /datum/intent/mace/smash/wood)
	smeltresult = /obj/item/ash
	minstr = 7
	wdefense = 5
	wbalance = WBALANCE_NORMAL
	associated_skill = /datum/skill/combat/swords
	anvilrepair = /datum/skill/craft/carpentry
	resistance_flags = FLAMMABLE


/obj/item/rogueweapon/mace/wsword/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -11,"sy" = -8,"nx" = 12,"ny" = -8,"wx" = -5,"wy" = -8,"ex" = 6,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.7,"sx" = 5,"sy" = -4,"nx" = -5,"ny" = -4,"wx" = -5,"wy" = -3,"ex" = 7,"ey" = -4,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -45,"sturn" = 45,"wturn" = -45,"eturn" = 45,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.5,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)


/obj/item/rogueweapon/mace/goden
	force = 15
	force_wielded = 30
	possible_item_intents = list(/datum/intent/mace/strike)
	gripped_intents = list(/datum/intent/mace/strike/goden, /datum/intent/mace/smash/goden, /datum/intent/mace/rangedthrust, /datum/intent/effect/daze)
	name = "古登达格棒"
	desc = "早安。"
	icon_state = "goedendag"
	icon = 'icons/roguetown/weapons/64.dmi'
	slot_flags = null
	sharpness = IS_BLUNT
	//dropshrink = 0.75
	wlength = WLENGTH_LONG
	w_class = WEIGHT_CLASS_BULKY
	associated_skill = /datum/skill/combat/maces
	smeltresult = /obj/item/ash
	swingsound = BLUNTWOOSH_MED
	minstr = 10
	wdefense = 3
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	gripsprite = TRUE

/obj/item/rogueweapon/mace/goden/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/mace/goden/steel
	name = "巨型钉头锤"
	desc = "早安，阁下。"
	icon_state = "polemace"
	force = 15
	force_wielded = 35
	smeltresult = /obj/item/ingot/steel
	smelt_bar_num = 2
	wdefense_wbonus = 5

/obj/item/rogueweapon/mace/goden/steel/ancient
	name = "远古巨型钉头锤"
	desc = "一柄以抛光吉尔青铜锻成的扭曲卢塞恩锤。你以为这一切究竟是为了什么？这些毁灭、这些战争、这些牺牲，都是为了让人类迎来真正的飞升。"
	icon_state = "ancient_supermace"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/mace/goden/steel/ancient/decrepit
	name = "破旧巨型钉头锤"
	desc = "晚安，阁下。"
	force = 12
	force_wielded = 22
	max_integrity = 180
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null

/obj/item/rogueweapon/mace/goden/deepduke
	name = "深海公爵手杖"
	desc = "一根由海玻璃与坚固却奇异的金属制成的手杖，在其误入歧途的主人死后已不再蕴含力量。如今它更像一件砸人的工具，而非法术媒介。"
	icon = 'icons/roguetown/mob/monster/pufferboss.dmi'
	icon_state = "pufferprod"
	force = 15
	force_wielded = 35
	minstr = 11
	max_integrity = 900
	smeltresult = /obj/item/ingot/steelholy
	smelt_bar_num = 2

/obj/item/rogueweapon/mace/goden/kanabo
	name = "铁包棒"
	desc = "一根包有钢箍的木棍，既为击碎敌人的血肉，也为摧垮敌人的意志。它在风格更为雅致的风郡诸兵器中，算得上相当异类。"
	icon_state = "kanabo"
	gripped_intents = list(/datum/intent/mace/strike/goden, /datum/intent/mace/smash/goden, /datum/intent/stab, /datum/intent/effect/daze)
	max_integrity = 225 // it's strong wood, but it's still wood.

/obj/item/rogueweapon/mace/goden/psy
	name = "普赛顿巨型钉头锤"
	desc = "一把华丽钉头锤，表面覆有礼仪用途的银层。就连不洁之物也无法免疫它带来的头晕目眩。"
	icon_state = "psymace"
	force = 15
	force_wielded = 35
	minstr = 12
	smelt_bar_num = 2
	wdefense_wbonus = 5
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/mace/goden/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/goden/psy/preblessed/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 50,\
		added_def = 1,\
	)

/obj/item/rogueweapon/mace/goden/psy/old
	name = "耐战钉头锤"
	desc = "一把华丽钉头锤，它的银层因疏于保养而失去光泽。即便失去了祂的圣佑，它的分量依旧坚挺。"
	icon_state = "psymace"
	force = 15
	force_wielded = 30
	minstr = 10
	wdefense = 3
	is_silver = FALSE
	smeltresult = /obj/item/ingot/steel
	color = COLOR_FLOORTILE_GRAY

/obj/item/rogueweapon/mace/goden/psy/old/ComponentInitialize()
	return

/obj/item/rogueweapon/mace/spiked
	icon_state = "spiked_club"

/obj/item/rogueweapon/mace/steel/morningstar
	icon_state = "morningstar"

/obj/item/rogueweapon/mace/warhammer
	force = 20
	possible_item_intents = list(/datum/intent/mace/strike, /datum/intent/mace/smash, /datum/intent/mace/warhammer/pick)
	gripped_intents = null
	name = "战锤"
	desc = "专为砸穿护甲与头骨而生。"
	icon_state = "iwarhammer"
	wbalance = WBALANCE_HEAVY
	smeltresult = /obj/item/ingot/iron
	wdefense = 3

/obj/item/rogueweapon/mace/warhammer/bronze
	force = 22
	name = "青铜战棍"
	desc = "战锤的祖型，由一段沉重的原木削成，并钉满青铜。精灵自然守卫手持它，既为敬奉先祖，也用它劈开那些毫无思虑与节制地糟蹋登多尔恩赐之人；远远掷出时，它会化作一柄劈裂一切的投掷斧。"
	icon_state = "bronzeclub"
	wbalance = WBALANCE_HEAVY
	throwforce = 30
	embedding = list("embedded_pain_multiplier" = 4, "embed_chance" = 50, "embedded_fall_chance" = 20)//hilarious
	smeltresult = /obj/item/ingot/bronze
	wdefense = 3
	max_integrity = 180

/obj/item/rogueweapon/mace/warhammer/bronze/decorated
	name = "装饰青铜战棍"
	desc = "鲜花、丝绸与黄金缠绕着这根雕琢并布满尖刺的原木；这是一尊备受敬奉的图腾，其根源可追溯至西昂陨落之前的岁月。神话中记载，古代精灵与人类都曾挥舞这样的青铜重棍，对抗大魔君肆虐的军团。"
	icon_state = "bronzeclubdec"
	smeltresult = /obj/item/ingot/gold
	wdefense = 5
	max_integrity = 250

/obj/item/rogueweapon/mace/warhammer/steel
	force = 25
	possible_item_intents = list(/datum/intent/mace/strike, /datum/intent/mace/smash, /datum/intent/mace/warhammer/pick, /datum/intent/mace/warhammer/stab)
	name = "钢战锤"
	desc = "一把上好的钢制战锤，和骑士头盔碰在一起时会发出令人满意的声响。"
	icon_state = "swarhammer"
	smeltresult = /obj/item/ingot/steel
	wdefense = 4

/obj/item/rogueweapon/mace/warhammer/getonmobprop(tag)
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -9,"sy" = -8,"nx" = 9,"ny" = -7,"wx" = -7,"wy" = -8,"ex" = 3,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 3,"sy" = -7,"nx" = -6,"ny" = -3,"wx" = 3,"wy" = -4,"ex" = 4,"ey" = -3,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -44,"sturn" = 45,"wturn" = 47,"eturn" = 33,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.4,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)
	return ..()

/obj/item/rogueweapon/mace/warhammer/steel/ancient
	name = "远古战锤"
	desc = "一颗抛光吉尔青铜打造的带刺锤头，安置在加固长柄之上。这是一件来自更文明年代的优雅武器，那时人类彼此和睦共处，“不死者”也不过是噩梦中的妄想。"
	icon_state = "awarhammer"
	smeltresult = /obj/item/ingot/aaslag

/obj/item/rogueweapon/mace/warhammer/steel/ancient/decrepit
	name = "破旧战锤"
	desc = "一颗残旧青铜带刺锤头，安置在细长柄杆之上。看着这样一件骑士兵器被弃置于腐朽与荒废之中，比任何精准一击都更令人心痛。"
	force = 17
	max_integrity = 180
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null

/obj/item/rogueweapon/mace/warhammer/blacksteel
	name = "黑钢战锤"
	desc = "一柄华丽的黑钢战锤。装饰华美，光彩夺目，而且——最重要的是——致命；是十六世纪骑士理想的副手武器。"
	icon_state = "bs_hammer"
	force = 30
	minstr = 10
	max_integrity = 350
	smeltresult = /obj/item/ingot/blacksteel
	possible_item_intents = list(/datum/intent/mace/strike, /datum/intent/mace/smash, /datum/intent/mace/warhammer/pick, /datum/intent/mace/warhammer/stab)
	special = /datum/special_intent/ground_smash


/obj/item/rogueweapon/mace/warhammer/steel/silver
	name = "白银战锤"
	desc = "一柄由纯银锻成的沉重战锤。它遵循奥塔万的「卢塞恩锤」式样，缩短并重新配重，以适应单手使用。外观华美，使命正当。"
	icon_state = "silverhammer"
	force = 30
	force_wielded = 30
	minstr = 10
	wdefense = 5
	smeltresult = /obj/item/ingot/silver
	smelt_bar_num = 2
	is_silver = TRUE

/obj/item/rogueweapon/mace/warhammer/steel/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 50,\
		added_def = 2,\
	)


/datum/intent/mace/warhammer/stab
	name = "刺击"
	icon_state = "instab"
	blade_class = BCLASS_STAB
	attack_verb = list("突刺", "刺击")
	animname = "stab"
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	no_early_release = TRUE
	penfactor = PEN_LIGHT
	damfactor = 0.8
	item_d_type = "stab"

/datum/intent/mace/warhammer/pick
	name = "啄击"
	icon_state = "inpick"
	blade_class = BCLASS_PICK
	attack_verb = list("啄刺", "贯穿")
	animname = "stab"
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	misscost = 1
	swingdelay = 15
	clickcd = 15
	penfactor = PEN_BSTEEL
	damfactor = 0.9
	item_d_type = "stab"

//Mauls. Woe. Most characters will not be able to engage with this, beyond hobbling.
//Why? The unique strength lockout. The minimum strength is not a suggestion.
/obj/item/rogueweapon/mace/maul
	force = 12//Don't one-hand this.
	force_wielded = 32//-3 compared to grand mace(steel goden). Better intents.
	possible_item_intents = list(/datum/intent/mace/strike)
	gripped_intents = list(/datum/intent/maul, /datum/intent/mace/smash/crush, /datum/intent/mace/sweep, /datum/intent/effect/hobble)
	name = "大槌"
	desc = "谁会需要这么大的家伙？它看起来更像是拿来拆墙，而不是拆人的。"
	icon_state = "sledge"
	icon = 'icons/roguetown/weapons/blunt64.dmi'
	wlength = WLENGTH_LONG
	swingsound = BLUNTWOOSH_HUGE
	slot_flags = null//No.
	smelt_bar_num = 2
	minstr = 14
	wdefense = 4
	wdefense_wbonus = 2//6
	demolition_mod = 1.25//Oh, yes...
	pixel_y = -16
	pixel_x = -16
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	dropshrink = 1
	bigboy = TRUE
	gripsprite = TRUE
	minstr_req = TRUE//You MUST have the required strength. No exceptions.
	max_integrity = 300

/obj/item/rogueweapon/mace/maul/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 3,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)

/obj/item/rogueweapon/mace/maul/grand
	name = "巨槌"
	desc = "光是拿这东西轻轻一敲，恐怕都足以把人的脊骨砸裂。 \
	  不过，只有疯子才会扛着这么沉的家伙到处跑。"
	icon_state = "cross"
	force_wielded = 36//+1 compared to grand mace.
	gripped_intents = list(/datum/intent/maul, /datum/intent/mace/smash/crush, /datum/intent/mace/sweep, /datum/intent/effect/hobble)
	smeltresult = /obj/item/ingot/steel
	minstr = 15
	wdefense_wbonus = 5
	smelt_bar_num = 3
	max_integrity = 350

//Malumite maul. Intended for Templars.
/obj/item/rogueweapon/mace/maul/grand/malum
	name = "卡尔格伦德巨槌"
	desc = "承袭矮人碎岩巨锤的遗泽而铸，这柄大槌因圣钢与神圣符文而拥有惊人威能。   \
	对臂力不足或信仰不坚者来说它沉重难驭，但它的猛击足以同时粉碎岩石与头骨。"
	gripped_intents = list(/datum/intent/mace/smash/crush/demolish, /datum/intent/mace/strike/reach, /datum/intent/mace/sweep, /datum/intent/effect/hobble)
	icon_state = "malumhammer"
	is_silver = TRUE
	minstr = 8//Handled by the unique interaction below. Inverted to start, since they spawn with it, and funny stuff can happen.
	dropshrink = 1
	max_integrity = 600

/obj/item/rogueweapon/mace/maul/grand/malum/pickup(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_FORGEBLESSED))
		src.minstr = 8//-10, if you have the ability to use this.
	else
		src.minstr = 18
	..()

//This thing is warded. For fluff. And because it's COOL, we give them silver blessings.
//+1 DEF from it, too. For a total of 10 defence when wielded.
/obj/item/rogueweapon/mace/maul/grand/malum/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_TENNITE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 0,\
		added_def = 1,\
	)

//Dwarvish mauls. Unobtanium outside of Grudgebearer. Do not change that.
/obj/item/rogueweapon/mace/maul/steel
	name = "矮人大槌"
	desc = "一把沉重得夸张的超大铁锤。持有者并不是在虚张声势，因为这柄大槌自会替 \
	他开口。  这一把的重心调校得相当出色，让臂力较弱的人也能勉强驾驭。"
	icon_state = "dwarfhammer"
	smeltresult = /obj/item/ingot/steel
	minstr = 11//+2STR from Grudgebearer Soldier. Should cover this.
	wdefense_wbonus = 3//7
	smelt_bar_num = 3//You'll break my heart.
	max_integrity = 340

/obj/item/rogueweapon/mace/maul/spiked
	name = "带刺大槌"
	desc = "通体覆满尖刺，这正是矮人工匠钟爱的兵器模样。  这一 \
	把的重心调校得相当出色，让臂力较弱的人也能勉强驾驭。"
	icon_state = "spiky"
	gripped_intents = list(/datum/intent/maul/spiked, /datum/intent/mace/smash/crush, /datum/intent/mace/shatter, /datum/intent/effect/hobble)
	wdefense_wbonus = 3//7
	minstr = 10//+1STR from Grudgebearer Smith. It should be fine.
	smelt_bar_num = 3//Please don't...
	max_integrity = 320

/obj/item/rogueweapon/mace/maul/grand/ravox
	name = "决斗终结者"
	desc = "这柄巨锤的锤头上铭刻着拉沃克斯的决斗戒律。"
	icon_state = "ravoxhammer"
	gripped_intents = list(/datum/intent/mace/smash/crush/demolish, /datum/intent/mace/strike/reach, /datum/intent/mace/sweep, /datum/intent/effect/hobble)
	max_integrity = 600

/obj/item/rogueweapon/mace/maul/grand/ravox/pickup(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_SHARPER_BLADES))
		src.minstr = 8//-10, if you have the ability to use this.
	else
		src.minstr = 18
	..()

/obj/item/rogueweapon/mace/maul/grand/ravox/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_TENNITE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 0,\
		added_def = 3,\
	)

//Psydonite reliquary maul. Intended for FUCKING SHIT UP.
/obj/item/rogueweapon/mace/maul/grand/psy
	name = "梅莉桑德"
	gripped_intents = list(/datum/intent/mace/smash/crush/demolish, /datum/intent/mace/strike/reach, /datum/intent/mace/sweep, /datum/intent/effect/hobble)
	desc = "这柄有着爱称的符文巨锤仿照矮人的碎岩锤打造。异端躲在墙后，信徒便用它来讲道，一锤下去，连最顽冥的人也能听得分明。挨实这样一下，再有活力的异端也能好好「歇歇」；运气好的话，还能直接到祂面前告解。"
	icon_state = "psyhammer"
	smeltresult = /obj/item/ingot/silverblessed
	minstr = 10
	wdefense_wbonus = 8
	dropshrink = 1
	is_silver = TRUE
	max_integrity = 600 // need a lil more cause destroying walls takes a bit of this

/obj/item/rogueweapon/mace/maul/grand/psy/pickup(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_PSYDONITE))
		src.minstr = 10//-4, if you have the ability to use this.
	else
		src.minstr = 14
	..()

/obj/item/rogueweapon/mace/maul/grand/psy/ComponentInitialize()
	AddComponent(\
	/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN\
	)

/obj/item/rogueweapon/mace/maul/grand/psy/preblessed
	wdefense = 5
	max_integrity = 650

/obj/item/rogueweapon/mace/maul/grand/psy/preblessed/ComponentInitialize()
		AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN\
	)

/obj/item/rogueweapon/mace/attack_turf(turf/T, mob/living/user, multiplier)
	. = ..()
	if(. && istype(user?.used_intent, /datum/intent/mace/smash/crush/demolish))
		demolish_turf(T, user)

/obj/item/rogueweapon/mace/attack_obj(obj/O, mob/living/user)
	. = ..()
	if(. && istype(user?.used_intent, /datum/intent/mace/smash/crush/demolish))
		demolish_obj(O, user)

/obj/item/rogueweapon/mace/proc/demolish_turf(turf/T, mob/living/user)
	if(QDELETED(T))
		return FALSE

	if(isnull(T.max_integrity))
		return FALSE

	if(T.max_integrity > 3000)
		to_chat(user, "太硬了，敲不动！")
		return FALSE

	var/bonus_damage = round(T.max_integrity * 0.15)

	T.take_damage(bonus_damage, BRUTE, d_type, 1)
	to_chat(user, span_warning("你一锤将[T]砸得凹陷下去！（+[bonus_damage]）"))
	return TRUE

/obj/item/rogueweapon/mace/proc/demolish_obj(obj/O, mob/living/user)
	if(QDELETED(O))
		return FALSE

	if(isnull(O.max_integrity))
		return FALSE

	if(O.max_integrity > 3000)
		to_chat(user, "太硬了，敲不动！")
		return FALSE

	var/bonus_damage = round(O.max_integrity * 0.15)

	O.take_damage(bonus_damage, BRUTE, d_type, 1)
	to_chat(user, span_warning("你一锤将[O]砸得凹陷下去！（+[bonus_damage]）"))
	return TRUE

/datum/intent/mace/strike/reach
	name = "重击"
	damfactor = 1.25
	reach = 2

/datum/intent/mace/smash/crush
	name = "碾压"
	attack_verb = list("碾碎")
	icon_state = "incrush"
	damfactor = 1.75
	demolition_mod = 1.25 //Deals 83 DMG when swung from the strongest Maul (at a base of 34 DMG) with XIV STR. For comparison, a Steel Flail (which can be one-handed and swung faster) deals 63 DMG under the same parameters.
	chargedrain = 1.8 //Note that the Maul series is hardlocked to characters that have abnormally high STR, and is otherwise physically unwieldable.
	chargetime = 10
	desc = "以巨力击退目标并使其减速。击退距离随力量提升，从 10 点时的 1 格增至 15 点时的 5 格。</br>蓄力会持续消耗体力。</br>力量低于 10 时无法击退或减速。</br>对同一目标每 5 秒只能触发一次。</br>目标倒地时击退距离减半。</br>未蓄满力时最多击退 1 格。"

/datum/intent/mace/shatter
	name = "击碎"
	desc = "瞄准薄弱处挥出一击，拆毁构筑物尤其有效。"
	icon_state = "incrush"
	blade_class = BCLASS_SMASH
	attack_verb = list("砸毁", "碾碎", "击破")
	animname = "strike"
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	item_d_type = "blunt"
	penfactor = PEN_NONE
	demolition_mod = 3
	clickcd = CLICK_CD_HEAVY
	swingdelay = 10

/datum/intent/mace/smash/crush/demolish
	name = "摧毁"
	attack_verb = list("砸毁", "碾碎", "击破")
	icon_state = "incrush"
	desc = "这记重击能震退活物，并对构筑物造成巨大破坏。击退距离随力量提升，从 10 点时的 1 格增至 15 点时的 5 格。</br>蓄力会持续消耗体力。</br>力量低于 10 时无法击退或减速。</br>对同一目标每 5 秒只能触发一次。</br>目标倒地时击退距离减半。</br>未蓄满力时最多击退 1 格。</br>击中构筑物时，每击至少削去其最大耐久的 15%。"
	demolition_mod = 3.5

/datum/intent/mace/sweep
	name = "横扫击"
	icon_state = "insweep"
	blade_class = BCLASS_BLUNT
	attack_verb = list("横扫", "横砸")
	animname = "strike"
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	penfactor = PEN_NONE
	chargetime = 0
	damfactor = 1.2
	clickcd = CLICK_CD_GLACIAL
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR_HEAVY
	cleave = /datum/cleave_pattern/frontal_arc
	desc = "一记沉重的横扫，会砸穿两侧与身前的目标。"

//Intents for the mauls.
/datum/intent/effect/hobble
	name = "绊足打击"
	icon_state = "incrack"//Temp. Just so it's easy to differentiate.
	attack_verb = list("致跛打击")
	animname = "strike"
	hitsound = list('sound/combat/hits/blunt/shovel_hit3.ogg')
	swingdelay = 6
	damfactor = 0.8
	penfactor = PEN_NONE
	clickcd = CLICK_CD_HEAVY
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR_HEAVY
	intent_effect = /datum/status_effect/debuff/hobbled
	target_parts = list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)//Intentionally leaving out feet. If you know, you know.

/datum/intent/maul
	name = "打击"
	blade_class = BCLASS_BLUNT
	attack_verb = list("打击", "锤击", "痛击")
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')
	chargetime = 0
	swingdelay = 0
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR_HEAVY
	penfactor = PEN_NONE
	clickcd = CLICK_CD_HEAVY//Take a guess.
	icon_state = "instrike"
	item_d_type = "blunt"

/datum/intent/maul/spiked
	name = "贯穿重击"
	attack_verb = list("撕裂", "锤击", "痛击")
	blade_class = BCLASS_PIERCE//TEAR CHUNKS OFF OF THEM. THROW IT ACROSS THE ROOM.
	hitsound = list('sound/combat/hits/bladed/genthrust (1).ogg', 'sound/combat/hits/bladed/genthrust (2).ogg')
	icon_state = "intear"
