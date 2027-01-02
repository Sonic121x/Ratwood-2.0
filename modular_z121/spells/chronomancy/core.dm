#define TRAIT_TIME_WARDEN "时空守卫"
#define CHRONO_ICON 'modular_z121/spells/chronomancy/chronomancy.dmi'
#define CHRONO_ECHO_MAX 3
#define CHRONO_WALL_MAX 5
#define CHRONO_WELL_RADIUS 4
#define CHRONO_ECHO_LIFETIME (30 SECONDS)
#define CHRONO_ECHO_COOLDOWN (4 SECONDS)
#define CHRONO_ECHO_SHOT_MULT 0.5
#define CHRONO_ECHO_SLASH_MULT 0.8
#define CHRONO_WEAVE_MULT 1.2
#define CHRONO_WEAVE_COOLDOWN (2 SECONDS)
#define CHRONO_PASSIVE_NONE 0
#define CHRONO_PASSIVE_SHOT 1
#define CHRONO_PASSIVE_SLASH 2

GLOBAL_DATUM_INIT(time_warden_traits, /datum/time_warden_traits, new)

/proc/chrono_is_ascendant_faith(mob/living/carbon/human/H)
	if(!ishuman(H))
		return FALSE
	return istype(H.patron, /datum/patron/inhumen)

/datum/time_warden_traits/proc/register()
	GLOB.roguetraits[TRAIT_TIME_WARDEN] = "你可以在时空守卫菜单中查看悖论、时空造物、所学技艺与当前回合信息。"
	RegisterSignal(SSdcs, COMSIG_ATOM_ADD_TRAIT, PROC_REF(grant_menu))

/datum/time_warden_traits/proc/grant_menu(datum/source, mob/living/carbon/human/H, trait)
	SIGNAL_HANDLER
	if(trait == TRAIT_TIME_WARDEN && ishuman(H))
		H.LoadComponent(/datum/component/chronomancy)

/mob/living/carbon/get_status_tab_items()
	. = ..()
	var/list/items = get_chrono_status_items()
	if(length(items))
		. += items

/mob/living/carbon/proc/get_chrono_status_items()
	if(!HAS_TRAIT(src, TRAIT_TIME_WARDEN))
		return list()
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(!C)
		return list()
	C.refresh()
	var/list/items = list()
	var/cap = C.paradox_cap()
	var/percent = C.paradox_percent()
	var/status = percent >= 100 ? "崩溃" : (percent >= 90 ? "濒临崩溃" : (percent >= 70 ? "不稳定" : "稳定"))
	items += "时空专修：[C.specialty || "尚未专修"]"
	items += "悖论：[C.paradox]/[cap]（[round(percent)]% · [status]）"
	items += "意志加成：悖论上限 +[C.will_paradox_bonus()]（超出 10 的每点意志 +10）"
	items += "自然恢复：[C.paradox_regen_rate()]/秒"
	var/hunt_line = C.hunt_status()
	if(hunt_line)
		items += hunt_line
	if(!C.hunt_disabled && C.assignment)
		items += C.side_status()
	if(C.mage)
		items += "维持中的物质屏障：[length(C.walls)] 道（具现 [C.count_summoned_walls()]/[CHRONO_WALL_MAX]）"
	else
		var/primed_text = "无"
		if(C.primed)
			primed_text = "[C.primed.name]（剩余 [DisplayTimeText(max(0, C.prime_until - world.time), chinese = TRUE)]）"
		items += "残影：[length(C.echoes)]/[CHRONO_ECHO_MAX] · 猎犬：[length(C.dogs)]/2 · 就绪武技：[primed_text]"
		var/stance_text = "未启用"
		if(C.passive_mode == CHRONO_PASSIVE_SHOT)
			stance_text = "螺旋射击"
		else if(C.passive_mode == CHRONO_PASSIVE_SLASH)
			stance_text = "螺旋斩击"
		items += "残影姿态：[stance_text]"
	if(islist(C.attuned_allies))
		var/mines = 0
		for(var/obj/structure/chrono_mine/M in C.fields)
			mines++
		items += "空间地雷：[mines] 枚 · 时空同调：[length(C.attuned_allies)]/2 · 上限 [C.full_paradox_cap()] −[20 * length(C.attuned_allies)]%"
	return items

/mob/living/carbon/human/proc/chrono_status()
	set category = "时空守卫"
	set name = "查看时空状态"
	if(!HAS_TRAIT(src, TRAIT_TIME_WARDEN))
		return
	return

/datum/component/chronomancy
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/mage = FALSE
	var/material_path = FALSE
	var/hound_path = FALSE
	var/datum/action/cooldown/chrono_hunt_command/hound_command
	var/specialty
	var/paradox = 0
	var/paradox_max = 100
	var/paradox_regen_bonus = 0
	var/hunt_completed = FALSE
	var/hunt_disabled = FALSE
	var/recover_at = 0
	var/busy = FALSE
	var/list/echoes = list()
	var/list/walls = list()
	var/list/dogs = list()
	var/list/fields = list()
	var/list/echo_cooldowns = list()
	var/list/repeat_participants = list()
	var/datum/time_combo_listener/weapon_listener
	var/mob/living/prey
	var/weaving = 0
	var/passive_mode = CHRONO_PASSIVE_NONE
	var/datum/action/cooldown/spell/chrono/warden/primed
	var/primed_bow = FALSE
	var/prime_until = 0
	var/obj/item/bound
	var/remaining = 0
	var/mob/living/auto_prey
	var/mob/living/recalled_attacker
	var/auto_recall_until = 0
	var/clearing = FALSE
	var/next_paradox_fx = 0
	var/paradox_heartbeat_armed = TRUE
	var/next_paradox_heartbeat = 0
	var/next_singularity_sound = 0
	var/next_impact_sound = 0
	var/next_wall_sound = 0

/datum/component/chronomancy/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/chronomancy/RegisterWithParent()
	var/mob/living/carbon/human/H = parent
	main_case = new(src)
	side_case = new(src, TRUE)
	hunt_disabled = chrono_is_ascendant_faith(H)
	H.AddElement(/datum/element/relay_attackers)
	RegisterSignal(H, SIGNAL_REMOVETRAIT(TRAIT_TIME_WARDEN), PROC_REF(lost))
	RegisterSignal(H, COMSIG_LIVING_DEATH, PROC_REF(clear_time))
	RegisterSignal(H, COMSIG_MOVABLE_MOVED, PROC_REF(prune))
	RegisterSignal(H, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(owner_attacked))
	RegisterSignal(H, COMSIG_ITEM_EQUIPPED, PROC_REF(owner_equipped))
	RegisterSignal(H, COMSIG_MOB_ITEM_ATTACK, PROC_REF(established_swing))
	START_PROCESSING(SSobj, src)
	add_verb(H, /mob/living/carbon/human/proc/chrono_status)
	if(!hunt_disabled)
		add_verb(H, /mob/living/carbon/human/proc/chrono_requisition)
		add_verb(H, /mob/living/carbon/human/proc/chrono_hunt_retrieve)
	sync_faith_policy()

/datum/component/chronomancy/proc/sync_faith_policy()
	var/mob/living/carbon/human/H = parent
	if(!ishuman(H) || !chrono_is_ascendant_faith(H))
		return
	hunt_disabled = TRUE
	return_gems()
	remove_verb(H, /mob/living/carbon/human/proc/chrono_requisition)
	main_case.release_hunt()
	side_case.release_hunt()
	hunt_stage = 0
	hunt_completed = FALSE
	paradox_regen_bonus = 0
	paradox_max = paradox_base_cap()
	remove_verb(H, /mob/living/carbon/human/proc/chrono_hunt_retrieve)
	for(var/obj/item/chrono_hunt_writ/W in H.get_contents())
		if(!QDELETED(W))
			qdel(W)

/datum/component/chronomancy/proc/lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/chronomancy/UnregisterFromParent()
	STOP_PROCESSING(SSobj, src)
	UnregisterSignal(parent, list(SIGNAL_REMOVETRAIT(TRAIT_TIME_WARDEN), COMSIG_LIVING_DEATH, COMSIG_MOVABLE_MOVED, COMSIG_ATOM_WAS_ATTACKED, COMSIG_ITEM_EQUIPPED, COMSIG_MOB_ITEM_ATTACK))
	remove_verb(parent, /mob/living/carbon/human/proc/chrono_requisition)
	QDEL_NULL(hound_command)
	clear_time()
	QDEL_NULL(main_case)
	QDEL_NULL(side_case)
	remove_verb(parent, /mob/living/carbon/human/proc/chrono_status)
	remove_verb(parent, /mob/living/carbon/human/proc/chrono_hunt_retrieve)

/datum/component/chronomancy/proc/clear_time()
	SIGNAL_HANDLER
	if(clearing)
		return
	clearing = TRUE
	return_gems()
	quartermaster = null
	clear_attunements()
	disarm()
	prey = null
	auto_prey = null
	recalled_attacker = null
	auto_recall_until = 0
	passive_mode = CHRONO_PASSIVE_NONE
	weaving = 0
	var/mob/living/carbon/human/H = parent
	if(H && !QDELETED(H))
		clear_component_statuses(H)
	for(var/atom/movable/A in echoes + walls + dogs + fields)
		qdel(A)
	echoes.Cut()
	walls.Cut()
	dogs.Cut()
	fields.Cut()
	echo_cooldowns.Cut()
	repeat_participants.Cut()
	if(weapon_listener)
		qdel(weapon_listener)
		weapon_listener = null
	clearing = FALSE

/// 上游 mind.rebuild_action_order() 按 spell_list 重排时不会保留 keep_at_end 动作的位置，
/// 这里在模块内把置底动作重新收拢到动作栏末尾，避免修改非本模块维护的 code/datums/mind.dm。
/datum/component/chronomancy/proc/refresh_pinned_actions()
	var/mob/living/carbon/human/H = parent
	if(!ishuman(H) || !length(H.actions))
		return
	var/list/expected = list()
	var/list/pinned = list()
	for(var/datum/action/A as anything in H.actions)
		if(A.keep_at_end)
			pinned += A
		else
			expected += A
	if(!length(pinned))
		return
	expected += pinned
	var/changed = FALSE
	for(var/i in 1 to length(H.actions))
		if(H.actions[i] != expected[i])
			changed = TRUE
			break
	if(!changed)
		return
	H.actions = expected
	if(H.mind)
		H.mind.sync_spell_list_to_actions()
	H.update_action_buttons()

/datum/component/chronomancy/proc/prune()
	SIGNAL_HANDLER
	sync_dust_focus()
	var/mob/living/carbon/human/H = parent
	if(ishuman(H))
		main_case?.hunt_check_arrival(H)
		side_case?.hunt_check_arrival(H)
	if(!length(echoes))
		return
	for(var/obj/structure/time_echo/E in echoes.Copy())
		if(QDELETED(E) || !isturf(H.loc) || E.z != H.z || get_dist(H, E) > 7)
			qdel(E)
	update_presence_statuses()

/datum/component/chronomancy/process()
	refresh()
	refresh_echo_brightness()
	var/mob/living/carbon/human/H = parent
	if(H)
		for(var/datum/action/A in H.actions)
			if(istype(A, /datum/action/cooldown/spell/chrono/attune))
				var/datum/action/cooldown/spell/chrono/attune/link_spell = A
				link_spell.sync_release_mode()
			if(istype(A, /datum/action/cooldown/spell/chrono) || istype(A, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow))
				A.build_all_button_icons(UPDATE_BUTTON_STATUS)
	if(paradox_percent() >= 80 && world.time >= next_paradox_fx)
		time_fx(parent, "paradox")
		next_paradox_fx = world.time + 2 SECONDS
	sync_weapon_watch()
	main_case.hunt_tick()
	side_case.hunt_tick()
	refresh_pinned_actions()
	if(H.client?.stat_tab == "时空守卫" && H.client.stat_panel?.is_ready())
		H.client.stat_panel.send_message("chrono_status", H.get_chrono_status_items())

/datum/component/chronomancy/proc/refresh()
	sync_dust_focus()
	paradox = min(paradox, paradox_cap())
	if(!busy && paradox && world.time >= recover_at)
		var/ticks = 1 + FLOOR((world.time - recover_at) / 10, 1)
		paradox = max(0, paradox - ticks * paradox_regen_rate())
		recover_at += ticks * 10
	if(paradox_percent() <= 75)
		paradox_heartbeat_armed = TRUE
	if(primed)
		if(prime_until <= world.time)
			to_chat(parent, span_warning("[primed.name]的准备时间已结束。"))
			disarm()
		else
			var/mob/living/carbon/human/H = parent
			if(QDELETED(bound) || bound.loc != parent || H.get_active_held_item() != bound)
				disarm()
			else if(primed.requires_echo && !length(echoes))
				disarm()

/datum/component/chronomancy/proc/track(list/group, atom/movable/created)
	group += created
	RegisterSignal(created, COMSIG_PARENT_QDELETING, PROC_REF(forget))
	update_presence_statuses()

/datum/component/chronomancy/proc/forget(atom/movable/created)
	SIGNAL_HANDLER
	fields -= created
	walls -= created
	dogs -= created
	echoes -= created
	echo_cooldowns -= created
	repeat_participants -= created
	update_presence_statuses()

/datum/component/chronomancy/proc/count_summoned_walls()
	var/count = 0
	for(var/obj/structure/time_wall/W in walls)
		if(!QDELETED(W) && W.summoned)
			count++
	return count

/datum/component/chronomancy/proc/owner_attacked(datum/source, atom/attacker, damage)
	SIGNAL_HANDLER
	if(clearing || !length(dogs) || !isliving(attacker))
		return
	var/mob/living/carbon/human/H = parent
	if(!H || H.stat == DEAD || !H.cmode)
		return
	var/mob/living/A = attacker
	if(A == H || (A in dogs))
		return
	if(recalled_attacker && world.time >= auto_recall_until)
		recalled_attacker = null
	if(recalled_attacker && A == recalled_attacker)
		return
	if(recalled_attacker && A != recalled_attacker)
		recalled_attacker = null
	auto_prey = A

/datum/component/chronomancy/proc/owner_equipped(datum/source, obj/item/equipped, slot)
	SIGNAL_HANDLER
	sync_weapon_watch()

/datum/component/chronomancy/proc/paradox_base_cap()
	return mage ? 200 : 100

/datum/component/chronomancy/proc/paradox_base_regen()
	return 2

/datum/component/chronomancy/proc/will_paradox_bonus()
	var/mob/living/H = parent
	return max(0, H.STAWIL - 10) * 10

/datum/component/chronomancy/proc/full_paradox_cap()
	var/base = paradox_base_cap()
	return clamp(paradox_max, base, base + 50) + will_paradox_bonus()

/datum/component/chronomancy/proc/paradox_cap(extra_links = 0)
	return round(full_paradox_cap() * (100 - 20 * (length(attuned_allies) + extra_links)) / 100)

/datum/component/chronomancy/proc/paradox_percent(value = null)
	return 100 * (isnull(value) ? paradox : value) / paradox_cap()

/datum/component/chronomancy/proc/paradox_regen_rate()
	var/rate = paradox_base_regen() + paradox_regen_bonus
	var/mob/living/carbon/human/H = parent
	if(ishuman(H) && istype(H.wear_ring, /obj/item/clothing/ring/homeward))
		rate *= 1.25
	return rate

/datum/component/chronomancy/proc/change(amount)
	if(!amount)
		return
	var/cap = paradox_cap()
	var/old = paradox
	paradox = clamp(paradox + amount, 0, cap)
	if(amount > 0)
		recover_at = world.time + (mage ? 100 : 50)
	var/percent = paradox_percent()
	var/previous = paradox_percent(old)
	if((old < cap && paradox >= cap) || (previous < 70 && percent >= 70))
		to_chat(parent, span_warning("耳边响起无数个自己的低语，眼前的现实正在崩解！"))
	if(percent <= 75)
		paradox_heartbeat_armed = TRUE
	if(previous < 80 && percent >= 80)
		time_fx(parent, "paradox")
		next_paradox_fx = world.time + 2 SECONDS
		if(paradox_heartbeat_armed && world.time >= next_paradox_heartbeat)
			paradox_heartbeat_armed = FALSE
			next_paradox_heartbeat = world.time + 8 SECONDS
			var/mob/living/carbon/human/listener = parent
			listener.playsound_local(get_turf(listener), 'sound/magic/heartbeat.ogg', 50, TRUE)

/datum/action/cooldown/spell/chrono
	sound = null
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	invocation_type = INVOCATION_SHOUT
	weapon_cast_penalized = TRUE
	button_icon = 'modular_z121/spells/chronomancy/chronomancy.dmi'
	aim_assist = FALSE
	primary_resource_type = SPELL_COST_ENERGY
	primary_resource_cost = 14
	associated_skill = /datum/skill/magic/arcane
	cooldown_time = 10 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	var/strain = 12
	var/paradox_price = null

/datum/action/cooldown/spell/chrono/proc/update_chrono_mode_label(atom/movable/screen/movable/action_button/button, mode_text, text_color = "#dce7f5")
	if(!button)
		return
	var/atom/movable/screen/arc_maptext_holder/label
	for(var/atom/movable/screen/arc_maptext_holder/existing in button.vis_contents)
		label = existing
		break
	if(!label)
		label = new(button)
		button.vis_contents.Add(label)
	label.maptext = MAPTEXT("[mode_text]")
	label.maptext_x = 1
	label.maptext_y = 0
	label.color = text_color

/datum/action/cooldown/spell/chrono/get_adjusted_cost(base_cost)
	var/datum/component/chronomancy/C = owner?.GetComponent(/datum/component/chronomancy)
	var/p = isnum(paradox_price) ? paradox_price : C?.paradox
	var/percent = C ? C.paradox_percent(p) : 0
	return ..(base_cost * (percent >= 90 ? 1.3 : (percent >= 70 ? 1.15 : 1)))

/datum/component/chronomancy/proc/can_spend_paradox(amount, feedback = FALSE, extra_links = 0)
	if(amount <= 0)
		return TRUE
	var/space = paradox_cap(extra_links) - paradox
	if(amount <= space)
		return TRUE
	if(feedback)
		to_chat(parent, span_warning("时流已经不堪重负。这次需要 [amount] 点余量，只剩 [max(0, space)] 点。"))
	return FALSE

/datum/action/cooldown/spell/chrono/proc/has_paradox_room(datum/component/chronomancy/C, feedback)
	return C && C.can_spend_paradox(strain, feedback)

/datum/action/cooldown/spell/chrono/check_cost(feedback = TRUE)
	var/datum/component/chronomancy/C = owner?.GetComponent(/datum/component/chronomancy)
	. = has_paradox_room(C, feedback) && ..()
	if(!.)
		paradox_price = null

/datum/action/cooldown/spell/chrono/proc/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	return TRUE

// 仰视时从头顶开口选点，俯视时从原生观察视角所在的开口选点。
// 跨层 get_dist 不能用作射程检查，按施法者与落点的水平距离计算。
/datum/action/cooldown/spell/chrono/proc/visible_ground_across_z(mob/living/H, turf/target)
	var/turf/start = get_turf(H)
	if(!allow_cross_z || !start || !target || abs(start.z - target.z) != 1)
		return FALSE
	if(max(abs(start.x - target.x), abs(start.y - target.y)) > cast_range)
		return FALSE
	if(target.density && !istype(src, /datum/action/cooldown/spell/chrono/dust) && !istype(src, /datum/action/cooldown/spell/chrono/crystal))
		return FALSE
	var/turf/eye = get_turf(H.client?.eye)
	var/turf/upper
	var/turf/lower
	if(target.z > start.z)
		lower = start
		upper = GET_TURF_ABOVE(start)
		if(!upper || upper != eye || !isopenspace(upper) || upper.platform_atom_count || !H.can_zTravel(upper, UP, lower))
			return FALSE
		return target in view(cast_range, upper)
	// 直接点透空地时只允许正下方的目标。俯视可从相邻开口向外瞄准。
	lower = eye?.z == target.z ? eye : target
	upper = GET_TURF_ABOVE(lower)
	if(!upper || upper.z != start.z || !isopenspace(upper) || GET_TURF_BELOW(upper) != lower)
		return FALSE
	if(lower == eye && get_dist(start, upper) > 2)
		return FALSE
	if(!(upper in view(cast_range, start)) || !H.can_zTravel(lower, DOWN, upper))
		return FALSE
	return target in view(cast_range, lower)

/datum/action/cooldown/spell/chrono/before_cast(atom/cast_on)
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	if(!has_paradox_room(C, TRUE) || !precast_requirements(H, C, TRUE, cast_on))
		paradox_price = null
		return SPELL_CANCEL_CAST
	if(allow_cross_z)
		var/turf/target = get_turf(cast_on)
		if(target && target.z != H.z && !visible_ground_across_z(H, target))
			to_chat(H, span_warning("我需要透过开口看清相邻楼层的落点。"))
			paradox_price = null
			return SPELL_CANCEL_CAST
	return ..()

/datum/action/cooldown/spell/chrono/on_start_charge()
	. = ..()
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	paradox_price = C?.paradox

/datum/action/cooldown/spell/chrono/on_end_charge(success, quiet = FALSE)
	if(!success)
		paradox_price = null
	return ..()

/datum/action/cooldown/spell/chrono/cancel_casting(voluntary = FALSE, cost_mult_override = 0)
	paradox_price = null
	return ..()

/datum/action/cooldown/spell/chrono/after_cast(atom/cast_on)
	paradox_price = null
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	if(C)
		C.refresh_echo_brightness()
	if(H)
		for(var/datum/action/A in H.actions)
			if(istype(A, /datum/action/cooldown/spell/chrono) || istype(A, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow))
				A.build_all_button_icons(UPDATE_BUTTON_STATUS)
	return ..()

/datum/action/cooldown/spell/chrono/get_spell_statistics(mob/living/user)
	. = ..()
	if(istype(src, /datum/action/cooldown/spell/chrono/stabilize))
		. += span_info("悖论增加：0，成功时清空现有悖论")
		return
	. += "悖论增加：[strain]"

/datum/action/cooldown/spell/chrono/can_cast_spell(feedback = TRUE)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	if(!C)
		return FALSE
	if(C.busy)
		if(feedback)
			to_chat(H, span_warning("正在引导另一项时空技艺。"))
		return FALSE
	if(!has_paradox_room(C, feedback))
		return FALSE
	return precast_requirements(H, C, feedback, null)

/datum/action/cooldown/spell/chrono/cast(atom/cast_on)
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || C.busy || !isturf(H.loc) || (click_to_activate && !isturf(cast_on) && !isturf(cast_on?.loc)) || !HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		paradox_price = null
		return FALSE
	C.refresh()
	if(!has_paradox_room(C, TRUE))
		paradox_price = null
		return FALSE
	var/turf/aim = get_turf(cast_on)
	if(click_to_activate)
		var/aim_ok
		if(aim && aim.z != H.z)
			aim_ok = visible_ground_across_z(H, aim)
		else if(istype(src, /datum/action/cooldown/spell/chrono/bolt) || istype(src, /datum/action/cooldown/spell/chrono/ashes))
			aim_ok = aim && aim.z == H.z && get_dist(H, aim) <= cast_range && aim != get_turf(H)
		else if(allow_cross_z || istype(src, /datum/action/cooldown/spell/chrono/wall) || istype(src, /datum/action/cooldown/spell/chrono/stabilize) || istype(src, /datum/action/cooldown/spell/chrono/repel) || istype(src, /datum/action/cooldown/spell/chrono/warden/mine))
			// 定点法术看落点，落点周围的扩散仍由各自的遮挡规则决定。
			aim_ok = chrono_visible_tile(H, aim, cast_range) && (!aim.density || istype(src, /datum/action/cooldown/spell/chrono/dust) || istype(src, /datum/action/cooldown/spell/chrono/crystal))
		else if(istype(src, /datum/action/cooldown/spell/chrono/reverse) || istype(src, /datum/action/cooldown/spell/chrono/dust))
			aim_ok = aim != get_turf(H) && chrono_visible_tile(H, aim, cast_range)
		else
			aim_ok = aim && !aim.density && time_clear(H, aim, cast_range)
		if(!aim_ok)
			to_chat(H, span_warning("目标超出视野或路径受阻。"))
			paradox_price = null
			return FALSE
	var/committed_strain = strain
	C.busy = TRUE
	var/success = perform(H, C, cast_on)
	if(!QDELETED(C))
		C.busy = FALSE
	if(QDELETED(C) || QDELETED(H) || owner != H)
		paradox_price = null
		return FALSE
	if(!success)
		paradox_price = null
		if(!istype(src, /datum/action/cooldown/spell/chrono/wall))
			to_chat(H, span_warning("[name]未能生效，请检查目标或所需装备。"))
		return FALSE
	time_fx(H)
	H.visible_message(span_notice("[H]施展了[name]。"), span_notice("你施展了[name]。"))
	C.change(committed_strain)
	if(committed_strain > 0)
		C.grant_verdict_lingering(H)
	..()
	return TRUE

/datum/action/cooldown/spell/chrono/proc/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	return FALSE

// 定点选取只检查视野和射程，透过窗口或屏障也能选择可见的落点。
/proc/chrono_visible_tile(atom/from, turf/dest, reach)
	var/turf/start = get_turf(from)
	return start && dest && start.z == dest.z && get_dist(start, dest) <= reach && (dest in view(reach, start))

// 需要畅通路径的攻击和扩散仍会被中间的屏障、门窗截断。
/proc/time_clear(atom/from, turf/dest, reach)
	var/turf/start = get_turf(from)
	if(!chrono_visible_tile(start, dest, reach))
		return FALSE
	for(var/turf/T in getline(start, dest))
		if(T == start || T == dest)
			continue
		if(chrono_path_blocked(T))
			return FALSE
	return TRUE

/proc/chrono_path_blocked(turf/T)
	if(!T || T.density)
		return TRUE
	for(var/obj/O in T)
		if(!O.density)
			continue
		if(O.opacity || istype(O, /obj/structure/time_wall) || istype(O, /obj/structure/mineral_door) || istype(O, /obj/structure/roguewindow))
			return TRUE
	return FALSE

/proc/chrono_impact_sound(mob/living/caster, atom/target, kind)
	if(!target || !(kind in list("stab", "blunt", "piercing", "block", "resist")))
		return
	var/datum/component/chronomancy/C = caster?.GetComponent(/datum/component/chronomancy)
	if(C)
		if(world.time < C.next_impact_sound)
			return
		C.next_impact_sound = world.time + 2
	if(kind == "stab")
		playsound(target, pick('sound/combat/hits/pick/genpick (1).ogg', 'sound/combat/hits/pick/genpick (2).ogg'), 45, TRUE)
	else if(kind == "piercing")
		playsound(target, 'sound/combat/hits/bladed/genstab (2).ogg', 42, TRUE)
	else if(kind == "block")
		playsound(target, 'sound/combat/hits/armor/plate_blunt (1).ogg', 40, TRUE)
	else if(kind == "resist")
		playsound(target, 'sound/spellbooks/crystal.ogg', 38, TRUE)
	else
		playsound(target, pick('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg'), 45, TRUE)

// 旁观者沿用近战提示距离。看得见目标的远程施法者也能收到一次命中回报。
/proc/chrono_hit_notice(mob/living/H, mob/living/victim, turf/impact, message, personal, caster_sees)
	var/list/exclude = caster_sees ? list(H) : null
	if(!QDELETED(victim))
		victim.visible_message(span_danger(message), span_userdanger(personal), null, COMBAT_MESSAGE_RANGE, exclude)
	else if(impact)
		impact.visible_message(span_danger(message), null, null, COMBAT_MESSAGE_RANGE, exclude)
	if(caster_sees)
		to_chat(H, span_danger(message))

/proc/time_hit(mob/living/H, mob/living/victim, amount, kind = "blunt", pen = 0, origin = null, wound = null, mob/living/log_attacker = null, effect_name = null, aim_zone = null, blockable_by_shield = TRUE, magical = TRUE)
	if(QDELETED(victim) || victim.stat == DEAD || amount <= 0 || chrono_attuned(H, victim))
		return FALSE
	if(istype(origin, /obj/structure/time_echo) && (kind == "slash" || kind == "残影") && get_dist(origin, victim) > 2)
		return FALSE
	if(!effect_name)
		if(kind == "slash" || kind == "残影" || istype(origin, /obj/structure/time_echo) || istype(H, /obj/structure/time_echo))
			effect_name = "残影斩击"
		else if(kind == "piercing")
			effect_name = "针型聚焦"
		else if(kind == "stab")
			effect_name = "刺击"
		else if(kind == "blunt")
			effect_name = "钝击"
		else
			effect_name = "时空冲击"
	var/atom/movable/attacker = H
	if(isliving(origin))
		attacker = origin
	var/hound_attack = wound == BCLASS_BITE && istype(attacker, /mob/living/simple_animal/time_hound)
	if(kind == "stab" && (!wound || wound == BCLASS_PICK))
		pen = max(0, pen - 1)
	var/turf/impact = get_turf(victim)
	var/down = victim.lying ? "倒地的" : ""
	var/target_text = "[down][victim]"
	var/caster_sees = H?.client && H != victim && (victim in view(7, H))
	var/attack_text = "[attacker]的[effect_name]"
	var/defense
	if(hound_attack)
		var/mob/living/simple_animal/time_hound/dog = attacker
		if(dog.a_intent && (victim.checkmiss(dog) || victim.checkdefense(dog.a_intent, dog)))
			return FALSE
		if(ishuman(victim))
			var/mob/living/carbon/human/defender = victim
			if(defender.check_shields(dog, amount, "猎犬撕咬", MELEE_ATTACK, pen))
				defense = "格挡"
	else if(blockable_by_shield && ishuman(victim) && victim != H)
		var/mob/living/carbon/human/V = victim
		var/obj/projectile/time_attack = new /obj/projectile()
		time_attack.firer = attacker
		time_attack.name = "时空冲击"
		time_attack.damage = amount
		time_attack.flag = kind
		time_attack.armor_penetration = pen
		var/blocked_by_shield = V.check_shields(time_attack, amount, "时空攻击", PROJECTILE_ATTACK, pen)
		qdel(time_attack)
		if(blocked_by_shield)
			defense = "格挡"
	if(!defense && magical && victim.anti_magic_check())
		defense = "抗魔"
	var/def_zone = BODY_ZONE_CHEST
	if(!defense && ishuman(H))
		def_zone = resolve_aimed_zone(check_zone(aim_zone || H.zone_selected), H, victim, 15)
		if(!def_zone)
			defense = "掩体"
	if(defense)
		if(!hound_attack)
			chrono_impact_sound(H, impact, defense == "抗魔" ? "resist" : "block")
		chrono_hit_notice(H, victim, impact, "[attack_text]未能击中[target_text]（[defense]）。", "[attack_text]未能击中我（[defense]）。", caster_sees)
		log_combat(log_attacker || H, victim, effect_name, addition = defense, damtype = kind)
		return FALSE
	var/bclass = wound
	if(!bclass)
		if(kind == "stab")
			bclass = BCLASS_PICK
		else if(kind == "piercing")
			bclass = BCLASS_PIERCE
		else if(kind == "slash")
			bclass = BCLASS_CUT
		else
			bclass = BCLASS_BLUNT
	var/block = victim.run_armor_check(def_zone, kind, armor_penetration = pen, damage = amount, intdamfactor = (kind == "blunt" ? 1.6 : 1), blade_dulling = bclass)
	if(amount > block && (istype(victim, /mob/living/simple_animal/hostile/rogue/chrono_interferer) || istype(victim, /mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission)))
		var/mob/living/hunt_credit = H
		if(!ishuman(hunt_credit) && ishuman(log_attacker))
			hunt_credit = log_attacker
		if(hunt_credit)
			if(istype(victim, /mob/living/simple_animal/hostile/rogue/chrono_interferer))
				var/mob/living/simple_animal/hostile/rogue/chrono_interferer/CI = victim
				CI.record_contribution(hunt_credit)
			else
				var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/K = victim
				K.record_contribution(hunt_credit)
	// 与原生命中提示一致，在结算前记录实际部位，避免致命一击后再读取目标。
	var/limb_hit = victim.check_limb_hit(def_zone)
	var/zone_text = victim.has_limbs && limb_hit ? "的[parse_zone(limb_hit)]" : ""
	var/dealt = victim.apply_damage(amount, BRUTE, def_zone, block)
	var/outcome
	if(dealt && amount > block)
		if(!hound_attack && !wound)
			chrono_impact_sound(H, impact, kind)
	else
		outcome = amount <= block ? "护甲挡下" : "伤害被抵消"
		if(!hound_attack)
			chrono_impact_sound(H, impact, amount <= block ? "block" : "resist")
	var/suffix = outcome ? "（[outcome]）。" : "！"
	chrono_hit_notice(H, victim, impact, "[attack_text]击中了[target_text][zone_text][suffix]", "[attack_text]击中了我[zone_text][suffix]", caster_sees)
	log_combat(log_attacker || H, victim, effect_name, addition = outcome, zone = limb_hit, damtype = kind)
	if(dealt && amount > block && !QDELETED(victim))
		if(iscarbon(victim))
			var/mob/living/carbon/C = victim
			C.get_bodypart(check_zone(def_zone))?.bodypart_attacked_by(bclass, amount - block, H, def_zone, crit_message = TRUE, no_debuff = TRUE)
		else
			victim.simple_woundcritroll(bclass, amount - block, H, def_zone, crit_message = TRUE, ranged = TRUE)
		if(!QDELETED(victim))
			time_fx(victim, "hit")
	return TRUE

// 沿用模块原有一次伤害只结算一次的护盾入口，不改物种伤害流程。
/datum/status_effect/buff/z121_fulu_ward/time_guard
	id = "time_guard"
	duration = 6 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_guard
	remaining = 35
	var/debt = 0

/datum/status_effect/buff/z121_fulu_ward/time_guard/absorb(amount)
	var/part = min(remaining, max(0, amount * 0.5))
	if(part > 0)
		remaining -= part
		qdel(src)
	return part

/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed
	id = "time_debt"
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_delay
	duration = 12 SECONDS
	tick_interval = 0.5 SECONDS
	remaining = 225

/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed/tick()
	if(linked_alert)
		linked_alert.desc = "暂缓 50% · [round(debt, 0.1)] / [initial(remaining)]<br>预计偿还 [round(debt * 0.8, 0.1)] 钝伤（护甲前）<br>剩余 [DisplayTimeText(max(0, duration - world.time), chinese = TRUE)]"

/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed/absorb(amount)
	var/part = min(remaining, max(0, amount * 0.5))
	debt += part
	remaining -= part
	return part

/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed/on_remove()
	..()
	if(debt && !QDELETED(owner) && owner.stat != DEAD)
		var/amount = debt * 0.8
		var/zone = BODY_ZONE_CHEST
		var/blocked = owner.run_armor_check(zone, "blunt", damage = amount, blade_dulling = BCLASS_BLUNT, intdamfactor = BLUNT_DEFAULT_INT_DAMAGEFACTOR)
		to_chat(owner, span_warning("延迟的伤害如期结算！"))
		owner.apply_damage(amount, BRUTE, zone, blocked)

/proc/time_ray_turfs(turf/start, turf/clicked, range = 7)
	var/list/path = list()
	if(!start || !clicked || start.z != clicked.z || start == clicked)
		return path
	var/dx = clicked.x - start.x
	var/dy = clicked.y - start.y
	var/steps = max(abs(dx), abs(dy))
	if(steps <= 0)
		return path
	var/prev_x = start.x
	var/prev_y = start.y
	for(var/i = 1 to range)
		var/tx = start.x + round(dx * i / steps)
		var/ty = start.y + round(dy * i / steps)
		if(tx < 1 || tx > world.maxx || ty < 1 || ty > world.maxy)
			break
		if(tx == prev_x && ty == prev_y)
			continue
		var/turf/T = locate(tx, ty, start.z)
		if(!T)
			break
		path += T
		prev_x = tx
		prev_y = ty
	return path

/proc/time_path_crosses_gravity_well(mob/living/H, list/turfs)
	if(!H || !length(turfs))
		return FALSE
	var/datum/component/chronomancy/chrono = H.GetComponent(/datum/component/chronomancy)
	if(!chrono)
		return FALSE
	for(var/turf/T in turfs)
		if(chrono.gravity_well_covers_turf(H, T))
			return TRUE
	return FALSE

/proc/time_ray(mob/living/H, atom/origin, atom/aim, list/amounts, magic_arrow = FALSE, aim_zone = null, preview = FALSE, arrow_mult = 1, list/landing = null)
	aim_zone = check_zone(aim_zone || (ishuman(H) ? H.zone_selected : null))
	var/turf/start = get_turf(origin)
	var/turf/clicked = get_turf(aim)
	if(!start || !clicked || start.z != clicked.z)
		return FALSE
	var/list/ray_tiles = time_ray_turfs(start, clicked, 7)
	if(!length(ray_tiles))
		return FALSE
	var/hits = 0
	var/step = 0
	var/turf/last = start
	var/list/hit_mobs = list()
	var/list/observation = list()
	var/near_well = FALSE
	var/datum/component/chronomancy/chrono = isliving(H) ? H.GetComponent(/datum/component/chronomancy) : null
	var/datum/z121_fight_wave/chrono/wave
	if(preview)
		wave = new(H, 3)
	for(var/turf/T in ray_tiles)
		if(++step > 7)
			break
		if(!preview && !hits && !magic_arrow && !near_well && chrono && chrono.gravity_well_covers_turf(H, T))
			near_well = TRUE
		time_fx(T, preview ? "warning" : (near_well ? "gravity" : "pulse"), 0, 3, wave)
		if(T.density)
			if(!preview && !magic_arrow)
				chrono_damage_buildings(H, T, 60, "土归土")
			break
		var/blocked = FALSE
		for(var/obj/O in T.contents.Copy())
			if(!O.density || !(O.opacity || istype(O, /obj/structure/time_wall) || istype(O, /obj/structure/mineral_door) || istype(O, /obj/structure/roguewindow)))
				continue
			if(!magic_arrow && istype(O, /obj/structure/time_wall))
				var/obj/structure/time_wall/W = O
				if(!preview)
					W.trigger_burst(H, observation = observation)
				continue
			blocked = TRUE
			break
		if(!preview && !magic_arrow)
			chrono_damage_buildings(H, T, 60, "土归土")
		if(blocked)
			break
		last = T
		if(preview)
			continue
		for(var/mob/living/L in T)
			if(L == H || chrono_attuned(H, L) || L.stat == DEAD || (L in hit_mobs) || (magic_arrow && chrono && (L in chrono.dogs)))
				continue
			hits++
			hit_mobs += L
			var/dmg = amounts[hits]
			var/pen = magic_arrow ? 0 : 2
			if(!magic_arrow && near_well && hits == 1)
				chrono_observe(H, observation)
				dmg += 40
				pen += 1
			if(magic_arrow && !L.mind && istype(L, /mob/living/simple_animal) && !L.GetComponent(/datum/component/precious_creature))
				dmg *= arrow_mult
			var/ray_effect = magic_arrow ? "针型聚焦" : "土归土"
			time_hit(H, L, dmg, magic_arrow ? "piercing" : "stab", pen, origin, null, null, ray_effect, aim_zone)
			if(hits >= 3)
				break
		if(hits >= 3)
			break
	if(landing)
		landing += last
	if(last && !preview)
		start.Beam(last, time = 3)
	return TRUE

// --- 时空技艺提示与持续效果状态 ---
/atom/movable/screen/alert/status_effect/buff/chronomancy/Initialize(mapload)
	. = ..()
	underlays += mutable_appearance('icons/mob/screen_alert.dmi', "buff")

/atom/movable/screen/alert/status_effect/debuff/chronomancy/Initialize(mapload)
	. = ..()
	underlays += mutable_appearance('icons/mob/screen_alert.dmi', "debuff")

/atom/movable/screen/alert/status_effect/buff/chrono_guard
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "并行守护"
	desc = "六秒内下一次受到的伤害由残影分担 50%，最多分担 35 点。"
	icon = CHRONO_ICON
	icon_state = "guard"

/atom/movable/screen/alert/status_effect/buff/chrono_delay
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "延迟伤害"
	desc = "十二秒内暂缓一半伤害，上限 225。结束时以钝伤偿还暂缓值的 80%。"
	icon = CHRONO_ICON
	icon_state = "defer"

/atom/movable/screen/alert/status_effect/buff/chrono_renew
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "时流回响"
	desc = "破碎的时流结界正在逐秒恢复体力、能量与生命。"
	icon = CHRONO_ICON
	icon_state = "renew"

/atom/movable/screen/alert/status_effect/debuff/chrono_drag
	parent_type = /atom/movable/screen/alert/status_effect/debuff/chronomancy
	name = "时滞"
	desc = "时空乱流使我的速度降低 2 点。重复受到时滞只会延长持续时间。"
	icon = CHRONO_ICON
	icon_state = "stop"

/atom/movable/screen/alert/status_effect/buff/chrono_shift_immune
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "位移稳固"
	desc = "两秒内不会被时空牵引或推离。"
	icon = CHRONO_ICON
	icon_state = "tether"

/atom/movable/screen/alert/status_effect/buff/chrono_weave
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "编织战线"
	desc = "十二秒内残影攻击冷却缩短为 2 秒，且伤害提高 20%。"
	icon = CHRONO_ICON
	icon_state = "weave"

/atom/movable/screen/alert/status_effect/buff/chrono_primed
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "武技准备"
	desc = "八秒内以符合条件的武器命中敌人，触发已准备的时空武技。"
	icon = CHRONO_ICON
	icon_state = "focus"

/atom/movable/screen/alert/status_effect/buff/chrono_shot_stance
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "螺旋射击（被动）"
	desc = "射击时或近战命中时，最近的就绪残影射出时空箭。"
	icon = CHRONO_ICON
	icon_state = "helix_arrow"

/atom/movable/screen/alert/status_effect/buff/chrono_slash_stance
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "螺旋斩击（被动）"
	desc = "近战出手或远程命中时，最近的就绪残影追击。"
	icon = CHRONO_ICON
	icon_state = "helix_blade"

/atom/movable/screen/alert/status_effect/buff/chrono_crosscut
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "交错斩击（被动）"
	desc = "持近战武器命中时，就绪残影追加 100% 近战威力斩击；每道残影 4 秒冷却，编织战线期间冷却缩短为 2 秒且伤害 +20%。Shift+G 可切换。"
	icon = CHRONO_ICON
	icon_state = "cross"

/atom/movable/screen/alert/status_effect/buff/chrono_echo_aura
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "时间残影 0/3"
	desc = "场上存在可用于守卫技艺的时间残影；右键点击残影可将其驱散。"
	icon = CHRONO_ICON
	icon_state = "echo"

/atom/movable/screen/alert/status_effect/buff/chrono_barrier_aura
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "物质屏障 0"
	desc = "场上存在由物质法术构筑的屏障。"
	icon = CHRONO_ICON
	icon_state = "wall"

/atom/movable/screen/alert/status_effect/buff/chrono_hound_aura
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "时空猎犬 0/2"
	desc = "场上的时空猎犬听从猎犬指令。"
	icon = CHRONO_ICON
	icon_state = "hound"

/atom/movable/screen/alert/status_effect/debuff/chrono_tethered
	parent_type = /atom/movable/screen/alert/status_effect/debuff/chronomancy
	name = "空间系绳"
	desc = "被空间系绳束缚；离系绳超过三格时，每秒受到三倍距离的凿伤（穿甲 2），单次最多 30。"
	icon = CHRONO_ICON
	icon_state = "tether"

/datum/status_effect/buff/chrono_weave
	id = "chrono_weave"
	duration = 12 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_weave

/datum/status_effect/buff/chrono_primed
	id = "chrono_primed"
	duration = 8 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_primed

/datum/status_effect/buff/chrono_shot_stance
	id = "chrono_shot_stance"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_shot_stance

/datum/status_effect/buff/chrono_slash_stance
	id = "chrono_slash_stance"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_slash_stance

/datum/status_effect/buff/chrono_crosscut
	id = "chrono_crosscut"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_crosscut

/datum/status_effect/buff/chrono_echo_aura
	id = "chrono_echo_aura"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_echo_aura

/datum/status_effect/buff/chrono_barrier_aura
	id = "chrono_barrier_aura"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_barrier_aura

/datum/status_effect/buff/chrono_hound_aura
	id = "chrono_hound_aura"
	duration = -1
	needs_processing = FALSE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_hound_aura

/datum/component/chronomancy/proc/update_presence_statuses()
	if(clearing)
		return
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
	update_presence_status(H, /datum/status_effect/buff/chrono_echo_aura, echoes, "时间残影", CHRONO_ECHO_MAX, "残影 %COUNT% 道 · 右键点击可驱散。")
	update_presence_status(H, /datum/status_effect/buff/chrono_barrier_aura, walls, "物质屏障", null, "场上存在 %COUNT% 道物质屏障。具现 [count_summoned_walls()]/[CHRONO_WALL_MAX]，重构不限数量。")
	update_presence_status(H, /datum/status_effect/buff/chrono_hound_aura, dogs, "时空猎犬", 2, "场上有 %COUNT% 只时空猎犬听从猎犬指令。")

/datum/component/chronomancy/proc/update_presence_status(mob/living/carbon/human/H, status_type, list/group, label, max_count, desc_template)
	if(!length(group))
		H.remove_status_effect(status_type)
		return
	var/datum/status_effect/S = H.has_status_effect(status_type)
	if(!S)
		S = H.apply_status_effect(status_type)
	if(!S)
		return
	if(S.linked_alert)
		var/count = length(group)
		S.linked_alert.name = max_count ? "[label] [count]/[max_count]" : "[label] [count]"
		S.linked_alert.desc = replacetext(desc_template, "%COUNT%", "[count]")

/datum/component/chronomancy/proc/clear_component_statuses(mob/living/carbon/human/H)
	H.remove_status_effect(/datum/status_effect/buff/chrono_dust_focus)
	H.remove_status_effect(/datum/status_effect/buff/chrono_weave)
	H.remove_status_effect(/datum/status_effect/buff/chrono_tempo)
	H.remove_status_effect(/datum/status_effect/buff/chrono_verdict)
	H.remove_status_effect(/datum/status_effect/buff/chrono_primed)
	H.remove_status_effect(/datum/status_effect/buff/chrono_shot_stance)
	H.remove_status_effect(/datum/status_effect/buff/chrono_slash_stance)
	H.remove_status_effect(/datum/status_effect/buff/chrono_crosscut)
	H.remove_status_effect(/datum/status_effect/buff/chrono_echo_aura)
	H.remove_status_effect(/datum/status_effect/buff/chrono_barrier_aura)
	H.remove_status_effect(/datum/status_effect/buff/chrono_hound_aura)
	H.remove_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard)
	H.remove_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed)
	H.remove_status_effect(/datum/status_effect/time_return)
	H.remove_status_effect(/datum/status_effect/debuff/chrono_drag)
	H.remove_status_effect(/datum/status_effect/chrono_shift_immune)
	H.remove_status_effect(/datum/status_effect/buff/z121_spatial_barrier)
