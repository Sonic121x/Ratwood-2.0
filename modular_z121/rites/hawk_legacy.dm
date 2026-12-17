// 军费和坐骑属于团长席位，换身和远行补招都沿用本团的记录。
/datum/hawk_band
	var/war_chest_taken = FALSE
	var/last_pay_day = -1
	var/datum/weakref/captains_mount

/obj/item/storage/backpack/rogue/satchel/hawk_war_chest
	name = "鹰之团军费挎包"
	desc = "沉甸甸的挎包上绣着白鹰，里面是维持佣兵团运转的军费。"

/obj/item/storage/backpack/rogue/satchel/hawk_war_chest/Initialize(mapload)
	. = ..()
	for(var/i in 1 to 10)
		hawk_pack_gold(src, 20)

/obj/item/storage/belt/rogue/pouch/hawk_pay
	name = "鹰之团军饷袋"

/obj/item/storage/belt/rogue/pouch/hawk_pay/Initialize(mapload)
	. = ..()
	hawk_pack_gold(src, 20)
	hawk_pack_gold(src, 10)

// 不在地面生成钱堆，以免和脚边的散钱合并。每堆最多二十枚，每枚值 10m。
/proc/hawk_pack_gold(obj/item/storage/bag, amount)
	var/obj/item/roguecoin/gold/coins = new(null, amount)
	if(!SEND_SIGNAL(bag, COMSIG_TRY_STORAGE_INSERT, coins, null, TRUE))
		coins.forceMove(bag.drop_location())

/datum/antagonist/hawk/griffith
	var/war_chest_key
	var/pay_pending = FALSE
	var/datum/weakref/legacy_body
	var/personal_rider = FALSE
	var/obj/effect/proc_holder/spell/self/choose_riding_virtue_mount/mount_chooser
	var/list/mount_commands = list()

/datum/antagonist/hawk/griffith/proc/grant_legacy(mob/living/carbon/human/body)
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band || band.leader != owner || band.leader_dead || !owner || body.mind != owner)
		return
	if(!band.war_chest_taken && !war_chest_key)
		war_chest_key = /obj/item/storage/backpack/rogue/satchel/hawk_war_chest::name
		while(war_chest_key in owner.special_items)
			war_chest_key += "（2000m）"
		owner.special_items[war_chest_key] = /obj/item/storage/backpack/rogue/satchel/hawk_war_chest
	if(!legacy_body)
		personal_rider = has_personal_mount(body)
		attach_legacy_body(body)

/datum/antagonist/hawk/griffith/proc/revoke_legacy()
	if(war_chest_key && owner?.special_items[war_chest_key] == /obj/item/storage/backpack/rogue/satchel/hawk_war_chest)
		owner.special_items -= war_chest_key
	war_chest_key = null
	detach_legacy_body()
	QDEL_LIST(mount_commands)

/datum/hawk_band/proc/active_captain(mob/living/carbon/human/body)
	if(leader_dead || !leader || !z121_role_eligible(body) || body.mind != leader || body.incapacitated() || !SSticker.IsRoundInProgress())
		return
	return leader.has_antag_datum(/datum/antagonist/hawk/griffith)

// 只在原生储藏菜单确认选项并复核距离后记账。取消或离开不会消耗军费。
/datum/hawk_band/proc/claim_war_chest(mob/living/carbon/human/body, key)
	var/datum/antagonist/hawk/griffith/captain = active_captain(body)
	if(!captain || war_chest_taken || captain.war_chest_key != key)
		return FALSE
	war_chest_taken = TRUE
	captain.war_chest_key = null
	log_game("[key_name(body)] 取出了鹰之团的 2000m 军费。")
	return TRUE

/datum/hawk_band/proc/offer_pay(mob/living/carbon/human/body, obj/structure/roguemachine/mail/machine)
	set waitfor = FALSE
	if(!ishuman(body) || !leader || body.mind != leader || last_pay_day >= GLOB.dayspassed)
		return
	var/datum/antagonist/hawk/griffith/captain = active_captain(body)
	if(!captain || captain.pay_pending || body.get_active_held_item() || !body.Adjacent(machine))
		return
	var/client/player = body.client
	var/day = GLOB.dayspassed
	captain.pay_pending = TRUE
	var/choice = tgui_alert(body, "是否领取今天的 300m 军饷？未领取的军饷不会累积。", "鹰之团军饷", list("领取", "暂不领取"), timeout = 30 SECONDS)
	if(QDELETED(captain))
		return
	captain.pay_pending = FALSE
	if(choice != "领取" || QDELETED(machine) || active_captain(body) != captain || body.client != player || !body.Adjacent(machine))
		return
	if(day != GLOB.dayspassed || last_pay_day >= day)
		return
	last_pay_day = day
	var/obj/item/storage/belt/rogue/pouch/hawk_pay/pay = new(get_turf(body))
	if(body.put_in_hands(pay))
		to_chat(body, span_notice("我从赫尔墨斯取出了今天的 300m 军饷。"))
	else
		to_chat(body, span_notice("我腾不出手，装有 300m 军饷的钱袋落在了脚边。"))
	log_game("[key_name(body)] 在 [AREACOORD(machine)] 领取了鹰之团第 [day] 天的 300m 军饷。")

/datum/antagonist/hawk/griffith/proc/pay_reminder(mob/living/carbon/human/body)
	SIGNAL_HANDLER
	var/datum/hawk_band/band = GLOB.hawk_band
	if(band && band.leader == owner && !band.leader_dead && body.mind == owner && band.last_pay_day < GLOB.dayspassed)
		to_chat(body, span_smallnotice("鹰之团今天的 300m 军饷已送达，空手点击赫尔墨斯即可领取。"))

// 只给本身份发放的选择法术标记来源，原有美德、职业坐骑及其法术保持独立。
/obj/effect/proc_holder/spell/self/choose_riding_virtue_mount
	var/datum/antagonist/hawk/griffith/hawk_rider

/datum/antagonist/hawk/griffith/proc/has_personal_mount(mob/living/carbon/human/body)
	if(body.saddleborn_mount)
		return TRUE
	for(var/obj/effect/proc_holder/spell/spell in body.mob_spell_list + owner.spell_list)
		if(spell == mount_chooser || (spell in mount_commands))
			continue
		if(istype(spell, /obj/effect/proc_holder/spell/self/choose_riding_virtue_mount) || spell.type == /obj/effect/proc_holder/spell/self/saddleborn/sendaway || spell.type == /obj/effect/proc_holder/spell/self/saddleborn/whistle)
			return TRUE
	return FALSE

/datum/antagonist/hawk/griffith/on_body_transfer(mob/living/old_body, mob/living/new_body)
	. = ..()
	detach_legacy_body()
	attach_legacy_body(new_body)

/datum/antagonist/hawk/griffith/proc/attach_legacy_body(mob/living/carbon/human/body)
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!ishuman(body) || body.mind != owner || body.stat == DEAD || !band || band.leader_dead || band.leader != owner || legacy_body?.resolve() == body)
		return
	legacy_body = WEAKREF(body)
	RegisterSignal(body, COMSIG_MOB_DAWNED, PROC_REF(pay_reminder))
	RegisterSignal(body, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(check_legacy_body))
	if(personal_rider || has_personal_mount(body))
		return
	if(!band.captains_mount)
		mount_chooser = new
		mount_chooser.hawk_rider = src
		body.AddSpell(mount_chooser)
		return
	var/mob/living/simple_animal/mount = band.captains_mount.resolve()
	if(!mount || mount.stat == DEAD)
		return
	body.saddleborn_mount = band.captains_mount
	mount.owner = body
	mount.AddComponent(/datum/component/precious_creature, body)
	grant_mount_commands(body)

/datum/antagonist/hawk/griffith/proc/check_legacy_body(mob/living/carbon/human/body)
	SIGNAL_HANDLER
	if(body.mind != owner || owner?.current != body)
		detach_legacy_body()

/datum/antagonist/hawk/griffith/proc/detach_legacy_body()
	var/mob/living/carbon/human/body = legacy_body?.resolve()
	legacy_body = null
	QDEL_NULL(mount_chooser)
	if(!body)
		return
	UnregisterSignal(body, list(COMSIG_MOB_DAWNED, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO))
	for(var/obj/effect/proc_holder/spell/command in mount_commands)
		body.mob_spell_list -= command
		command.action?.Remove(body)
	if(!body.saddleborn_mount || body.saddleborn_mount != GLOB.hawk_band?.captains_mount)
		return
	var/mob/living/simple_animal/mount = body.saddleborn_mount.resolve()
	body.saddleborn_mount = null
	if(mount?.owner == body)
		mount.owner = null
		var/datum/component/precious_creature/bond = mount.GetComponent(/datum/component/precious_creature)
		if(bond?.owner?.resolve() == body)
			qdel(bond)

/datum/antagonist/hawk/griffith/proc/can_choose_mount(mob/living/carbon/human/body, obj/effect/proc_holder/spell/chooser)
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band || band.captains_mount || band.active_captain(body) != src || mount_chooser != chooser || legacy_body?.resolve() != body)
		return FALSE
	var/area/place = get_area(body)
	return isturf(body.loc) && place?.outdoors && !has_personal_mount(body)

/datum/antagonist/hawk/griffith/proc/grant_mount_commands(mob/living/carbon/human/body)
	mount_chooser = null // 选择技能会在发放操作技能后自行删除。
	// 保留同一组法术对象，换身不能重置呼哨或遣走的冷却。
	if(!length(mount_commands))
		mount_commands = list(new /obj/effect/proc_holder/spell/self/saddleborn/sendaway, new /obj/effect/proc_holder/spell/self/saddleborn/whistle)
	for(var/obj/effect/proc_holder/spell/command in mount_commands)
		if(!(command in body.mob_spell_list))
			body.AddSpell(command)
