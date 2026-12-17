// Councillor ministry tracking. Ministers are sworn in here.

#define MINISTRY_REISSUE_COST 10

/obj/structure/roguemachine/ministry_bureau
	name = "ministerial bureau"
	desc = "A cabinet of sealed correspondence and official records, recording the accomplishments of the Ministers of yore. A councillor bearing an agreed charter may be sworn in here. What's more, a Ministry's signet ring could be re-issued here with ten zenarii."
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "closetlord"
	density = TRUE
	layer = BELOW_OBJ_LAYER
	attacked_sound = "woodimpact"
	var/list/active_ministries = list()

/obj/structure/roguemachine/ministry_bureau/Initialize(mapload)
	. = ..()
	if(!SSroguemachine.ministry_bureau)
		SSroguemachine.ministry_bureau = src

/obj/structure/roguemachine/ministry_bureau/Destroy()
	if(SSroguemachine.ministry_bureau == src)
		SSroguemachine.ministry_bureau = null
	QDEL_LIST_ASSOC_VAL(active_ministries)
	return ..()

/obj/structure/roguemachine/ministry_bureau/examine(mob/user)
	. = ..()
	if(!length(active_ministries))
		. += span_notice("目前各部都没有大臣在任。")
		return
	. += span_notice("各部在任大臣：")
	for(var/charter in active_ministries)
		var/datum/ministry/ministry = active_ministries[charter]
		. += span_notice("[ministry.display_title]——[ministry.councillor?.real_name || "空缺"]，任命人：[ministry.partner?.real_name || "不详"]。")

// Backwards so cutting doesn't skip entries.
/obj/structure/roguemachine/ministry_bureau/proc/prune_ministries()
	for(var/index = length(active_ministries), index >= 1, index--)
		var/charter = active_ministries[index]
		var/datum/ministry/ministry = active_ministries[charter]
		if(!ministry)
			active_ministries.Cut(index, index + 1)
			continue
		var/mob/living/carbon/human/minister = ministry.councillor
		var/mob/living/carbon/human/partner = ministry.partner
		// Death doesn't prune, only far travel and gibs.
		if(minister && !QDELETED(minister) && partner && !QDELETED(partner))
			continue
		if(minister && !QDELETED(minister))
			minister.ministry_active = null
			if(SStreasury.noble_incomes[minister])
				SStreasury.noble_incomes[minister] = max(0, SStreasury.noble_incomes[minister] - ministry.income_bonus)
			if(minister.mind && !minister.mind.has_spell(/obj/effect/proc_holder/spell/self/petition_ministry))
				minister.mind.AddSpell(new /obj/effect/proc_holder/spell/self/petition_ministry, minister)
				to_chat(minister, span_warning("议事厅传来消息，我的任命人已经离去。我失去了部职，所学的本领却还在。"))
		if(partner && !QDELETED(partner))
			partner.ministry_partner = null
			to_chat(partner, span_warning("我任命的大臣已从部务名册上除名。寄给我的委任状也作废了。"))
		// Leaving the writ paired would block the ring being re-cut.
		if(ministry.writ)
			ministry.writ.paired_ring = null
			ministry.writ = null
		if(ministry.ring)
			ministry.ring.paired_writ = null
			ministry.ring.desc = "一枚大臣印戒，戒面上的印记已被划去。如今只剩下冰冷的金属。"
		active_ministries.Cut(index, index + 1)
		qdel(ministry)

/obj/structure/roguemachine/ministry_bureau/attackby(obj/item/P, mob/living/carbon/human/user, params)
	if(!istype(user) || user.mind?.assigned_role != /datum/job/roguetown/councillor::title)
		return ..()
	if(istype(P, /obj/item/clothing/ring/minister))
		resync_ring(user, P)
		return
	if(!istype(P, /obj/item/roguecoin/gold) || !user.ministry_active)
		return ..()
	reissue_regalia(user, P)

/obj/structure/roguemachine/ministry_bureau/proc/resync_ring(mob/living/carbon/human/user, obj/item/clothing/ring/minister/ring)
	if(!QDELETED(ring.paired_writ))
		to_chat(user, span_warning("这枚印戒仍与委任状相连，无需修复。"))
		return
	prune_ministries()
	var/datum/ministry/ministry = user.ministry_active
	if(!ministry || !ministry.active)
		to_chat(user, span_warning("我没有部职。得先重新议定特许状，这枚印戒才能派上用场。"))
		return
	if(ministry.ring == ring)
		to_chat(user, span_warning("我的印记已经重刻过了。这枚印戒已失效。"))
		return
	if(QDELETED(ministry.partner))
		to_chat(user, span_warning("与印戒配对的委任状已无人接收。"))
		return
	if(!do_after(user, 5 SECONDS, target = src))
		return
	if(user.ministry_active != ministry || !ministry.active || QDELETED(ring) || !QDELETED(ring.paired_writ) || partner_gone(ministry))
		return
	QDEL_NULL(ministry.ring)
	QDEL_NULL(ministry.writ)
	issue_regalia(ministry, user, ring)
	playsound(src, 'sound/items/book_open.ogg', 60, FALSE)
	to_chat(user, span_notice("旧印记已经重刻，配对的委任状也已寄给[ministry.partner.real_name]。"))

/obj/structure/roguemachine/ministry_bureau/attack_hand(mob/living/carbon/human/user)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	if(user.mind?.assigned_role != /datum/job/roguetown/councillor::title)
		to_chat(user, span_warning("这些档案只供议事厅的参议查阅。"))
		return
	if(user.ministry_active)
		to_chat(user, span_warning("我已有部职在身。"))
		return
	if(!user.ministry_pending)
		to_chat(user, span_warning("我还没有可供登记的特许状。得先有一位势力首领同意任命我。"))
		for(var/line in ministry_roster())
			to_chat(user, span_notice(line))
		return

	prune_ministries()
	var/datum/ministry/ministry = user.ministry_pending
	var/charter = ministry.type
	if(active_ministries[charter])
		to_chat(user, span_warning("本部已经有大臣就任了。我的特许状作废了。"))
		clear_pending(user)
		return
	if(QDELETED(ministry.partner) || ministry.partner.ministry_partner != ministry)
		to_chat(user, span_warning("任命人先前的应允已不再有效。"))
		clear_pending(user)
		return
	if(ministry.partner.stat == DEAD)
		to_chat(user, span_warning("我的任命人已经身亡。得等对方复生后才能举行就职仪式。"))
		return

	to_chat(user, span_notice("我打开部务档案柜，开始举行就职仪式。得站着别动……"))
	playsound(src, 'sound/items/book_open.ogg', 60, FALSE)
	if(!do_after(user, 10 SECONDS, target = src))
		to_chat(user, span_warning("仪式还没完成，我就走开了。"))
		return

	if(user.ministry_active || user.ministry_pending != ministry)
		return
	prune_ministries()
	if(active_ministries[charter])
		to_chat(user, span_warning("我宣读誓词时，已有别人就任。特许状作废了。"))
		clear_pending(user)
		return
	if(QDELETED(ministry.partner) || ministry.partner.ministry_partner != ministry)
		to_chat(user, span_warning("任命人先前的应允已不再有效。"))
		clear_pending(user)
		return
	if(ministry.partner.stat == DEAD)
		to_chat(user, span_warning("我的任命人已经身亡。得等对方复生后才能举行就职仪式。"))
		return

	swear_in(user, ministry)

/obj/structure/roguemachine/ministry_bureau/proc/clear_pending(mob/living/carbon/human/user)
	var/datum/ministry/ministry = user.ministry_pending
	user.ministry_pending = null
	if(!ministry)
		return
	if(ministry.partner?.ministry_partner == ministry)
		ministry.partner.ministry_partner = null
	qdel(ministry)

/obj/structure/roguemachine/ministry_bureau/proc/swear_in(mob/living/carbon/human/user, datum/ministry/ministry)
	var/reforming = (user.ministry_spent == ministry.type)
	var/obj/item/clothing/ring/minister/old_ring
	if(reforming)
		for(var/obj/item/clothing/ring/minister/candidate in user.GetAllContents())
			if(candidate.type == ministry.ring_type && QDELETED(candidate.paired_writ))
				old_ring = candidate
				break
	if(!issue_regalia(ministry, user, old_ring))
		return

	active_ministries[ministry.type] = ministry
	ministry.active = TRUE
	user.ministry_active = ministry
	user.ministry_pending = null
	user.ministry_spent = ministry.type
	SStreasury.noble_incomes[user] += ministry.income_bonus

	if(!reforming)
		var/turf/spawn_turf = get_turf(src)
		for(var/key_type in ministry.ministry_keys)
			new key_type(spawn_turf)
		for(var/trait in ministry.archive_traits)
			ADD_TRAIT(user, trait, "ministry")
		for(var/skill_type in ministry.archive_skills)
			user.adjust_skillrank_up_to(skill_type, ministry.archive_skills[skill_type], TRUE)
		ministry.archive_bonus(user)

	var/obj/effect/proc_holder/spell/petition = user.mind?.get_spell(/obj/effect/proc_holder/spell/self/petition_ministry)
	if(petition)
		user.mind.RemoveSpell(petition)
	if(reforming)
		to_chat(user, span_notice("经[ministry.partner.real_name]任命，我已登记复职。我所学的本领仍和从前一样。"))
	else
		to_chat(user, span_notice("仪式已成。我如今是[ministry.display_title]，可以运用[ministry.name]历代相传的学识了。"))
	to_chat(ministry.partner, span_notice("[user.real_name]已宣誓就职，担任我的[ministry.display_title]。"))
	playsound(src, 'sound/items/book_open.ogg', 60, FALSE)

/obj/structure/roguemachine/ministry_bureau/proc/partner_gone(datum/ministry/ministry)
	if(!QDELETED(ministry.partner))
		return FALSE
	to_chat(ministry.councillor, span_warning("奇怪，我的任命人不知出了什么事。我没法寄出委任状。"))
	return TRUE

/obj/structure/roguemachine/ministry_bureau/proc/issue_regalia(datum/ministry/ministry, mob/living/carbon/human/receiver, obj/item/clothing/ring/minister/old_ring)
	if(partner_gone(ministry))
		return FALSE
	var/obj/item/clothing/ring/minister/ring = old_ring
	if(ring)
		ring.desc = initial(ring.desc)
	else
		ring = new ministry.ring_type(get_turf(src))
	var/obj/item/paper/scroll/ministry_writ/writ = new(get_turf(src))
	writ.finalize(ministry.councillor, ministry.partner, ministry)
	ring.paired_writ = writ
	writ.paired_ring = ring
	ministry.ring = ring
	ministry.writ = writ
	if(receiver)
		receiver.put_in_hands(ring)
	post_to_ministry(writ, ministry, "我的大臣委任状已寄出，可以到任意一台赫尔墨斯领取。", get_turf(src))
	return TRUE

/obj/structure/roguemachine/ministry_bureau/proc/reissue_regalia(mob/living/carbon/human/user, obj/item/roguecoin/gold/coins)
	var/datum/ministry/ministry = user.ministry_active
	if(!ministry || !ministry.active)
		to_chat(user, span_warning("我没有部职，无法重铸印戒。"))
		return
	if(QDELETED(ministry.partner))
		to_chat(user, span_warning("我的任命人已经离去，配对的委任状无人接收。"))
		return
	if(coins.quantity < MINISTRY_REISSUE_COST)
		to_chat(user, span_warning("在部务档案柜前重铸印戒需要 [MINISTRY_REISSUE_COST] 枚泽纳金币。"))
		return
	if(!do_after(user, 5 SECONDS, target = src))
		return
	if(user.ministry_active != ministry || !ministry.active || QDELETED(coins) || coins.quantity < MINISTRY_REISSUE_COST || partner_gone(ministry))
		return

	if(coins.quantity > MINISTRY_REISSUE_COST)
		coins.set_quantity(coins.quantity - MINISTRY_REISSUE_COST)
	else
		qdel(coins)
	SStreasury.mint(SStreasury.discretionary_fund, MINISTRY_REISSUE_COST * 10, "Ministry Recasting")

	var/obj/item/clothing/ring/minister/old_ring = ministry.ring
	var/obj/item/clothing/ring/minister/recycled
	if(old_ring)
		old_ring.paired_writ = null
		ministry.ring = null
		if(old_ring.find_items_mob_carrier() == user)
			recycled = old_ring
		else
			old_ring.desc = "一枚大臣印戒，戒面上的印记已被划去。如今只剩下冰冷的金属。"
	QDEL_NULL(ministry.writ)
	issue_regalia(ministry, user, recycled)
	playsound(src, 'sound/foley/coins1.ogg', 100, TRUE, -1)
	if(recycled)
		to_chat(user, span_notice("我将印戒打磨一新，恢复了它的效力。配对的新委任状也已寄出。"))
	else
		to_chat(user, span_notice("新印记已经刻好，旧印记也已划去。旧印戒无论流落何处，都再也无法传话了。"))

#undef MINISTRY_REISSUE_COST
