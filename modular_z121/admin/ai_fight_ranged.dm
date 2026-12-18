// 起手只影响下一步的取舍。实弹另由预警扫描逐枚判断，不能从起手推导落点或敌方冷却。
/datum/z121_ranged_contact
	var/cue_at
	var/adjusted_at
	var/released_at
	var/last_threat_at
	var/repeated_until
	var/kind
	var/projectile_type
	var/latest_volley
	var/datum/weakref/held
	var/datum/z121_cast_sighting/cast

/datum/z121_ranged_volley
	var/datum/weakref/shooter
	var/threatened = FALSE
	var/released = FALSE

/datum/z121_ai_fight
	/// 弱引用只在看清发射者时建立。随弹体出现的匿名危险不能反查隐藏发射者。
	var/list/ranged_memory
	var/list/ranged_volleys
	var/ranged_wake_at
	var/ranged_focus

/datum/z121_ai_fight/proc/ranged_proactive()
	return !dummy_level?.basic

/datum/z121_ai_fight/proc/clear_ranged_memory()
	clear_ranged_approach()
	finish_ranged_rest(FALSE)
	ranged_memory = null
	ranged_volleys = null
	ranged_focus = null

// updateprogbar 在 can_charge 和公开 prewarning 之后才开始这一轮蓄力。
// 子类可能用相同提示表示不同模式，只传递旁观者能辨认的装备类别。
/datum/intent/shoot/on_charge_start()
	. = ..()
	z121_observe_ranged_start()

/datum/intent/arc/on_charge_start()
	. = ..()
	z121_observe_ranged_start()

/datum/intent/swing/sling/on_charge_start()
	. = ..()
	z121_observe_ranged_start()

/datum/intent/proc/z121_observe_ranged_start()
	if(!isliving(mastermob) || QDELETED(masteritem) || !isturf(mastermob.loc) || mastermob.get_active_held_item() != masteritem || !masteritem.alpha)
		return
	var/kind
	if(istype(masteritem, /obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic))
		kind = "嗜血魔弓"
	else if(istype(masteritem, /obj/item/gun/ballistic/revolver/grenadelauncher/bow))
		kind = "弓箭"
	else if(istype(masteritem, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow))
		kind = "弩矢"
	else if(istype(masteritem, /obj/item/gun/ballistic/revolver/grenadelauncher/sling))
		kind = "投石索"
	else if(istype(masteritem, /obj/item/gun/z121_alpha))
		kind = "魔导枪"
	else if(istype(masteritem, /obj/item/gun/ballistic/revolver/rune))
		kind = "符文锁"
	else if(istype(masteritem, /obj/item/gun/ballistic/heavysniper))
		kind = "瞬发火器"
	else if(istype(masteritem, /obj/item/gun/ballistic/timesoldier_fire_wep))
		kind = "黑龙炮"
	else if(istype(masteritem, /obj/item/gun/ballistic/firearm))
		kind = "原版火器"
	if(!kind)
		return
	for(var/mob/living/carbon/human/body in range(DEFAULT_MESSAGE_RANGE, mastermob))
		var/datum/z121_ai_fight/session = body.z121_combat_ai
		if(session && masteritem.invisibility <= body.see_invisible && session.group_can_see(mastermob))
			session.observe_ranged_cue(mastermob, kind, masteritem)

/datum/z121_ai_fight/proc/ranged_source(mob/living/shooter)
	var/datum/weakref/key = WEAKREF(shooter)
	var/datum/z121_ranged_contact/contact = ranged_memory?[key]
	if(!contact)
		if(length(ranged_memory) >= 64)
			ranged_memory.Cut(1, 2)
		contact = new
		LAZYSET(ranged_memory, key, contact)
	return contact

/datum/z121_ai_fight/proc/ranged_wake()
	if(ranged_proactive() && ranged_wake_at != world.time && !busy && !evading && !is_searching())
		ranged_wake_at = world.time
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/observe_ranged_cue(mob/living/shooter, kind, obj/item/weapon, datum/z121_cast_sighting/cast)
	if(finishing || shooter == fighter || QDELETED(shooter))
		return
	var/datum/z121_ranged_contact/contact = ranged_source(shooter)
	if(contact.cue_at == world.time)
		return
	if(contact.kind != kind)
		contact.projectile_type = null
	contact.kind = kind
	contact.cue_at = world.time
	contact.held = weapon ? WEAKREF(weapon) : null
	contact.cast = cast
	ranged_count("公开起手·[kind]")
	if(shooter == enemy || foe_entry(shooter))
		ranged_wake()

// 地面预警扫描和普通走位都用调用方已有的视野。失联后仅短暂保留不含坐标的交锋结果。
/datum/z121_ai_fight/proc/ranged_contacts(list/visible)
	if(!length(ranged_memory) || !ranged_proactive())
		return
	if(!visible)
		visible = turn_view()
	var/list/current
	for(var/datum/weakref/key as anything in ranged_memory)
		var/mob/living/shooter = key.resolve()
		var/datum/z121_ranged_contact/contact = ranged_memory[key]
		if(!isnull(contact.cue_at) && world.time >= contact.cue_at + 1.5 SECONDS)
			contact.cue_at = null
		if(!isnull(contact.released_at) && world.time >= contact.released_at + 5 SECONDS)
			contact.released_at = null
		if(!isnull(contact.last_threat_at) && world.time >= contact.last_threat_at + 5 SECONDS)
			contact.last_threat_at = null
		if(!shooter || (isnull(contact.cue_at) && isnull(contact.released_at) && isnull(contact.last_threat_at)))
			ranged_memory -= key
			continue
		if(!group_can_see(shooter, visible))
			contact.cue_at = null
			contact.cast = null
			continue
		if(!z121_fight_enemy_awake(shooter))
			continue
		if(contact.held && (!contact.held.resolve() || shooter.get_active_held_item() != contact.held.resolve()))
			ranged_memory -= key
			continue
		if(contact.cast && contact.cast != live_cast_cue(shooter))
			contact.cue_at = null
			contact.cast = null
		if(isnull(contact.last_threat_at))
			var/datum/z121_fight_foe/entry = foe_entry(shooter)
			if(!entry || entry.retired || (isnull(contact.cue_at) && isnull(contact.released_at)))
				continue
			if(!(get_dir(shooter, fighter) & shooter.dir))
				continue
		LAZYSET(current, shooter, contact)
	return current

// 只保留近期齐射的归属凭据。散射的多个真实弹体各自避让，同一出手不能触发连续威胁加分。
/datum/z121_ai_fight/proc/ranged_volley(obj/projectile/bolt)
	var/id = bolt.z121_volley_id
	if(!id)
		return
	var/datum/z121_ranged_volley/volley = ranged_volleys?[id]
	if(!volley)
		if(length(ranged_volleys) >= 128)
			ranged_volleys.Cut(1, 2)
		volley = new
		LAZYSET(ranged_volleys, id, volley)
	return volley

/datum/z121_ai_fight/proc/ranged_release(mob/living/shooter, obj/projectile/bolt)
	if(finishing || !group_can_see(shooter))
		return
	var/kind = bolt.z121_ranged_kind()
	if(!kind || !spell_flight_harmful(bolt, HAS_TRAIT(fighter, TRAIT_ANTIMAGIC)))
		return
	var/datum/z121_ranged_volley/volley = ranged_volley(bolt)
	if(!volley || volley.released)
		return
	volley.released = TRUE
	volley.shooter = WEAKREF(shooter)
	var/datum/z121_ranged_contact/contact = ranged_source(shooter)
	if(contact.kind != kind)
		contact.projectile_type = null
	contact.kind = kind
	contact.latest_volley = bolt.z121_volley_id
	contact.cue_at = null
	contact.cast = null
	contact.released_at = world.time
	var/obj/item/item = shooter.get_active_held_item()
	contact.held = istype(item, /obj/item/gun) && item.alpha && item.invisibility <= fighter.see_invisible ? WEAKREF(item) : null
	ranged_count("目击发射·[kind]")
	if(shooter == enemy)
		ranged_wake()

/datum/z121_ai_fight/proc/note_ranged_threat(obj/projectile/bolt, kind)
	var/datum/z121_ranged_volley/volley = ranged_volley(bolt)
	if(!volley || volley.threatened)
		return
	volley.threatened = TRUE
	ranged_count("独立威胁·[kind]")
	var/datum/z121_ranged_contact/contact = ranged_memory?[volley.shooter]
	if(!contact)
		return
	if(!isnull(contact.last_threat_at) && world.time < contact.last_threat_at + 5 SECONDS)
		if(world.time >= contact.repeated_until)
			ranged_count("持续远程威胁")
		contact.repeated_until = contact.last_threat_at + 5 SECONDS
	contact.last_threat_at = world.time

/datum/z121_ai_fight/proc/observe_ranged_flight(obj/projectile/bolt, datum/z121_spell_sighting/event, threatened, list/visible)
	if(!event)
		return
	if(!event.ranged_kind)
		event.ranged_kind = bolt.z121_ranged_kind()
		ranged_count("目击弹体·[event.ranged_kind]")
		// 只从实际进入视野的弹体学习掩体判定。旧弹不能覆盖后来换用的攻击。
		var/datum/z121_ranged_volley/launch = ranged_volleys?[bolt.z121_volley_id]
		var/datum/z121_ranged_contact/contact = ranged_memory?[launch?.shooter]
		if(contact && contact.latest_volley == bolt.z121_volley_id && contact.kind == event.ranged_kind)
			contact.projectile_type = bolt.type
	if(!threatened || event.was_threat)
		return
	note_ranged_threat(bolt, event.ranged_kind)
	var/datum/z121_ranged_volley/volley = ranged_volleys?[bolt.z121_volley_id]
	var/mob/living/shooter = volley?.shooter?.resolve()
	if(group_can_see(shooter, visible))
		event.visible_shooter = volley.shooter
	event.ranged_trace = ranged_trace(event.ranged_kind, event.seen_at, event.tiles[fighter.loc], fighter.loc)
	ranged_count("轨迹威胁·[event.ranged_kind]")

// 无法及时避开时再面向目击过且仍然可见的发射者。眼前的抓握、近战挥击优先。
/datum/z121_ai_fight/proc/face_ranged_threat()
	if(pawn_look_at == world.time)
		return
	if(!length(spell_threats) || fighter.pulledby || fighter.fixedeye || fighter.tempfixeye || (!is_searching() && committed_threat()))
		return
	for(var/datum/z121_fight_foe/entry as anything in visible_threats)
		if(entry.covers(src, fighter.loc, TRUE))
			return
	var/datum/z121_spell_sighting/first
	var/mob/living/shooter
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		if(!event.visible_shooter || (first && first.impact_here <= event.impact_here))
			continue
		var/mob/living/other = event.visible_shooter.resolve()
		if(group_can_see(other))
			first = event
			shooter = other
	if(!shooter)
		return
	fighter.face_atom(shooter)
	if(!first.faced_shooter && fighter.can_see_cone(shooter))
		first.faced_shooter = TRUE
		ranged_count("面向射手")
		first.ranged_trace.action = "面向射手防御"
