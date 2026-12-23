// 指定和寻人沿用原入口。事件、纪念物、个人感知与身体动作分别由同目录的模块处理。
#define YANDERE_CHECK_INTERVAL (3 SECONDS)
#define YANDERE_DESIGNATE_RETRY (30 SECONDS)
#define YANDERE_SELECTION_WINDOW (24 MINUTES)
#define YANDERE_REUNION_THRESHOLD 90
#define YANDERE_OUTBURST_THRESHOLD 100
#define YANDERE_ABSENCE_TIME (10 MINUTES)
#define YANDERE_APPROACH_TIME (15 SECONDS)
#define YANDERE_OUTBURST_COOLDOWN (3 MINUTES)

/datum/charflaw/yandere
	name = "病娇"
	desc = "我的心里只装得下一个人。入场后的一天（24 分钟）内，可用【指定爱慕对象】选择眼前的一名玩家。只能指定一次，逾期随机选择。\
			【病娇寻人术】能追踪心上人，即使对方离线或死亡。分别越久，我越容易产生幻觉，久别重逢时可能紧抱对方。\
			我能【珍藏】三件对方送给我或我亲眼看见对方留下的物品，随身携带或【睹物思人】可以安抚自己。\
			眼看心上人亲吻、拥抱别人会加深我的执念。即使相隔甚远，我也能感知背叛，失控时可能徒手袭击情敌。\
			若我与旁人热吻或有更亲密的举动，负罪感会击垮我。它会在五分钟内消退，看见心上人时恢复更快。"

	// 寻人术仍指向最初的身体。强制互动还必须核对心智，不按真名寻找替身。
	var/datum/weakref/locate_crush_ref
	var/datum/weakref/crush_mind_ref
	var/datum/weakref/owner_wref
	var/datum/weakref/owner_mind_ref
	var/crush_name
	var/designated = FALSE
	var/next_designate_attempt = 0
	var/selection_deadline
	var/selection_pending = FALSE
	var/removed = FALSE
	var/datum/action/yandere_designate_crush/selection_action
	var/datum/weakref/granted_spell

	var/last_check = 0
	var/obsession = 0
	var/last_sample
	var/was_visible = FALSE
	var/seen_once = FALSE
	var/apart_time = 0
	var/absence_rate = 0
	var/reunion_until = 0
	var/next_outburst = 0
	var/breakdown_until = 0

/datum/charflaw/yandere/on_mob_creation(mob/user)
	. = ..()
	if(ishuman(user))
		owner_wref = WEAKREF(user)

/datum/charflaw/yandere/Destroy()
	detach_yandere(owner_wref?.resolve())
	return ..()

/datum/charflaw/yandere/proc/is_current_owner(mob/living/carbon/human/H)
	if(QDELETED(src) || removed || !istype(H) || QDELETED(H) || H.get_flaw(/datum/charflaw/yandere) != src)
		return FALSE
	return !designated || (owner_wref?.resolve() == H && H.mind && owner_mind_ref?.resolve() == H.mind && H.mind.current == H)

/datum/charflaw/yandere/proc/is_original_crush(mob/living/carbon/human/person)
	return designated && !QDELETED(person) && locate_crush_ref?.resolve() == person && person.mind && crush_mind_ref?.resolve() == person.mind && person.mind.current == person

/datum/charflaw/yandere/proc/begin_selection(mob/living/carbon/human/H)
	if(!is_current_owner(H) || designated || !isnull(selection_deadline) || !H.mind || H.advsetup || H.stat == DEAD)
		return FALSE
	selection_deadline = world.time + YANDERE_SELECTION_WINDOW
	next_designate_attempt = selection_deadline
	selection_action = new
	selection_action.flaw_ref = WEAKREF(src)
	selection_action.Grant(H)
	update_selection_action()
	to_chat(H, span_boldnotice("我有一天（24 分钟）的时间，用【指定爱慕对象】选择眼前的一名玩家。只能选定一次；若错过期限，我的心便会自行选择。"))
	return TRUE

/datum/charflaw/yandere/proc/can_choose_crush(mob/living/carbon/human/H)
	return is_current_owner(H) && H.mind && !H.advsetup && H.stat == CONSCIOUS && !designated && !isnull(selection_deadline) && world.time < selection_deadline

/datum/charflaw/yandere/proc/selection_time_text()
	var/seconds_left = ceil(max(0, selection_deadline - world.time) / (1 SECONDS))
	return "[FLOOR(seconds_left / 60, 1)] 分 [seconds_left % 60] 秒"

/datum/charflaw/yandere/proc/update_selection_action()
	if(selection_action)
		selection_action.desc = "选择当前视野内活着的其他玩家作为唯一爱慕对象。确认后无法更改。剩余 [selection_time_text()]；超时将随机指定。"
		selection_action.build_all_button_icons()

/datum/charflaw/yandere/proc/clear_selection_action()
	QDEL_NULL(selection_action)

// 主动选择额外要求目标已经入场，并且确实处于持有者眼前的视野内。
/datum/charflaw/yandere/proc/can_choose_target(mob/living/carbon/human/H, mob/living/carbon/human/target)
	if(!can_choose_crush(H) || !is_crush_candidate(H, target) || target.advsetup || is_blind(H))
		return FALSE
	return (target in view(H.client ? H.client.view : world.view, H)) && H.can_see_cone(target)

/datum/charflaw/yandere/proc/get_visible_crush_candidates(mob/living/carbon/human/H)
	var/list/options = list()
	for(var/mob/living/carbon/human/target in get_crush_candidates(H))
		if(can_choose_target(H, target))
			// 编号区分同名角色，不向玩家展示 ckey 或内部引用。
			options["[target.name]（[length(options) + 1]）"] = target
	return options

/datum/charflaw/yandere/proc/choose_crush(mob/living/carbon/human/H)
	if(!can_choose_crush(H) || !H.client || selection_pending)
		return FALSE
	var/list/options = get_visible_crush_candidates(H)
	if(!length(options))
		to_chat(H, span_warning("我的视野内没有可以指定的玩家。"))
		return FALSE
	selection_pending = TRUE
	update_selection_action()
	var/choice = tgui_input_list(H, "选择唯一的爱慕对象。剩余 [selection_time_text()]。", "指定爱慕对象", options, timeout = selection_deadline - world.time)
	if(QDELETED(src))
		return FALSE
	var/mob/living/carbon/human/target = isnull(choice) ? null : options[choice]
	if(!can_choose_target(H, target))
		selection_pending = FALSE
		update_selection_action()
		return FALSE
	var/confirmation_message = "确定将 [target.name] 指定为爱慕对象吗？对象只能指定一次，确定后无法更改。\n剩余 [selection_time_text()]。"
	var/confirmation
	if(!H.client?.prefs.tgui_pref)
		confirmation = tgui_alert(H, confirmation_message, "指定爱慕对象", list("确定", "取消"), timeout = selection_deadline - world.time)
	else
		var/datum/tgui_alert/yandere_crush_confirm/prompt = new(H, confirmation_message, "指定爱慕对象", list("确定", "取消"), selection_deadline - world.time, TRUE, GLOB.tgui_always_state)
		prompt.ui_interact(H)
		prompt.wait()
		if(!QDELETED(prompt))
			confirmation = prompt.choice
			qdel(prompt)
	if(QDELETED(src))
		return FALSE
	selection_pending = FALSE
	update_selection_action()
	if(confirmation != "确定" || !can_choose_target(H, target))
		return FALSE
	return designate_crush(H, target)

// 独立的大尺寸确认界面，沿用通用弹窗的选择、关闭和超时处理。
/datum/tgui_alert/yandere_crush_confirm/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "YandereCrushConfirm", title)
		ui.open()

/datum/action/yandere_designate_crush
	name = "指定爱慕对象"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "spell0"
	check_flags = AB_CHECK_CONSCIOUS
	var/datum/weakref/flaw_ref

/datum/action/yandere_designate_crush/IsAvailable()
	if(!..() || !ishuman(owner))
		return FALSE
	var/datum/charflaw/yandere/flaw = flaw_ref?.resolve()
	return flaw && !flaw.selection_pending && flaw.can_choose_crush(owner)

/datum/action/yandere_designate_crush/Trigger()
	if(!..())
		return FALSE
	var/datum/charflaw/yandere/flaw = flaw_ref?.resolve()
	return flaw?.choose_crush(owner)

/datum/charflaw/yandere/flaw_on_life(mob/user)
	. = ..()
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(!is_current_owner(H))
		return
	if(!designated)
		begin_selection(H)
		if(!isnull(selection_deadline) && world.time >= selection_deadline && selection_action)
			clear_selection_action()
			to_chat(H, span_warning("一天已过，我错过了亲自选择的机会……我的心将自行寻找爱慕之人。"))
	if(H.stat == DEAD || world.time < last_check + YANDERE_CHECK_INTERVAL)
		return
	last_check = world.time
	if(!designated)
		update_selection_action()
		if(!isnull(selection_deadline) && world.time >= next_designate_attempt)
			try_designate_crush(H)
		return
	process_crush_state(H)

/datum/charflaw/yandere/proc/try_designate_crush(mob/living/carbon/human/H)
	if(!is_current_owner(H) || designated || isnull(selection_deadline) || world.time < selection_deadline || world.time < next_designate_attempt)
		return FALSE
	// 为什么先安排好"下次重试时间"：无论本次成功与否，都先把重试时钟往后拨，
	//   这样即便中途 return 也不会出现"同一 tick 反复全表扫描"的情况。
	next_designate_attempt = world.time + YANDERE_DESIGNATE_RETRY

	// mind 未就绪 -> 推迟重试（AddSpell / i_know_person 都要用到 mind）。
	if(!H.mind)
		return
	// 角色仍在高级创角流程中（advsetup）-> 推迟，等其完全成型再指定，拿到稳定快照。
	if(H.advsetup)
		return

	// 收集"可作为暗恋对象"的候选玩家。
	var/list/candidates = get_crush_candidates(H)
	if(!length(candidates))
		// 为什么不报错只静默重试：开局或孤身一人时场上确实可能没有合适对象，
		//   这是正常情形；等以后有玩家出现时下一次重试自然会成功。
		return

	// 仅在自主选择期限结束后，从全场候选中随机挑选。
	var/mob/living/carbon/human/crush = pick(candidates)
	return designate_crush(H, crush)

// 主动选择与超时随机共用的一次性绑定过程。
/datum/charflaw/yandere/proc/designate_crush(mob/living/carbon/human/H, mob/living/carbon/human/crush)
	if(!is_current_owner(H) || !H.mind || H.advsetup || H.stat == DEAD || designated || !is_crush_candidate(H, crush))
		return FALSE

	owner_wref = WEAKREF(H)
	owner_mind_ref = WEAKREF(H.mind)
	locate_crush_ref = WEAKREF(crush)
	crush_mind_ref = WEAKREF(crush.mind)
	crush_name = crush.real_name
	designated = TRUE
	clear_selection_action()
	grant_locate_spell(H)
	H.mind.i_know_person(crush)
	start_yandere_events(H, crush)
	start_keepsakes(H, crush)
	to_chat(H, span_boldnotice("我的心猛地一颤……我深深地爱上了 [crush_name]。从今往后，我的世界里只有这个人。"))
	process_crush_state(H)
	return TRUE

/datum/charflaw/yandere/proc/get_crush_candidates(mob/living/carbon/human/H)
	var/list/candidates = list()
	for(var/mob/living/carbon/human/other in GLOB.human_list)
		if(is_crush_candidate(H, other))
			candidates += other
	return candidates

/datum/charflaw/yandere/proc/is_crush_candidate(mob/living/carbon/human/H, mob/living/carbon/human/other)
	return istype(other) && !QDELETED(other) && other != H && other.ckey && other.mind && other.stat != DEAD


// ----------------------------------------------------------------------------
// 授予独立的病娇寻人术，普通寻人术不参与重复检查。
// ----------------------------------------------------------------------------
/datum/charflaw/yandere/proc/grant_locate_spell(mob/living/carbon/human/H)
	if(!H.mind || H.mind.has_spell(/datum/action/cooldown/spell/z121/self/yandere_locate_person))
		return
	var/datum/action/cooldown/spell/z121/self/yandere_locate_person/spell = new(null)
	H.mind.AddSpell(spell)
	granted_spell = WEAKREF(spell)
	to_chat(H, span_green("一种本能在我心底苏醒——我学会了【病娇寻人术】，无需同意便能循着唯一爱慕之人的气息找到 ta。"))

/datum/charflaw/yandere/proc/in_breakdown()
	return world.time < breakdown_until

/datum/charflaw/yandere/proc/change_obsession(amount)
	// 避免长时间累加小数后，刚好十分钟却差一个浮点尾数才到临界。
	obsession = clamp(round(obsession + amount, 0.0001), 0, YANDERE_OUTBURST_THRESHOLD)

/datum/charflaw/yandere/proc/can_reach_person(mob/living/carbon/human/H, mob/living/carbon/human/person)
	if(!is_current_owner(H) || H.client?.mob != H || H.stat != CONSCIOUS || H.incapacitated() || !isturf(H.loc))
		return FALSE
	if(QDELETED(person) || H == person || person.stat != CONSCIOUS || person.client?.mob != person || !isturf(person.loc))
		return FALSE
	var/turf/here = H.loc
	return here.Adjacent(person.loc) && z121_visible_in_view(H, person, H.client.view)

// 过期的重逢、刺激和视野不能在重连、复活或换体时补算。
/datum/charflaw/yandere/proc/reset_encounters()
	last_sample = null
	apart_time = 0
	absence_rate = 0
	seen_once = FALSE
	was_visible = FALSE
	reunion_until = 0
	nearby_rivals = null
	preferred_rival = null
	fresh_jealousy = FALSE

/datum/charflaw/yandere/proc/process_crush_state(mob/living/carbon/human/H)
	if(H.stat != CONSCIOUS || H.client?.mob != H)
		reset_encounters()
		return
	var/mob/living/carbon/human/crush = locate_crush_ref?.resolve()
	var/present = is_original_crush(crush) && crush.client?.mob == crush && crush.stat != DEAD
	var/visible = present && z121_visible_in_view(H, crush, H.client.view)
	var/elapsed = isnull(last_sample) ? 0 : world.time - last_sample
	last_sample = world.time
	var/mob/living/carbon/human/rival = update_rivals(H)

	// 绝对到期时间本身提供自然恢复，实际看见的时间再额外扣一次。
	if(breakdown_until)
		if(visible && was_visible)
			breakdown_until -= elapsed
		if(!in_breakdown())
			breakdown_until = 0
		was_visible = visible
		seen_once = visible
		update_yandere_effects(H, visible)
		return

	// 先结算上一段分离，再按当下携带的原件决定下一段的速率。重逢时也要算完最后一段。
	if(present && absence_rate)
		apart_time += elapsed
		if(obsession < YANDERE_REUNION_THRESHOLD)
			change_obsession(min(YANDERE_REUNION_THRESHOLD - obsession, absence_rate * elapsed / (1 MINUTES)))
	absence_rate = 0
	if(!present)
		apart_time = 0
		reunion_until = 0
	else if(!visible)
		reunion_until = 0
		absence_rate = has_keepsake(H) ? 6 : 9
	else
		if(seen_once && !was_visible && apart_time >= YANDERE_ABSENCE_TIME && obsession >= YANDERE_REUNION_THRESHOLD && world.time >= next_outburst)
			reunion_until = world.time + YANDERE_APPROACH_TIME
		apart_time = 0
		seen_once = TRUE

	// 先判定本次刺激，避免刚见到心上人就扣分，错过在场的情敌。
	var/acted = FALSE
	if(world.time >= next_outburst && !H.incapacitated())
		if(obsession >= YANDERE_OUTBURST_THRESHOLD && rival)
			consume_outburst()
			acted = TRUE
			attack_rival(H, rival)
		else if(world.time < reunion_until && visible && can_reach_person(H, crush))
			reunion_until = 0
			if(start_reunion_hug(H, crush))
				consume_outburst()
				acted = TRUE
	if(visible && was_visible && !acted)
		change_obsession(-18 * elapsed / (1 MINUTES))
	was_visible = visible
	update_yandere_effects(H, visible)

/datum/charflaw/yandere/proc/consume_outburst()
	reunion_until = 0
	next_outburst = world.time + YANDERE_OUTBURST_COOLDOWN
	obsession = min(obsession, 30)

/datum/charflaw/yandere/on_removal(mob/user)
	. = ..()
	detach_yandere(user)

/datum/charflaw/yandere/proc/detach_yandere(mob/living/carbon/human/H)
	if(removed)
		return
	removed = TRUE
	clear_selection_action()
	clear_outbursts()
	clear_keepsakes()
	clear_yandere_events(H)
	clear_yandere_effects(H)
	var/datum/action/cooldown/spell/z121/self/yandere_locate_person/spell = granted_spell?.resolve()
	if(spell)
		qdel(spell)
	granted_spell = null
	locate_crush_ref = null
	crush_mind_ref = null
	owner_wref = null
	owner_mind_ref = null

/datum/stressevent/yandere_bliss
	timer = 2 MINUTES
	stressadd = -8
	desc = span_green("我能看见我心爱的人，世界都变得无比美好。")

/proc/register_yandere_vice()
	if(islist(GLOB.character_flaws))
		GLOB.character_flaws["病娇"] = /datum/charflaw/yandere

#undef YANDERE_CHECK_INTERVAL
#undef YANDERE_DESIGNATE_RETRY
#undef YANDERE_SELECTION_WINDOW
#undef YANDERE_REUNION_THRESHOLD
#undef YANDERE_OUTBURST_THRESHOLD
#undef YANDERE_ABSENCE_TIME
#undef YANDERE_APPROACH_TIME
#undef YANDERE_OUTBURST_COOLDOWN
