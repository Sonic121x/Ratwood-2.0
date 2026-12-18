/datum/action/cooldown/spell/z121/self/illusory_attire
	name = "虚假服饰"
	desc = "选一件衣饰，在空手中织出它的幻象。仿品可以穿戴和转赠，能一直留存，却毫无防御，一碰坏就会消散。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "illusory_attire"
	point_cost = 1
	spell_tier = 1
	associated_skill = /datum/skill/magic/arcane
	primary_resource_cost = 1
	charge_time = 0
	cooldown_time = 5 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN
	invocations = list("化虚为实")
	invocation_type = INVOCATION_WHISPER
	spell_color = GLOW_COLOR_ARCANE
	glow_intensity = GLOW_INTENSITY_LOW
	var/obj/item/selected_style

/proc/z121_can_imitate_attire(style)
	return ispath(style, /obj/item) && !ispath(style, /obj/item/clothing/cloak/cape/z121_arcane)

/datum/action/cooldown/spell/z121/self/illusory_attire/proc/style_group(obj/item/style)
	if(ispath(style, /obj/item/undies))
		return "内衣"
	if(ispath(style, /obj/item/legwears))
		return "袜类"
	var/slots = initial(style.slot_flags)
	if(!slots)
		return
	if(ispath(style, /obj/item/clothing/cloak))
		return "披风"
	if(ispath(style, /obj/item/clothing/neck))
		return "颈饰"
	if(ispath(style, /obj/item/clothing/mask) || ispath(style, /obj/item/clothing/glasses))
		return "面饰"
	if(slots & ITEM_SLOT_HEAD)
		return "头饰"
	if(slots & ITEM_SLOT_RING)
		return "戒指"
	if(slots & ITEM_SLOT_WRISTS)
		return "腕饰"
	if(slots & ITEM_SLOT_GLOVES)
		return "手套"
	if(slots & ITEM_SLOT_SHOES)
		return "鞋靴"
	if(slots & ITEM_SLOT_ARMOR)
		return "护甲"
	if(slots & ITEM_SLOT_SHIRT)
		return "上衣"
	if(slots & ITEM_SLOT_PANTS)
		return "下装"
	if(slots & ITEM_SLOT_CLOAK)
		return "披风"
	if(slots & ITEM_SLOT_MASK)
		return "面饰"
	if(slots & ITEM_SLOT_NECK)
		return "颈饰"
	if(slots & ITEM_SLOT_BELT)
		return "腰带"

/datum/action/cooldown/spell/z121/self/illusory_attire/proc/get_catalog()
	var/static/list/catalog
	if(catalog)
		return catalog
	catalog = list()
	var/list/counts = list()
	for(var/root in list(/obj/item/clothing, /obj/item/storage/belt/rogue/leather, /obj/item/flowercrown, /obj/item/lockpick/goldpin, /obj/item/undies, /obj/item/legwears))
		for(var/obj/item/style as anything in typesof(root))
			if(!z121_can_imitate_attire(style) || is_abstract(style) || (initial(style.item_flags) & ABSTRACT) || !initial(style.name) || !initial(style.icon_state))
				continue
			var/group = style_group(style)
			if(!group || !icon_exists(initial(style.icon), initial(style.icon_state)))
				continue
			if(!catalog[group])
				catalog[group] = list()
				counts[group] = list()
			var/list/styles = catalog[group]
			var/label = initial(style.name)
			if(initial(style.color))
				label += " · [initial(style.color)]"
			styles[avoid_assoc_duplicate_keys(label, counts[group])] = style
	return catalog

/datum/action/cooldown/spell/z121/self/illusory_attire/proc/free_hand(mob/living/carbon/human/caster)
	if(caster.has_active_hand() && !caster.get_active_held_item())
		return caster.active_hand_index
	for(var/index in caster.get_empty_held_indexes())
		if(caster.has_hand_for_held_index(index))
			return index
	to_chat(caster, span_warning("我得先腾出一只手来接住衣物。"))
	return 0

/datum/action/cooldown/spell/z121/self/illusory_attire/before_cast(atom/cast_on)
	. = ..()
	selected_style = null
	var/mob/living/carbon/human/caster = owner
	if((. & SPELL_CANCEL_CAST) || !istype(caster) || caster != cast_on || !free_hand(caster))
		return . | SPELL_CANCEL_CAST
	var/list/catalog = get_catalog()
	var/group = tgui_input_list(caster, "想织哪一类衣饰？", name, catalog)
	if(QDELETED(src) || QDELETED(caster) || owner != caster || isnull(group) || !catalog[group])
		return . | SPELL_CANCEL_CAST
	var/list/styles = catalog[group]
	var/label = tgui_input_list(caster, "挑选一件要仿制的款式。", "[name] · [group]", styles)
	if(QDELETED(src) || QDELETED(caster) || isnull(label) || !styles[label] || !z121_check(TRUE, caster) || !free_hand(caster))
		return . | SPELL_CANCEL_CAST
	selected_style = styles[label]

/datum/action/cooldown/spell/z121/self/illusory_attire/z121_apply(atom/cast_on)
	var/mob/living/carbon/human/caster = owner
	var/obj/item/style = selected_style
	selected_style = null
	if(!istype(caster) || caster != cast_on || !z121_can_imitate_attire(style))
		return FALSE
	var/hand = free_hand(caster)
	if(!hand)
		return FALSE
	var/replica_type = /obj/item/clothing/z121_attire/accessory
	var/slots = initial(style.slot_flags)
	if(ispath(style, /obj/item/undies))
		replica_type = /obj/item/undies/z121_attire
	else if(ispath(style, /obj/item/legwears))
		replica_type = /obj/item/legwears/z121_attire
	else if(slots & ITEM_SLOT_MASK)
		replica_type = /obj/item/clothing/mask/z121_attire
	else if(slots & ITEM_SLOT_NECK)
		replica_type = /obj/item/clothing/neck/z121_attire
	else if(ispath(style, /obj/item/clothing/cloak))
		replica_type = /obj/item/clothing/z121_attire/cloak
	else if(slots & ITEM_SLOT_ARMOR)
		replica_type = /obj/item/clothing/z121_attire/armor
	else if(slots & ITEM_SLOT_SHIRT)
		replica_type = /obj/item/clothing/z121_attire/shirt
	var/obj/item/garment = new replica_type(null)
	garment.AddComponent(/datum/component/conjured_item/illusory_attire, style)
	if(!caster.put_in_hand(garment, hand))
		qdel(garment)
		return FALSE
	caster.visible_message(span_notice("[garment]在[caster]的掌心织成。"), span_notice("[garment]在我的掌心织成。"))
	return TRUE

// 衣、甲、斗篷使用同级的不同类型，令原有叠穿检查能够区分各层。
// 内衣与袜子也需要各自的实体类型，以兼容人体的独立槽位和脱衣入口。
#define Z121_ATTIRE_SHELL(path) \
path { \
	name = "虚假服饰"; \
	icon_state = ""; \
	experimental_inhand = FALSE; \
	max_integrity = 1; \
	integrity_failure = 0; \
	obj_flags = CAN_BE_HIT; \
}; \
path/get_real_price() { return 0; } \
path/equipped(mob/user, slot, initial = FALSE) { . = ..(); z121_restore_attire_sprite(); } \
path/dropped(mob/user, silent = FALSE) { . = ..(); z121_restore_attire_sprite(); } \
path/obj_break(damage_flag) { return z121_unravel_attire(); } \
path/obj_destruction(damage_flag) { return z121_unravel_attire(); } \
path/acid_act(acidpwr, acid_volume) { return z121_attire_acid(acidpwr, acid_volume); }

Z121_ATTIRE_SHELL(/obj/item/clothing/z121_attire)
Z121_ATTIRE_SHELL(/obj/item/clothing/mask/z121_attire)
Z121_ATTIRE_SHELL(/obj/item/clothing/neck/z121_attire)
Z121_ATTIRE_SHELL(/obj/item/undies/z121_attire)
Z121_ATTIRE_SHELL(/obj/item/legwears/z121_attire)
#undef Z121_ATTIRE_SHELL

/obj/item/clothing/z121_attire/shirt
/obj/item/clothing/z121_attire/armor
/obj/item/clothing/z121_attire/cloak
/obj/item/clothing/z121_attire/accessory

// 通用衣物的中键可卷起或撕下袖子，并恢复护甲覆盖或产出布料。
/obj/item/clothing/z121_attire/MiddleClick(mob/user, params)
	return

/obj/item/clothing/mask/z121_attire/MiddleClick(mob/user, params)
	return

/obj/item/clothing/neck/z121_attire/MiddleClick(mob/user, params)
	return

// 普通衣物的 attack 可以化为蛾人食物或替人灭火，仿品只供穿戴。
/obj/item/clothing/z121_attire/attack(mob/living/target, mob/living/user, def_zone)
	return FALSE

/obj/item/clothing/mask/z121_attire/attack(mob/living/target, mob/living/user, def_zone)
	return FALSE

/obj/item/clothing/neck/z121_attire/attack(mob/living/target, mob/living/user, def_zone)
	return FALSE

// 穿脱信号先于父类的图标重置。等父类处理结束，再按这件仿品自己的款式恢复外观。
/obj/item/proc/z121_restore_attire_sprite()
	if(QDELETED(src))
		return
	var/datum/component/conjured_item/illusory_attire/illusion = GetComponent(/datum/component/conjured_item/illusory_attire)
	illusion?.restore_sprite(src)

/obj/item/proc/z121_unravel_attire()
	if(!QDELETED(src))
		obj_destroyed = TRUE
		visible_message(span_notice("[src]的丝线断开，消散在空中。"))
		qdel(src)
	return TRUE

// 人体溅酸按槽位选一件衣物代受伤害，忽略护甲数值。让酸穿透仿品后
// 重新结算该部位，保留内层真衣物原有的处理。
/obj/item/proc/z121_attire_acid(acidpwr, acid_volume)
	if(acidpwr <= 0 || acid_volume <= 0)
		return FALSE
	var/mob/living/carbon/human/user = loc
	var/zone
	if(istype(user))
		if(src == user.head || src == user.wear_mask || src == user.wear_neck || src == user.glasses)
			zone = BODY_ZONE_HEAD
		else if(src == user.wear_armor || src == user.wear_pants)
			zone = BODY_ZONE_CHEST
		else if(src == user.gloves)
			zone = BODY_ZONE_L_ARM
		else if(src == user.shoes)
			zone = BODY_ZONE_L_LEG
	z121_unravel_attire()
	if(zone)
		user.acid_act(acidpwr, acid_volume, zone)
	return TRUE

/datum/component/conjured_item/illusory_attire
	var/obj/item/style_type
	var/mob/living/carbon/human/wearer
	var/covered_parts
	var/watched_limbs
	var/worn_coverage
	var/precise_hit
	var/last_hit_time
	var/list/limb_damage

/datum/component/conjured_item/illusory_attire/Initialize(obj/item/style)
	if(!isitem(parent) || !z121_can_imitate_attire(style))
		return COMPONENT_INCOMPATIBLE
	. = ..(null, TRUE, null, null, TRUE)
	style_type = style
	var/obj/item/item = parent
	item.name = "虚假[initial(style.name)]"
	item.desc = "魔力织成的衣饰，只有一根幻丝将它维系成形。"
	item.color = initial(style.color)
	item.mob_overlay_icon = initial(style.mob_overlay_icon)
	item.alternate_worn_layer = initial(style.alternate_worn_layer)
	item.worn_sprite_sex = initial(style.worn_sprite_sex)
	item.worn_x_dimension = initial(style.worn_x_dimension)
	item.worn_y_dimension = initial(style.worn_y_dimension)
	item.lefthand_file = initial(style.lefthand_file)
	item.righthand_file = initial(style.righthand_file)
	item.experimental_inhand = initial(style.experimental_inhand)
	if(!item.experimental_inhand)
		// 一些款式只有物品图和穿戴图，拿在手中时由物品图生成手持外观。
		var/hand_state = initial(style.item_state) || initial(style.icon_state)
		item.experimental_inhand = !icon_exists(item.lefthand_file, hand_state) || !icon_exists(item.righthand_file, hand_state)
	item.experimental_onhip = initial(style.experimental_onhip)
	item.experimental_onback = initial(style.experimental_onback)
	item.inhand_x_dimension = item.experimental_inhand ? initial(style.inhand_x_dimension) : 32
	item.inhand_y_dimension = item.experimental_inhand ? initial(style.inhand_y_dimension) : 32
	item.inhand_mod = initial(style.inhand_mod)
	item.sleeved = initial(style.sleeved)
	item.sleevetype = initial(style.sleevetype)
	item.nodismemsleeves = initial(style.nodismemsleeves)
	item.boobed = initial(style.boobed)
	item.detail_tag = initial(style.detail_tag)
	item.detail_color = initial(style.detail_color)
	item.altdetail_tag = initial(style.altdetail_tag)
	item.altdetail_color = initial(style.altdetail_color)
	item.sleeved_detail = initial(style.sleeved_detail)
	item.boobed_detail = initial(style.boobed_detail)
	item.flags_inv = initial(style.flags_inv)
	item.slot_flags = initial(style.slot_flags)
	item.nudist_approved = initial(style.nudist_approved)
	item.w_class = initial(style.w_class)
	item.dropshrink = initial(style.dropshrink)
	item.grid_width = initial(style.grid_width) || item.w_class * world.icon_size
	item.grid_height = initial(style.grid_height) || item.w_class * world.icon_size
	item.armor = getArmor()
	item.body_parts_covered = NONE
	item.body_parts_covered_dynamic = NONE
	item.flags_cover = NONE
	item.resistance_flags = NONE
	item.force = 0
	item.throwforce = 0
	item.sewrepair = FALSE
	item.unmintable = TRUE
	item.has_item_quality = FALSE
	covered_parts = initial(style.body_parts_covered)
	if(ispath(style, /obj/item/clothing))
		var/obj/item/clothing/pattern = style
		var/obj/item/clothing/clothes = item
		clothes.allowed_race = initial(pattern.allowed_race)
		clothes.allowed_sex = initial(pattern.allowed_sex)
		clothes.dynamic_hair_suffix = initial(pattern.dynamic_hair_suffix)
		clothes.dynamic_fhair_suffix = initial(pattern.dynamic_fhair_suffix)
	else if(ispath(style, /obj/item/undies))
		var/obj/item/undies/pattern = style
		var/obj/item/undies/linen = item
		linen.sprite_acc = initial(pattern.sprite_acc)
		linen.covers_breasts = initial(pattern.covers_breasts)
		linen.covers_rear = initial(pattern.covers_rear)
		if(ispath(style, /obj/item/undies/loinclothunder))
			linen.sprite_acc = /datum/sprite_accessory/underwear/loinclothunder
	else if(ispath(style, /obj/item/legwears))
		var/obj/item/legwears/pattern = style
		var/obj/item/legwears/linen = item
		linen.sprite_acc = initial(pattern.sprite_acc)
		// 各款袜子共用基类的 sprite_acc，角色创建用的配饰表另有每款的穿戴图。
		for(var/datum/sprite_accessory/legwear/accessory as anything in subtypesof(/datum/sprite_accessory/legwear))
			if(initial(accessory.legwear_type) != /obj/item/legwears && ispath(style, initial(accessory.legwear_type)))
				linen.sprite_acc = accessory
				break
	if(item.detail_tag || item.altdetail_tag)
		RegisterSignal(item, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(add_details))
	RegisterSignal(item, COMSIG_ATOM_UPDATE_ICON, PROC_REF(restore_sprite))
	item.update_icon()
	RegisterSignal(item, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equipped))
	RegisterSignal(item, COMSIG_ITEM_DROPPED, PROC_REF(stop_watching))

/datum/component/conjured_item/illusory_attire/proc/restore_sprite(obj/item/item)
	SIGNAL_HANDLER
	if(item.icon == initial(style_type.icon) && item.icon_state == initial(style_type.icon_state) && item.item_state == initial(style_type.item_state))
		return
	item.icon = initial(style_type.icon)
	item.icon_state = initial(style_type.icon_state)
	item.item_state = initial(style_type.item_state)

/datum/component/conjured_item/illusory_attire/on_examine(datum/source, mob/user, list/examine_list)
	examine_list += span_notice("它不提供防护，耐久仅为 1。幻丝完好时，衣饰可以一直留存。")

/datum/component/conjured_item/illusory_attire/on_moved(obj/item/source)
	if(wearer && source.loc != wearer)
		stop_watching()

/datum/component/conjured_item/illusory_attire/proc/add_details(obj/item/item, list/overlays)
	SIGNAL_HANDLER
	for(var/tag in list(item.detail_tag, item.altdetail_tag))
		if(!tag)
			continue
		var/mutable_appearance/detail = mutable_appearance(item.icon, "[item.icon_state][tag]")
		detail.appearance_flags = RESET_COLOR
		detail.color = (tag == item.detail_tag) ? item.detail_color : item.altdetail_color
		overlays += detail

/datum/component/conjured_item/illusory_attire/proc/on_equipped(obj/item/source, mob/user, slot)
	SIGNAL_HANDLER
	if(!ishuman(user) || slot == ITEM_SLOT_HANDS || slot == SLOT_HANDS || slot == SLOT_L_STORE || slot == SLOT_R_STORE)
		stop_watching()
		return
	var/coverage = covered_parts
	if(!coverage)
		switch(slot)
			if(SLOT_HEAD, SLOT_WEAR_MASK, SLOT_MOUTH, SLOT_GLASSES)
				coverage = FULL_HEAD
			if(SLOT_NECK)
				coverage = NECK
			if(SLOT_GLOVES, SLOT_RING, SLOT_WRISTS)
				coverage = HANDS
			if(SLOT_SHOES)
				coverage = FEET
			if(SLOT_PANTS)
				coverage = GROIN | LEGS
			else
				coverage = CHEST
	watch_wearer(user, coverage)

/datum/component/conjured_item/illusory_attire/proc/watch_wearer(mob/living/carbon/human/user, coverage)
	stop_watching()
	wearer = user
	worn_coverage = coverage
	// 伤害结算在身体部件上记录。手、脚、面部等细部各归入相应肢体。
	var/limbs = coverage
	if(coverage & (FULL_HEAD | NECK))
		limbs |= HEAD
	if(coverage & (VITALS | GROIN))
		limbs |= CHEST
	if(coverage & HAND_LEFT)
		limbs |= ARM_LEFT
	if(coverage & HAND_RIGHT)
		limbs |= ARM_RIGHT
	if(coverage & FOOT_LEFT)
		limbs |= LEG_LEFT
	if(coverage & FOOT_RIGHT)
		limbs |= LEG_RIGHT
	watched_limbs = limbs
	limb_damage = list()
	on_health_update(user)
	RegisterSignal(user, COMSIG_MOB_APPLY_DAMGE, PROC_REF(on_hit))
	RegisterSignal(user, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_update))

/datum/component/conjured_item/illusory_attire/proc/on_hit(mob/living/carbon/human/user, damage, damagetype, zone)
	SIGNAL_HANDLER
	precise_hit = null
	if(damage > 0 && (damagetype == BRUTE || damagetype == BURN) && istext(zone) && zone != check_zone(zone))
		precise_hit = zone
		last_hit_time = world.time

/datum/component/conjured_item/illusory_attire/proc/on_health_update(mob/living/carbon/human/user)
	SIGNAL_HANDLER
	var/obj/item/garment = parent
	for(var/obj/item/bodypart/limb as anything in user.bodyparts)
		if(!(limb.body_part & watched_limbs))
			continue
		var/id = REF(limb)
		var/current = limb.brute_dam + limb.burn_dam
		if(!isnull(limb_damage[id]) && current > limb_damage[id])
			if(!precise_hit || last_hit_time != world.time || check_zone(precise_hit) != limb.body_zone || zone2covered(precise_hit, worn_coverage))
				garment.z121_unravel_attire()
				return
		limb_damage[id] = current
	precise_hit = null

/datum/component/conjured_item/illusory_attire/proc/stop_watching()
	SIGNAL_HANDLER
	if(wearer)
		UnregisterSignal(wearer, list(COMSIG_MOB_APPLY_DAMGE, COMSIG_LIVING_HEALTH_UPDATE))
		wearer = null
	limb_damage = null
	precise_hit = null

/datum/component/conjured_item/illusory_attire/Destroy()
	stop_watching()
	return ..()

// 原生内衣 feature 的 set_accessory_type 会生成一件真衣物写入角色槽位。
// 这里只绑定外观与仿品本身，脱衣时仍走游戏已有的交互。
/obj/item/undies/z121_attire/attack(mob/living/target, mob/living/user, def_zone)
	return z121_wear_linen(target, user, TRUE)

/obj/item/legwears/z121_attire/attack(mob/living/target, mob/living/user, def_zone)
	return z121_wear_linen(target, user, FALSE)

/obj/item/proc/z121_can_wear_linen(mob/living/carbon/human/target, mob/living/user, underwear)
	if(QDELETED(src) || QDELETED(user) || !istype(target) || QDELETED(target) || user.get_active_held_item() != src || (user != target && !user.Adjacent(target)) || !target.get_bodypart(BODY_ZONE_CHEST))
		return FALSE
	if(underwear)
		return !target.underwear && get_location_accessible(target, BODY_ZONE_PRECISE_GROIN)
	return !target.legwear_socks && get_location_accessible(target, BODY_ZONE_PRECISE_L_FOOT) && get_location_accessible(target, BODY_ZONE_PRECISE_R_FOOT)

/obj/item/proc/z121_wear_linen(mob/living/carbon/human/target, mob/living/user, underwear)
	if(!z121_can_wear_linen(target, user, underwear))
		return FALSE
	user.visible_message(span_notice("[user]试着给[target]穿上[src]。"))
	if(!do_after(user, 5 SECONDS, target = target) || !z121_can_wear_linen(target, user, underwear) || !user.temporarilyRemoveItemFromInventory(src))
		return FALSE
	forceMove(target)
	var/datum/bodypart_feature/feature
	if(underwear)
		var/obj/item/undies/linen = src
		var/datum/bodypart_feature/underwear/appearance_feature = linen.undies_feature || new /datum/bodypart_feature/underwear
		appearance_feature.underwear_item = linen
		appearance_feature.accessory_type = linen.sprite_acc
		linen.undies_feature = appearance_feature
		target.underwear = linen
		feature = appearance_feature
	else
		var/obj/item/legwears/linen = src
		var/datum/bodypart_feature/legwear/appearance_feature = linen.legwears_feature || new /datum/bodypart_feature/legwear
		appearance_feature.legwear_item = linen
		appearance_feature.accessory_type = linen.sprite_acc
		linen.legwears_feature = appearance_feature
		target.legwear_socks = linen
		feature = appearance_feature
	var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(feature.accessory_type)
	feature.accessory_colors = accessory.validate_color_keys_for_owner(target, color)
	var/obj/item/bodypart/chest = target.get_bodypart(BODY_ZONE_CHEST)
	chest.add_bodypart_feature(feature)
	var/datum/component/conjured_item/illusory_attire/illusion = GetComponent(/datum/component/conjured_item/illusory_attire)
	illusion.watch_wearer(target, underwear ? GROIN : (LEGS | FEET))
	return TRUE

/obj/item/undies/z121_attire/Destroy()
	var/mob/living/carbon/human/user = loc
	if(istype(user) && user.underwear == src)
		user.underwear = null
		user.get_bodypart(BODY_ZONE_CHEST)?.remove_bodypart_feature(undies_feature)
	QDEL_NULL(undies_feature)
	return ..()

/obj/item/legwears/z121_attire/Destroy()
	var/mob/living/carbon/human/user = loc
	if(istype(user) && user.legwear_socks == src)
		user.legwear_socks = null
		user.get_bodypart(BODY_ZONE_CHEST)?.remove_bodypart_feature(legwears_feature)
	QDEL_NULL(legwears_feature)
	return ..()
