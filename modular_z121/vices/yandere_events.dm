// 只通知确实选定了当事人的恶习，避免在亲密动作的每次结算中扫描全服玩家。
#define COMSIG_YANDERE_KISS "z121_yandere_kiss"
#define COMSIG_YANDERE_BETRAYAL "z121_yandere_betrayal"
#define YANDERE_AFFECTION_INTERVAL (30 SECONDS)
#define YANDERE_BREAKDOWN_DURATION (5 MINUTES)

/datum/charflaw/yandere
	/// 对方身体的弱引用 -> 当前计分窗口内的截止时间和最高分。
	var/list/affection_windows = list()
	/// 已认定的情敌。身体和当时的心智都必须相符才能成为失控对象。
	var/list/murder_targets = list()
	var/list/nearby_rivals
	var/datum/weakref/preferred_rival
	var/fresh_jealousy = FALSE
	/// 每个参与者分别记录，避免多人交替结算使同一段互动反复触发崩溃。
	var/list/ongoing_contacts = list()
	var/static/list/presence_interrupts = list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING)

/datum/charflaw/yandere/proc/start_yandere_events(mob/living/carbon/human/H, mob/living/carbon/human/crush)
	RegisterSignal(crush, list(COMSIG_MOB_HUGGED, COMSIG_YANDERE_KISS), PROC_REF(on_affection))
	RegisterSignal(crush, COMSIG_YANDERE_BETRAYAL, PROC_REF(on_betrayal))
	RegisterSignal(crush, presence_interrupts, PROC_REF(on_presence_lost))
	RegisterSignal(H, presence_interrupts, PROC_REF(on_presence_lost))

/datum/charflaw/yandere/proc/on_presence_lost(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	// QDELETING 发出时弱引用已无法 resolve，直接核对原身体保存的引用。
	if(QDELETED(source) && source.weak_reference == owner_wref)
		detach_yandere(source)
		return
	reset_encounters()
	clear_outbursts()
	clear_yandere_vision()
	if(source == owner_wref?.resolve())
		ongoing_contacts.Cut()
		clear_yandere_effects(source)
		if(source.mind != owner_mind_ref?.resolve() || source.mind?.current != source)
			source.remove_stress(/datum/stressevent/yandere_murder_intent)
			source.remove_stress(/datum/stressevent/yandere_vengeance)

/datum/charflaw/yandere/proc/clear_yandere_events(mob/living/carbon/human/H)
	if(H)
		UnregisterSignal(H, presence_interrupts)
		H.remove_stress(/datum/stressevent/yandere_murder_intent)
		H.remove_stress(/datum/stressevent/yandere_vengeance)
	var/mob/living/carbon/human/crush = locate_crush_ref?.resolve()
	if(crush)
		UnregisterSignal(crush, presence_interrupts + list(COMSIG_MOB_HUGGED, COMSIG_YANDERE_KISS, COMSIG_YANDERE_BETRAYAL))
	for(var/datum/weakref/rival_entry in murder_targets)
		var/mob/living/carbon/human/rival = rival_entry.resolve()
		if(rival)
			UnregisterSignal(rival, COMSIG_LIVING_DEATH)
	murder_targets.Cut()
	affection_windows.Cut()
	ongoing_contacts.Cut()
	reset_encounters()

// 原版拥抱信号已包含对方，亲吻信号没有对象，只为定向亲吻补充这一项。
/datum/emote/living/kiss/adjacentaction(mob/user, mob/target)
	. = ..()
	if(ishuman(user) && ishuman(target) && user != target)
		SEND_SIGNAL(user, COMSIG_YANDERE_KISS, target, 20)

/datum/charflaw/yandere/proc/on_affection(mob/living/carbon/human/crush, mob/living/carbon/human/other, points = 10)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/H = owner_wref?.resolve()
	if(!is_current_owner(H) || !is_original_crush(crush) || other == H || other == crush || H.stat != CONSCIOUS || !H.client || in_breakdown())
		return
	if(!z121_visible_in_view(H, crush, H.client.view) || !z121_visible_in_view(H, other, H.client.view))
		return
	var/datum/weakref/other_ref = WEAKREF(other)
	var/list/window = affection_windows[other_ref]
	if(!window || world.time >= window["until"])
		window = list("until" = world.time + YANDERE_AFFECTION_INTERVAL, "points" = 0)
		affection_windows[other_ref] = window
	var/increase = points - window["points"]
	if(increase <= 0)
		return
	window["points"] = points
	change_obsession(increase)
	fresh_jealousy = TRUE
	preferred_rival = other_ref

// 保留原来的双向参与者判定。控制器有时会反向结算，不能用 giving 判断发起者。
/datum/sex_controller/perform_sex_action(mob/living/carbon/human/action_target, arousal_amt, pain_amt, giving, obj/item/organ/penis/involved_penis = null)
	. = ..()
	if(!ishuman(user) || !ishuman(action_target) || user == action_target || QDELETED(user) || QDELETED(action_target))
		return
	var/datum/charflaw/yandere/first = user.get_flaw(/datum/charflaw/yandere)
	var/datum/charflaw/yandere/second = action_target.get_flaw(/datum/charflaw/yandere)
	first?.participant_betrayal(user, action_target)
	second?.participant_betrayal(action_target, user)
	SEND_SIGNAL(user, COMSIG_YANDERE_BETRAYAL, action_target)
	SEND_SIGNAL(action_target, COMSIG_YANDERE_BETRAYAL, user)

/datum/charflaw/yandere/proc/participant_betrayal(mob/living/carbon/human/H, mob/living/carbon/human/partner)
	if(!designated || !is_current_owner(H) || H.stat == DEAD || is_original_crush(partner))
		return
	// 同一段互动可能持续到负罪感结束。每轮只记下接触，不延长惩罚时间。
	var/datum/weakref/partner_ref = WEAKREF(partner)
	var/continuing = (partner_ref in ongoing_contacts)
	ongoing_contacts[partner_ref] = world.time
	if(continuing || in_breakdown())
		return
	breakdown_until = world.time + YANDERE_BREAKDOWN_DURATION
	reset_encounters()
	clear_outbursts()
	start_breakdown_effects(H)

/datum/charflaw/yandere/proc/on_betrayal(mob/living/carbon/human/crush, mob/living/carbon/human/rival)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/H = owner_wref?.resolve()
	if(!is_current_owner(H) || !is_original_crush(crush) || H == rival || rival == crush || rival.stat == DEAD)
		return
	var/datum/weakref/rival_ref = WEAKREF(rival)
	if(rival_ref in murder_targets)
		if(same_rival(rival_ref, rival))
			return
		UnregisterSignal(rival, COMSIG_LIVING_DEATH)
	murder_targets[rival_ref] = WEAKREF(rival.mind)
	RegisterSignal(rival, COMSIG_LIVING_DEATH, PROC_REF(on_rival_death))
	H.mind.i_know_person(rival)
	H.add_stress(/datum/stressevent/yandere_murder_intent)
	to_chat(H, span_boldwarning("我知道了……[crush_name] 和 [rival.real_name] 在一起！妒火烧得我恨不得杀了 [rival.real_name]。"))
	if(!in_breakdown() && H.stat == CONSCIOUS && H.client)
		change_obsession(40)
		fresh_jealousy = TRUE
		preferred_rival = rival_ref

// 心智已经离开原身体时，不能对新住户施加敌意或因其死亡获得愉悦。
/datum/charflaw/yandere/proc/same_rival(datum/weakref/rival_ref, mob/living/carbon/human/rival)
	if(!(rival_ref in murder_targets))
		return FALSE
	var/datum/weakref/original_mind = murder_targets[rival_ref]
	if(!original_mind)
		return !rival.mind
	return rival.mind && original_mind.resolve() == rival.mind && rival.mind.current == rival

/datum/charflaw/yandere/proc/on_rival_death(mob/living/carbon/human/rival)
	SIGNAL_HANDLER
	UnregisterSignal(rival, COMSIG_LIVING_DEATH)
	var/datum/weakref/rival_ref = WEAKREF(rival)
	var/confirmed = same_rival(rival_ref, rival)
	murder_targets -= rival_ref
	var/mob/living/carbon/human/H = owner_wref?.resolve()
	if(!is_current_owner(H))
		return
	if(!length(murder_targets))
		H.remove_stress(/datum/stressevent/yandere_murder_intent)
	if(!confirmed)
		return
	H.add_stress(/datum/stressevent/yandere_vengeance)
	if(H.stat != DEAD)
		to_chat(H, span_green("[rival.real_name] 死了……那个人再也不能夺走我的挚爱了。我的心终于平静了。"))

/datum/charflaw/yandere/proc/prune_yandere_contacts(mob/living/carbon/human/H)
	for(var/datum/weakref/partner_ref in ongoing_contacts)
		var/mob/living/carbon/human/partner = partner_ref.resolve()
		if(partner && (H.sexcon?.get_action_towards(partner) || partner.sexcon?.get_action_towards(H)))
			continue
		// 另有不经面板的短时接触，容许相邻结算间有少许间隔。
		if(!partner || world.time > ongoing_contacts[partner_ref] + 10 SECONDS)
			ongoing_contacts -= partner_ref
	for(var/datum/weakref/other_ref in affection_windows)
		var/list/window = affection_windows[other_ref]
		if(world.time >= window["until"] || !other_ref.resolve())
			affection_windows -= other_ref

// 同时维护有效名单与本轮可触及的情敌。持续站在身边不构成一次新的相遇。
/datum/charflaw/yandere/proc/update_rivals(mob/living/carbon/human/H)
	prune_yandere_contacts(H)
	var/list/near_now
	var/mob/living/carbon/human/chosen
	for(var/datum/weakref/rival_ref in murder_targets)
		var/mob/living/carbon/human/rival = rival_ref.resolve()
		if(!rival || rival.stat == DEAD || !same_rival(rival_ref, rival))
			if(rival)
				UnregisterSignal(rival, COMSIG_LIVING_DEATH)
			murder_targets -= rival_ref
			continue
		if(!rival.mind || get_dist(H, rival) > 1 || !can_reach_person(H, rival))
			continue
		LAZYADD(near_now, rival_ref)
		if(!fresh_jealousy && (rival_ref in nearby_rivals))
			continue
		if(!chosen || rival_ref == preferred_rival || (chosen != preferred_rival?.resolve() && get_dist(H, rival) < get_dist(H, chosen)))
			chosen = rival
	if(length(murder_targets))
		H.add_stress(/datum/stressevent/yandere_murder_intent)
	else
		H.remove_stress(/datum/stressevent/yandere_murder_intent)
	nearby_rivals = near_now
	preferred_rival = null
	fresh_jealousy = FALSE
	return chosen

/datum/stressevent/yandere_murder_intent
	timer = 2 MINUTES
	stressadd = 4
	desc = span_red("那个人还活着……妒火烧得我片刻不得安宁。")

/datum/stressevent/yandere_vengeance
	timer = 10 MINUTES
	stressadd = -10
	desc = span_green("夺走我挚爱的人死了，我的心里无比畅快。")

#undef COMSIG_YANDERE_KISS
#undef COMSIG_YANDERE_BETRAYAL
#undef YANDERE_AFFECTION_INTERVAL
#undef YANDERE_BREAKDOWN_DURATION
