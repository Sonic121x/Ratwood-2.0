
/obj/item/roguestatue
	icon = 'icons/roguetown/items/valuable.dmi'
	name = "雕像"
	icon_state = ""
	w_class = WEIGHT_CLASS_NORMAL
	experimental_inhand = FALSE
	smeltresult = null
	grid_width = 32
	grid_height = 64

/obj/item/roguestatue/gold
	name = "黄金雕像"
	desc = "一尊由沉重而闪亮的黄金制成的雕像！"
	icon_state = "gstatue1"
	smeltresult = /obj/item/ingot/gold
	sellprice = 120

/obj/item/roguestatue/gold/Initialize(mapload)
	. = ..()
	icon_state = "gstatue[pick(1,2)]"

/obj/item/roguestatue/gold/loot
	name = "黄金小雕像"
	desc = "一尊由沉重而闪亮的黄金制成的雕像！"
	icon_state = "lstatue1"
	sellprice = 45

/obj/item/roguestatue/gold/loot/Initialize(mapload)
	. = ..()
	sellprice = rand(45,150)
	icon_state = "lstatue[pick(1,2,3,4)]"

/obj/item/roguestatue/silver
	name = "白银雕像"
	desc = "一尊由纯净闪耀的白银制成的雕像！"
	icon_state = "sstatue1"
	smeltresult = /obj/item/ingot/silver
	sellprice = 90

/obj/item/roguestatue/silver/Initialize(mapload)
	. = ..()
	icon_state = "sstatue[pick(1,2)]"

/obj/item/roguestatue/steel
	name = "钢制雕像"
	desc = "一尊由坚韧钢材铸成的坚固雕像。"
	icon_state = "ststatue1"
	smeltresult = /obj/item/ingot/steel
	sellprice = 40

/obj/item/roguestatue/steel/Initialize(mapload)
	. = ..()
	icon_state = "ststatue[pick(1,2)]"

/obj/item/roguestatue/decrepit
	name = "衰朽雕像"
	desc = "一尊锻造青铜制成的雕像，用以纪念某位古老的勇士。"
	icon_state = "astatue1"
	smeltresult = /obj/item/ingot/aaslag
	sellprice = 77
	color = "#bb9696"

/obj/item/roguestatue/decrepit/Initialize(mapload)
	. = ..()
	icon_state = "astatue[pick(1,2)]"

/obj/item/roguestatue/iron
	name = "铁制雕像"
	desc = "一尊由铸铁打造的雕像！"
	icon_state = "istatue1"
	smeltresult = /obj/item/ingot/iron
	sellprice = 20

/obj/item/roguestatue/iron/Initialize(mapload)
	. = ..()
	icon_state = "istatue[pick(1,2)]"

/obj/item/roguestatue/blacksteel
	name = "黑钢雕像"
	desc = "一尊由闪亮而坚韧的黑钢铸成的深色雕像。"
	icon_state = "bsstatue1"
	smeltresult = /obj/item/ingot/blacksteel
	sellprice = 160

/obj/item/roguestatue/blacksteel/Initialize(mapload)
	. = ..()
	icon_state = "bsstatue[pick(1,2)]"
/obj/item/roguestatue/bronze
	name = "青铜雕像"
	desc = "一尊打磨得锃亮的青铜雕像，仍可见风霜留下的痕迹。"
	icon_state = "bstatue1"
	smeltresult = /obj/item/ingot/bronze
	sellprice = 20

/obj/item/roguestatue/ornament
	name = "摆件"
	icon = 'icons/roguetown/items/precious_objects.dmi'

/obj/item/roguestatue/ornament/gold
	smeltresult = /obj/item/ingot/gold
	sellprice = 120
	is_gold = TRUE

/obj/item/roguestatue/ornament/gold/volf
	name = "黄金沃尔夫头像"
	desc = "一尊用黄金铸成的沃尔夫头像。"
	icon_state = "volf_gold"
	dropshrink = 0.7
	sellprice = 240

/obj/item/roguestatue/ornament/gold/urn
	name = "黄金瓮"
	desc = "一只用作摆设的大金瓮。"
	icon_state = "urn_gold"
	sellprice = 240

/obj/item/roguestatue/ornament/gold/vasefancy
	name = "华美金花瓶"
	desc = "一只用作摆设的大金花瓶。好生华丽！"
	icon_state = "fancyvase_gold"
	sellprice = 240

/obj/item/roguestatue/ornament/gold/vase
	name = "金花瓶"
	desc = "一只用作摆设的大金花瓶。"
	icon_state = "vase_gold"

/obj/item/roguestatue/ornament/gold/bust
	name = "黄金半身像"
	desc = "一尊用黄金铸成的半身像。"
	icon_state = "bust_gold"

/obj/item/roguestatue/ornament/gold/obelisk
	name = "黄金方尖碑"
	desc = "一座用黄金铸成的方尖碑。"
	icon_state = "obelisk_gold"

/obj/item/roguestatue/ornament/gold/totem
	name = "黄金图腾"
	desc = "一尊用黄金铸成的精灵图腾。"
	icon_state = "elven_gold"

/obj/item/roguestatue/ornament/gold/tablet
	name = "黄金铭板"
	desc = "一块用黄金制成的铭板。"
	icon_state = "tablet_gold"

/obj/item/roguestatue/ornament/gold/finger
	name = "黄金手雕像"
	desc = "一只黄金铸就的人手，正竖着中指。这是赛利克斯信徒惯用的嘲弄手势。这么件冒犯人的玩意儿也值不了几个钱。"
	icon_state = "finger_gold"
	sellprice = 1

/obj/item/roguestatue/ornament/gold/comb
	name = "金梳"
	desc = "一把梳头再好用不过的金梳。没头发也能梳。"
	icon_state = "comb_gold"
	smeltresult = null
	sellprice = 60

/obj/item/roguestatue/ornament/gold/figurine
	name = "黄金人偶"
	desc = "一尊用黄金铸成的小人偶。大人喜欢拿它当摆设，孩子喜欢拿它当玩具。"
	icon_state = "figurine_gold"
	smeltresult = null
	sellprice = 60

/obj/item/roguestatue/ornament/gold/cameo
	name = "黄金浮雕像"
	desc = "一枚黄金浮雕，上面刻着……谁来着？你觉得像谁就是谁吧。"
	icon_state = "cameo_gold"
	smeltresult = null
	sellprice = 60

/obj/item/roguestatue/ornament/gold/fish
	name = "黄金鱼形摆件"
	desc = "一尾用黄金铸成的小鱼。"
	icon_state = "fish_gold"
	smeltresult = null
	sellprice = 60

/obj/item/roguestatue/ornament/silver
	smeltresult = /obj/item/ingot/silver
	sellprice = 90
	is_silver = TRUE

/obj/item/roguestatue/ornament/silver/volf
	name = "白银沃尔夫头像"
	desc = "一尊用白银铸成的沃尔夫头像。"
	icon_state = "volf_silv"
	dropshrink = 0.7
	sellprice = 180

/obj/item/roguestatue/ornament/silver/urn
	name = "白银瓮"
	desc = "一只用作摆设的大银瓮。"
	icon_state = "urn_silv"
	sellprice = 180

/obj/item/roguestatue/ornament/silver/vasefancy
	name = "华美银花瓶"
	desc = "一只用作摆设的大银花瓶。好生华丽！"
	icon_state = "fancyvase_silv"
	sellprice = 180

/obj/item/roguestatue/ornament/silver/vase
	name = "银花瓶"
	desc = "一只用作摆设的大银花瓶。"
	icon_state = "vase_silv"

/obj/item/roguestatue/ornament/silver/bust
	name = "白银半身像"
	desc = "一尊用白银铸成的半身像。"
	icon_state = "bust_silv"

/obj/item/roguestatue/ornament/silver/obelisk
	name = "白银方尖碑"
	desc = "一座用白银铸成的方尖碑。"
	icon_state = "obelisk_silv"

/obj/item/roguestatue/ornament/silver/totem
	name = "白银图腾"
	desc = "一尊用白银铸成的精灵图腾。"
	icon_state = "elven_silv"

/obj/item/roguestatue/ornament/silver/tablet
	name = "白银铭板"
	desc = "一块用白银制成的铭板。"
	icon_state = "tablet_silv"

/obj/item/roguestatue/ornament/silver/finger
	name = "白银手雕像"
	desc = "一只白银铸就的人手，正竖着中指。这是赛利克斯信徒惯用的嘲弄手势。这么件冒犯人的玩意儿也值不了几个钱。"
	icon_state = "finger_silv"
	sellprice = 1

/obj/item/roguestatue/ornament/silver/comb
	name = "银梳"
	desc = "一把梳头再好用不过的银梳。没头发也能梳。"
	icon_state = "comb_silv"
	smeltresult = null
	sellprice = 45

/obj/item/roguestatue/ornament/silver/figurine
	name = "白银人偶"
	desc = "一尊用白银铸成的小人偶。大人喜欢拿它当摆设，孩子喜欢拿它当玩具。"
	icon_state = "figurine_silv"
	smeltresult = null
	sellprice = 45

/obj/item/roguestatue/ornament/silver/cameo
	name = "白银浮雕像"
	desc = "一枚白银浮雕，上面刻着……谁来着？你觉得像谁就是谁吧。"
	icon_state = "cameo_silv"
	smeltresult = null
	sellprice = 45

/obj/item/roguestatue/ornament/silver/fish
	name = "白银鱼形摆件"
	desc = "一尾用白银铸成的小鱼。"
	icon_state = "fish_silv"
	smeltresult = null
	sellprice = 45

/obj/item/roguestatue/ornament/bronze
	smeltresult = /obj/item/ingot/bronze
	sellprice = 20

/obj/item/roguestatue/ornament/bronze/volf
	name = "青铜沃尔夫头像"
	desc = "一尊用青铜铸成的沃尔夫头像。"
	icon_state = "volf_bronze"
	dropshrink = 0.7
	sellprice = 40

/obj/item/roguestatue/ornament/bronze/urn
	name = "青铜瓮"
	desc = "一只用作摆设的大青铜瓮。"
	icon_state = "urn_bronze"
	sellprice = 40

/obj/item/roguestatue/ornament/bronze/vasefancy
	name = "华美青铜花瓶"
	desc = "一只用作摆设的大青铜花瓶。好生华丽！"
	icon_state = "fancyvase_bronze"
	sellprice = 40

/obj/item/roguestatue/ornament/bronze/vase
	name = "青铜花瓶"
	desc = "一只用作摆设的大青铜花瓶。"
	icon_state = "vase_bronze"

/obj/item/roguestatue/ornament/bronze/bust
	name = "青铜半身像"
	desc = "一尊用青铜铸成的半身像。"
	icon_state = "bust_bronze"

/obj/item/roguestatue/ornament/bronze/obelisk
	name = "青铜方尖碑"
	desc = "一座用青铜铸成的方尖碑。"
	icon_state = "obelisk_bronze"

/obj/item/roguestatue/ornament/bronze/totem
	name = "青铜图腾"
	desc = "一尊用青铜铸成的精灵图腾。"
	icon_state = "elven_bronze"

/obj/item/roguestatue/ornament/bronze/tablet
	name = "青铜铭板"
	desc = "一块用青铜制成的铭板。"
	icon_state = "tablet_bronze"

/obj/item/roguestatue/ornament/bronze/comb
	name = "青铜梳"
	desc = "一把梳头再好用不过的青铜梳。没头发也能梳。"
	icon_state = "comb_bronze"
	smeltresult = null
	sellprice = 10

/obj/item/roguestatue/ornament/bronze/figurine
	name = "青铜人偶"
	desc = "一尊用青铜铸成的小人偶。大人喜欢拿它当摆设，孩子喜欢拿它当玩具。"
	icon_state = "figurine_bronze"
	smeltresult = null
	sellprice = 10

/obj/item/roguestatue/ornament/bronze/cameo
	name = "青铜浮雕像"
	desc = "一枚青铜浮雕，上面刻着……谁来着？你觉得像谁就是谁吧。"
	icon_state = "cameo_bronze"
	smeltresult = null
	sellprice = 10

/obj/item/roguestatue/ornament/bronze/fish
	name = "青铜鱼形摆件"
	desc = "一尾用青铜铸成的小鱼。"
	icon_state = "fish_bronze"
	smeltresult = null
	sellprice = 10
//000000000000000000000000000--

/obj/item/var/polished = FALSE
/obj/item/var/polish_bonus = 0
/obj/item/var/pottery_quality = 0
/obj/item/var/creator_skill = 0
/obj/item/var/pottery_fragile = FALSE
/obj/item/var/pottery_baked_at = 0
/obj/item/var/pottery_shatter_chance = 100
/obj/item/var/glazed = FALSE
/obj/item/var/glaze_suffix = "glazed"
/obj/item/var/glaze_bonus_pct = 0
/// Randomised bonus price for glazing.
/obj/item/var/glaze_bonus_flat = 0

/obj/item/examine(mob/user)
	. = ..()
	switch(polished)
		if(1)
			. += span_info("上面还残留着一些抛光剂。")
		if(2, 3)
			. += span_info("它已经被彻底刷拭过了。")
		if(4)
			. += span_green("它已被细致地抛光过。")
	if(shoddy_repair)
		. += span_warning("这件物品只是被临时修补过，仍需由合格工匠彻底修复。")

/obj/item/get_mechanics_examine(mob/user)
	. = ..()
	if(glaze_bonus_pct > 0)
		if(glazed)
			. += span_info("已在染缸中上釉 - 价值提高了 [glaze_bonus_pct]%。")
		else
			. += span_info("可在染缸中上釉，使价值提高 [glaze_bonus_pct]%。")
	if(glazed && glaze_bonus_flat > 0)
		. += span_info("已上釉 - 价值提高了 [glaze_bonus_flat] 玛门币。")
	else if(!glazed && icon && icon_exists(icon, "[icon_state]_glazed"))
		. += span_info("可用染色刷上釉来提高价值。")

/obj/item/get_real_price()
	. = ..()
	if(glazed && glaze_bonus_pct > 0)
		. = max(1, round(. * (1 + glaze_bonus_pct / 100)))
	if(glazed && glaze_bonus_flat > 0)
		. += glaze_bonus_flat

/obj/item/polishing_cream
	icon = 'icons/roguetown/items/misc.dmi'
	name = "抛光膏"
	desc = "一种纯银配制的抛光膏，专为让上等金属焕发光泽而制。"
	icon_state = "cream"
	w_class = WEIGHT_CLASS_SMALL
	dropshrink = 0.8
	var/uses = 12
	grid_width = 32
	grid_height = 32

/obj/item/polishing_cream/examine(mob/user)
	. = ..()
	. += span_info("还剩 [uses] 次使用次数。")

/obj/item/polishing_cream/attack_obj(obj/O, mob/living/user)
	if(!isitem(O) || !uses)
		return ..()
	var/obj/item/thing = O
	if(!thing.anvilrepair)
		return ..()
	if((HAS_TRAIT(user, TRAIT_SQUIRE_REPAIR) || HAS_TRAIT(user, TRAIT_SELF_SUSTENANCE) || user.get_skill_level(thing.anvilrepair)) && (!thing.polished || (thing.polished == 4 && !thing.polish_bonus)) && obj_integrity <= max_integrity)//split polish 4 and polish_bonus so we can polish masterworks
		to_chat(user, span_info("我开始往[thing]上涂抹抛光膏……"))
		if(do_after(user, 50 - user.STASPD*2, target = O))
			thing.polished = 1
			uses--
			thing.remove_atom_colour(FIXED_COLOUR_PRIORITY)
			thing.add_atom_colour("#635e65", FIXED_COLOUR_PRIORITY)
			thing.RegisterSignal(thing, COMSIG_COMPONENT_CLEAN_ACT, PROC_REF(remove_polish))
			if(uses <= 8)
				smeltresult = null
				icon_state = "low_cream"
			if(!uses)
				icon_state = "empty_cream"

/obj/item/armor_brush
	icon = 'icons/roguetown/items/misc.dmi'
	name = "细刷"
	desc = "一把用来彻底刷洗甲胄的刷子，以最上等的鲁平毛制成。"
	icon_state = "brush_0"
	w_class = WEIGHT_CLASS_SMALL
	smeltresult = null
	dropshrink = 0.6
	grid_width = 32
	grid_height = 64
	var/roughness = 0 // 0  for a fine brush, 1 for a coarse brush

/obj/item/armor_brush/examine()
	. = ..()
	. += span_info("要给武器或护甲抛光，你必须具备侍从级知识，或懂得如何修理该物品。步骤如下：")
	. += span_info("I. 先将抛光膏涂在物品上。")
	. += span_info("II. 用粗糙一面（使用物品可翻面）先进行粗刷。")
	. += span_info("III. 再用细面轻轻抛光物品。")
	. += span_info("IV. 最后在装水的木桶中清洗物品完成抛光。")
	. += span_info("完全抛光的物品会略微更强，也可能更耐用。")

/obj/item/armor_brush/attack_self(mob/user)
	roughness = 1 - roughness
	if(roughness)
		to_chat(user, span_info("我把刷子翻到了粗糙的一面。"))
		name = "粗刷"
	else
		to_chat(user, span_info("我把刷子翻到了细致的一面。"))
		name = "细刷"
	icon_state = "brush_[roughness]"

/obj/item/armor_brush/attack_obj(obj/O, mob/living/user)
	if(!isitem(O))
		return ..()
	var/obj/item/thing = O
	if(thing.polished == 1 && roughness)
		if((HAS_TRAIT(user, TRAIT_SQUIRE_REPAIR) || HAS_TRAIT(user, TRAIT_SELF_SUSTENANCE) || user.get_skill_level(thing.anvilrepair)))
			to_chat(user, span_info("我开始粗略地刷开[thing]上的抛光膏……"))
			playsound(loc,"sound/foley/scrubbing[pick(1,2)].ogg", 100, TRUE)
			if(do_after(user, 50 - user.STASTR*1.5, target = O))
				thing.polished = 2
				thing.remove_atom_colour(FIXED_COLOUR_PRIORITY)
				thing.add_atom_colour("#9e9e9e", FIXED_COLOUR_PRIORITY)

	else if(thing.polished == 2 && !roughness)
		if((HAS_TRAIT(user, TRAIT_SQUIRE_REPAIR) || HAS_TRAIT(user, TRAIT_SELF_SUSTENANCE) || user.get_skill_level(thing.anvilrepair)))
			to_chat(user, span_info("我开始轻柔地打磨[thing]的边缘……"))
			playsound(loc,"sound/foley/scrubbing[pick(1,2)].ogg", 100, TRUE)
			if(do_after(user, 50 - user.STASTR*1.5, target = O))
				thing.polished = 3
				thing.remove_atom_colour(FIXED_COLOUR_PRIORITY)
				thing.add_atom_colour("#cccccc", FIXED_COLOUR_PRIORITY)

/obj/item/proc/lose_polish()//called when item's break, if said item is polished, it proceeds.
	if(!polished)
		return

	if(polished == 4 && polish_bonus)//require both so we dont remove force from a masterwork item that has polished == 4 but not a polish bonus
		force -= 2
		force_wielded -= 3
		max_integrity -= polish_bonus
		obj_integrity = min(obj_integrity, max_integrity)
		update_force_dynamic()
	else if(polished >= 1 && polished <= 3)//remove partially polished stages if we break the item and its, for some reason, only halfway polished
		UnregisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT)

	polished = 0
	polish_bonus = 0
	remove_atom_colour(FIXED_COLOUR_PRIORITY)
	var/datum/component/silverbless/silver_blessing = GetComponent(/datum/component/silverbless)
	var/datum/component/psyblessed/psy_blessing = GetComponent(/datum/component/psyblessed)
//dont delete glint from blessed silver since it's inate unlike masterwork and polish cream
	if(!silver_blessing?.is_blessed && !psy_blessing?.is_blessed)
		var/datum/component/glint = GetComponent(/datum/component/metal_glint)
		qdel(glint)

//below adds polish buff but is called remove_polish because it lowers the amount of polishing cream uses. name sucks and i hate it but it is what it is. proc/lose_polish() is what actually removes the polish buffs and glint.
/obj/item/proc/remove_polish(datum/source, strength) // kill polska
	if(polished == 3 && obj_integrity >= max_integrity)
		polished = 4
		remove_atom_colour(FIXED_COLOUR_PRIORITY)
		add_atom_colour("#ffffff", FIXED_COLOUR_PRIORITY)
		polish_bonus = ceil(max_integrity * 0.10)
		max_integrity += polish_bonus
		obj_integrity += polish_bonus
		force += 2
		force_wielded += 3
		update_force_dynamic()
		AddComponent(/datum/component/metal_glint)
		UnregisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT)

	else if(polished < 4)
		polished = 0
		polish_bonus = 0
		remove_atom_colour(FIXED_COLOUR_PRIORITY)
		UnregisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT)

/obj/effect/temp_visual/armor_glint
	name = "闪光"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "glint"
	alpha = 200
	duration = 13
	plane = -1

/obj/effect/temp_visual/armor_glint/Initialize(mapload, extra_rand = 1)
	. = ..()
	pixel_x = extra_rand * rand(-5,5)
	pixel_y = extra_rand * rand(-5,5)
	animate(src, alpha = 0, time = duration)

/datum/component/metal_glint/Initialize()
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE
	RegisterSignal(parent, list(COMSIG_QDELETING), PROC_REF(stop_process))
	START_PROCESSING(SSobj, src)

/datum/component/metal_glint/process()
	var/atom/current_parent = parent
	if(istype(current_parent.loc, /turf))
		if(prob(25))
			new /obj/effect/temp_visual/armor_glint(current_parent.loc)
		if(prob(15))
			new /obj/effect/temp_visual/armor_glint(current_parent.loc, 2)
		if(prob(5))
			new /obj/effect/temp_visual/armor_glint(current_parent.loc, 3)
	else if(istype(current_parent.loc, /mob/living) && istype(current_parent, /obj/item/clothing/suit/roguetown/armor))
		var/mob/M = current_parent.loc
		var/turf/T = get_turf(M)
		if(prob(8))
			new /obj/effect/temp_visual/armor_glint(T)
		if(prob(4))
			new /obj/effect/temp_visual/armor_glint(T, 2)
		if(prob(2))
			new /obj/effect/temp_visual/armor_glint(T, 3)

/datum/component/metal_glint/proc/stop_process()
	STOP_PROCESSING(SSobj, src)
