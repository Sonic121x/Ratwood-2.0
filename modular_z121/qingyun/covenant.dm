GLOBAL_DATUM(qingyun_covenant, /datum/qingyun_covenant)

/datum/job/roguetown/adventurer/New()
	. = ..()
	if(type != /datum/job/roguetown/adventurer)
		return
	job_subclasses = job_subclasses.Copy()
	job_subclasses |= /datum/advclass/qingyun

/datum/advclass/qingyun
	name = "青云宗弟子"
	tutorial = "你来自信义的青云山。巨兽踏碎山门的那一夜，青云剑耗尽本源，将你挪移到万里之外。如今青云宗只剩你一人。你是当代剑主，手中残剑是唯一还记得故人的声音。"
	extra_context = "每局一名剑主。起步时只有二级剑术和一柄残剑。与剑灵交谈，搜集材料，完成六次突破，终有一日可以重对灭宗之兽。"
	category_tags = list(CTAG_ADVENTURER)
	class_select_category = CLASS_CAT_NOMAD
	maximum_possible_slots = 1
	allowed_races = RACES_ALL_KINDS
	subclass_social_rank = SOCIAL_RANK_PEASANT
	outfit = /datum/outfit/job/roguetown/adventurer/qingyun
	subclass_skills = list(/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE, /datum/skill/misc/athletics = SKILL_LEVEL_NOVICE, /datum/skill/misc/reading = SKILL_LEVEL_NOVICE)

/datum/advclass/qingyun/check_requirements(mob/living/carbon/human/H)
	return !GLOB.qingyun_covenant && ..()

/datum/advclass/qingyun/boost_by_plus_power(plus_factor, mob/living/carbon/human/H)
	return

/datum/advclass/qingyun/post_equip(mob/living/carbon/human/H)
	. = ..()
	if(!H.mind || GLOB.qingyun_covenant)
		return
	GLOB.qingyun_covenant = new(H.mind)
	GLOB.qingyun_covenant.recall(H)
	to_chat(H, span_notice("剑柄在掌心轻颤。使用「与青云剑交流」听听它的声音；失剑时可用「召剑」唤它归来。"))

/datum/outfit/job/roguetown/adventurer/qingyun
	armor = /obj/item/clothing/suit/roguetown/shirt/robe/qingyun
	pants = /obj/item/clothing/under/roguetown/trou
	shoes = /obj/item/clothing/shoes/roguetown/boots
	belt = /obj/item/storage/belt/rogue/leather
	beltl = /obj/item/rogueweapon/scabbard/sword
	backr = /obj/item/storage/backpack/rogue/satchel

/obj/item/clothing/suit/roguetown/shirt/robe/qingyun
	name = "青云旧袍"
	desc = "袖口仍有当夜的焦痕，衣襟上的青云纹已洗得发白。"
	color = "#9cb6ac"

/datum/qingyun_covenant
	var/datum/mind/master
	var/datum/action/qingyun_communion/communion
	var/obj/item/rogueweapon/sword/qingyun/blade
	var/stage = 0
	var/affinity = 0
	var/static/list/stage_names = list("残剑", "续锋", "醒灵", "乘风", "分光", "破虚", "归宗")
	var/static/list/scars = list(100, 85, 70, 55, 40, 20, 0)
	var/static/list/thresholds = list(10, 25, 40, 55, 70, 90)
	var/static/list/art_types = list(/datum/action/cooldown/qingyun/recall, /datum/action/cooldown/qingyun/flying, /datum/action/cooldown/qingyun/guard, /datum/action/cooldown/qingyun/ride, /datum/action/cooldown/qingyun/fan, /datum/action/cooldown/qingyun/pierce, /datum/action/cooldown/qingyun/formation)
	var/list/arts = list()
	var/list/unlocked_arts = list()
	var/last_sword_hand
	// Keep the lost body's wear until its unique replacement can be summoned.
	var/saved_edge = 120
	var/saved_edge_cap = 120
	var/saved_integrity = 80
	var/saved_broken = FALSE

/datum/qingyun_covenant/New(datum/mind/swordmaster)
	..()
	master = swordmaster
	communion = new(master)
	communion.Grant(master.current)
	for(var/art_type in art_types)
		var/datum/action/cooldown/qingyun/art = new art_type(src)
		arts += art
	RegisterSignal(master, COMSIG_MIND_TRANSFERRED, PROC_REF(on_transfer))
	bind_cultivator(master.current)
	grant_arts()

/datum/qingyun_covenant/Destroy()
	SStgui.close_uis(src)
	bind_cultivator(null)
	clear_trial()
	QDEL_NULL(communion)
	QDEL_LIST(arts)
	QDEL_NULL(blade)
	UnregisterSignal(master, COMSIG_MIND_TRANSFERRED)
	master = null
	return ..()

/datum/qingyun_covenant/proc/on_transfer()
	SIGNAL_HANDLER
	SStgui.close_uis(src)
	bind_cultivator(master.current)
	blade?.sync_power()
	grant_arts()

/datum/qingyun_covenant/proc/grant_arts()
	for(var/datum/action/cooldown/qingyun/art as anything in arts)
		if(!cultivation_suspended && ishuman(master.current) && art.rank <= stage && (!art.rank || affinity >= thresholds[art.rank]))
			unlocked_arts[art.button_icon_state] = TRUE
			art.Grant(master.current)
		else if(art.owner)
			art.Remove(art.owner)

/datum/qingyun_covenant/proc/ready(mob/living/user)
	return ishuman(user) && master.current == user && user.mind == master && !user.incapacitated()

/datum/qingyun_covenant/proc/holds_blade(mob/living/user)
	return ready(user) && !QDELETED(blade) && user.is_holding(blade)

// 剑与佩都可能收在背包里。先让容器清除占位和已打开的物品栏图标。
/datum/qingyun_covenant/proc/recall_item(obj/item/item, turf/landing)
	var/mob/holder = item.loc
	if(istype(holder))
		holder.dropItemToGround(item, TRUE)
	if(item.loc != landing && (!item.loc || !item.remove_item_from_storage(landing)))
		item.forceMove(landing)

/datum/qingyun_covenant/proc/recall(mob/living/carbon/human/user, preferred_hand = null, returning = FALSE)
	if(!ready(user) || !get_turf(user))
		return FALSE
	var/turf/origin = get_turf(blade)
	if(QDELETED(blade))
		blade = new(get_turf(user))
		blade.contract = src
		blade.max_integrity = initial(blade.max_integrity) + 50 * stage
		blade.max_blade_int = saved_edge_cap
		blade.blade_int = saved_edge
		if(saved_broken)
			blade.obj_break()
		blade.obj_integrity = clamp(saved_integrity, 1, blade.max_integrity)
	if(user.is_holding(blade))
		return FALSE
	var/turf/landing = get_turf(user)
	recall_item(blade, landing)
	preferred_hand = preferred_hand || last_sword_hand
	if(!preferred_hand || !user.put_in_hand(blade, preferred_hand))
		user.put_in_hands(blade)
	blade.sync_power()
	var/direction = origin && origin.z == landing.z ? get_dir(landing, origin) : 0
	new /obj/effect/temp_visual/qingyun_return(landing, direction)
	var/hand = user.get_held_index_of_item(blade)
	var/prefix = returning ? "飞剑折返" : "剑契一热"
	to_chat(user, span_notice("[prefix]，青云剑[hand ? "回到你的[user.get_held_index_name(hand)]" : "落在你脚边"]。"))
	return TRUE

/datum/qingyun_covenant/proc/breakthrough()
	if(stage >= 6 || !trial_kind)
		return
	clear_trial()
	offered.Cut()
	stage++
	affinity = min(100, affinity + 10)
	if(!QDELETED(blade))
		blade.max_blade_int += 50
		blade.blade_int += 50
		blade.max_integrity += 50
		blade.obj_integrity += 50
		if(blade.obj_broken && blade.obj_integrity > blade.max_integrity * blade.integrity_failure)
			blade.obj_fix(master.current, FALSE)
		blade.sync_power()
	else
		saved_edge_cap += 50
		saved_edge += 50
		saved_integrity += 50
	grant_arts()
	reward_cultivation()

/obj/item/rogueweapon/sword/qingyun
	name = "青云剑"
	desc = "青云宗历代相传的镇派之剑。刃上云纹间隐有青光，似在等待某个人。"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	sheathe_icon = "isword"
	force = 14
	force_wielded = 17
	max_blade_int = 120
	max_integrity = 80
	smeltresult = null
	var/datum/qingyun_covenant/contract

/obj/item/rogueweapon/sword/qingyun/proc/sync_power()
	var/rank = 0
	if(contract && ((loc == contract.master.current && contract.master.current?.mind == contract.master) || istype(loc, /obj/effect/qingyun_flight)))
		rank = contract.stage
	force = (initial(force) + 3 * rank + (polish_bonus ? 2 : 0)) / (obj_broken ? 5 : 1)
	force_wielded = (initial(force_wielded) + 4 * rank + (polish_bonus ? 3 : 0)) / (obj_broken ? 5 : 1)
	update_force_dynamic()

/obj/item/rogueweapon/sword/qingyun/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	sync_power()

/obj/item/rogueweapon/sword/qingyun/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot == ITEM_SLOT_HANDS && contract && user == contract.master.current && user.mind == contract.master)
		contract.last_sword_hand = user.get_held_index_of_item(src)

/obj/item/rogueweapon/sword/qingyun/obj_fix(mob/user, full_repair = TRUE)
	. = ..()
	sync_power()

/obj/item/rogueweapon/sword/qingyun/restore_bintegrity()
	. = ..()
	max_blade_int = initial(max_blade_int) + 50 * (contract ? contract.stage : 0)
	blade_int = max_blade_int

/obj/item/rogueweapon/sword/qingyun/Destroy()
	if(contract?.blade == src)
		contract.saved_edge = blade_int
		contract.saved_edge_cap = max_blade_int
		contract.saved_integrity = max(1, obj_integrity)
		contract.saved_broken = obj_broken
		contract.blade = null
	contract = null
	return ..()
