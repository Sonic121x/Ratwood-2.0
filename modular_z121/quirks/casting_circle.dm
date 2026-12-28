#define TRAIT_Z121_CASTING_CIRCLE "施法法阵"
#define COMSIG_Z121_CASTING_CIRCLE_START "z121_casting_circle_start"
#define COMSIG_Z121_CASTING_CIRCLE_END "z121_casting_circle_end"
#define Z121_CIRCLE_STEPS 64
#define Z121_CIRCLE_FINISH_TIME (0.2 SECONDS)

/datum/quirk/z121_casting_circle
	name = "施法法阵"
	desc = "引导法术时，脚下会逐笔展开一道五格见方的法阵，蓄满时合拢。主法相各有阵式，其他法术显现骨白朱砂阵。"
	custom_text = "我开始引导法术，脚下便像有一支看不见的笔，勾出仪式的轮廓。"
	point_cost = 0
	triumph_cost = 0
	added_traits = list(TRAIT_Z121_CASTING_CIRCLE)

/datum/quirk/z121_casting_circle/proc/register_trait()
	GLOB.roguetraits[TRAIT_Z121_CASTING_CIRCLE] = custom_text
	RegisterSignal(SSdcs, COMSIG_ATOM_ADD_TRAIT, PROC_REF(on_trait_added))

/datum/quirk/z121_casting_circle/proc/on_trait_added(datum/source, mob/living/carbon/human/holder, trait)
	SIGNAL_HANDLER
	if(trait == TRAIT_Z121_CASTING_CIRCLE && ishuman(holder))
		holder.AddComponent(/datum/component/z121_casting_circle)

/datum/component/z121_casting_circle
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/obj/effect/z121_casting_circle/circle
	var/datum/active_spell
	var/clear_at = 0
	var/inscription_started_at
	var/inscription_duration = 0
	var/static/list/icons_by_aspect = list(
		/datum/magic_aspect/pyromancy = 'modular_z121/quirks/casting_circle/pyromancy.dmi',
		/datum/magic_aspect/cryomancy = 'modular_z121/quirks/casting_circle/cryomancy.dmi',
		/datum/magic_aspect/fulgurmancy = 'modular_z121/quirks/casting_circle/fulgurmancy.dmi',
		/datum/magic_aspect/geomancy = 'modular_z121/quirks/casting_circle/geomancy.dmi',
		/datum/magic_aspect/kinesis = 'modular_z121/quirks/casting_circle/kinesis.dmi',
		/datum/magic_aspect/telomancy = 'modular_z121/quirks/casting_circle/telomancy.dmi',
		/datum/magic_aspect/ferramancy = 'modular_z121/quirks/casting_circle/ferramancy.dmi',
		/datum/magic_aspect/battlewardry = 'modular_z121/quirks/casting_circle/battlewardry.dmi',
		/datum/magic_aspect/augmentation = 'modular_z121/quirks/casting_circle/augmentation.dmi',
		/datum/magic_aspect/z121_spatial = 'modular_z121/quirks/casting_circle/z121_spatial.dmi',
		/datum/magic_aspect/z121_fulu = 'modular_z121/quirks/casting_circle/z121_fulu.dmi',
	)

/datum/component/z121_casting_circle/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/z121_casting_circle/RegisterWithParent()
	var/mob/living/carbon/human/holder = parent
	RegisterSignal(holder, SIGNAL_REMOVETRAIT(TRAIT_Z121_CASTING_CIRCLE), PROC_REF(on_trait_removed))
	RegisterSignal(holder, COMSIG_Z121_CASTING_CIRCLE_START, PROC_REF(on_charge_started))
	RegisterSignal(holder, COMSIG_Z121_CASTING_CIRCLE_END, PROC_REF(on_charge_ended))
	RegisterSignal(holder, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH), PROC_REF(clear_circle))
	if(holder.client)
		on_charge_started(holder)

/datum/component/z121_casting_circle/UnregisterFromParent()
	var/mob/living/carbon/human/holder = parent
	UnregisterSignal(holder, list(SIGNAL_REMOVETRAIT(TRAIT_Z121_CASTING_CIRCLE), COMSIG_Z121_CASTING_CIRCLE_START, COMSIG_Z121_CASTING_CIRCLE_END, COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH))
	clear_circle()

/datum/component/z121_casting_circle/proc/on_trait_removed()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/z121_casting_circle/proc/clear_circle()
	SIGNAL_HANDLER
	active_spell = null
	inscription_duration = 0
	clear_at = 0
	STOP_PROCESSING(SSmousecharge, src)
	if(circle)
		var/mob/living/carbon/human/holder = parent
		holder.vis_contents -= circle
		QDEL_NULL(circle)

// 在引导开始时挂上不可点击的阵纹，随角色移动；仅有在场法阵参与进度处理。
/datum/component/z121_casting_circle/proc/on_charge_started(mob/living/carbon/human/holder, legacy_start = FALSE)
	SIGNAL_HANDLER
	var/datum/spell = channeling_spell(holder)
	if(!spell || spell == active_spell)
		return
	var/datum/action/cooldown/spell/modern = spell
	var/aspect
	if(istype(modern))
		aspect = modern.source_aspect
	else
		var/obj/effect/proc_holder/spell/legacy = spell
		aspect = legacy.source_aspect
	show_circle(spell, aspect)
	update_progress(holder, legacy_start)

/datum/component/z121_casting_circle/proc/show_circle(datum/spell, aspect)
	active_spell = spell
	inscription_duration = 0
	clear_at = 0
	if(!circle)
		var/mob/living/carbon/human/holder = parent
		circle = new(null)
		holder.vis_contents += circle
		START_PROCESSING(SSmousecharge, src)
	if(istype(spell, /datum/action/cooldown/spell/chrono/warden) || istype(spell, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden))
		circle.icon = 'modular_z121/spells/chronomancy/warden_circle.dmi'
	else if(istype(spell, /datum/action/cooldown/spell/chrono/attune))
		var/datum/component/chronomancy/C = parent.GetComponent(/datum/component/chronomancy)
		circle.icon = C?.mage ? 'modular_z121/spells/chronomancy/mage_circle.dmi' : 'modular_z121/spells/chronomancy/warden_circle.dmi'
	else if(istype(spell, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow))
		var/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow/regenerate = spell
		if(istype(regenerate.parent_spell, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden))
			circle.icon = 'modular_z121/spells/chronomancy/warden_circle.dmi'
		else
			circle.icon = 'modular_z121/spells/chronomancy/mage_circle.dmi'
	else if(istype(spell, /datum/action/cooldown/spell/chrono) || istype(spell, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow))
		circle.icon = 'modular_z121/spells/chronomancy/mage_circle.dmi'
	else
		circle.icon = icons_by_aspect[aspect] || initial(circle.icon)
	circle.set_step(0)

/datum/component/z121_casting_circle/proc/start_inscription(datum/action/cooldown/spell/z121_fulu/formula, duration)
	show_circle(formula, formula.source_aspect)
	inscription_started_at = world.time
	inscription_duration = max(1, duration)

/datum/component/z121_casting_circle/proc/on_charge_ended(datum/source, datum/spell, complete = FALSE)
	SIGNAL_HANDLER
	if(!active_spell || spell != active_spell)
		return
	if(!complete)
		clear_circle()
		return
	circle.set_step(Z121_CIRCLE_STEPS)
	active_spell = null
	// 松键或画符完成可能与合阵同刻，给最后一笔留出提亮和回落的时间。
	clear_at = world.time + Z121_CIRCLE_FINISH_TIME

/datum/component/z121_casting_circle/process(seconds_per_tick)
	if(clear_at)
		if(world.time >= clear_at)
			clear_circle()
		return
	if(QDELETED(active_spell))
		clear_circle()
		return
	if(inscription_duration)
		// 最后一笔由画符动作确认落成，避免读条末刻被打断时仍然合印。
		var/fraction = (world.time - inscription_started_at) / inscription_duration
		circle.set_step(clamp(floor(fraction * Z121_CIRCLE_STEPS), 0, Z121_CIRCLE_STEPS - 1))
		return
	if(active_spell != channeling_spell(parent))
		clear_circle()
		return
	update_progress(parent)

/datum/component/z121_casting_circle/proc/update_progress(mob/living/carbon/human/holder, legacy_start = FALSE)
	var/datum/action/cooldown/spell/spell = active_spell
	var/fraction
	if(istype(spell))
		// 与原生蓄力指针使用同一个最终时长和延迟补偿；速发、地脉与超魔已计入。
		var/elapsed = world.time - spell.charge_started_at
		if(spell.charge_started_realtime)
			elapsed = max(elapsed, REALTIMEOFDAY - spell.charge_started_realtime)
		fraction = spell.fully_charged ? 1 : elapsed / spell.charge_target_time
	else
		// 原版在 on_charge_start 返回后才清空上一轮的 chargedprog。
		fraction = legacy_start ? 0 : holder.client.chargedprog / 100
	circle.set_step(clamp(floor(fraction * Z121_CIRCLE_STEPS), 0, Z121_CIRCLE_STEPS))

/datum/component/z121_casting_circle/proc/channeling_spell(mob/living/carbon/human/holder)
	if(!holder.client || holder.stat == DEAD)
		return null
	var/datum/action/cooldown/spell/spell = holder.channeling_spell
	if(!QDELETED(spell) && spell.currently_charging)
		if(spell.owner != holder || spell.charge_target_time <= 0)
			return null
		return spell
	if(!holder.client.charging || holder.used_intent != holder.mmb_intent || !istype(holder.used_intent, /datum/intent/spell))
		return null
	var/obj/effect/proc_holder/spell/legacy = holder.ranged_ability
	if(istype(legacy) && !QDELETED(legacy))
		return legacy

// 鼠标路径返回时才确定最终蓄力时长；do_after 路径则先设置时长，再应用蓄力意图。
/datum/action/cooldown/spell/start_casting(client/source, atom/_target, turf/location, control, params)
	. = ..()
	if(currently_charging && owner)
		SEND_SIGNAL(owner, COMSIG_Z121_CASTING_CIRCLE_START)

/datum/action/cooldown/spell/apply_charge_intent()
	. = ..()
	if(currently_charging && owner)
		SEND_SIGNAL(owner, COMSIG_Z121_CASTING_CIRCLE_START)

/datum/action/cooldown/spell/end_charging()
	if(owner)
		SEND_SIGNAL(owner, COMSIG_Z121_CASTING_CIRCLE_END, src)
	return ..()

/datum/action/cooldown/spell/on_end_charge(success, quiet = FALSE)
	if(success && owner)
		SEND_SIGNAL(owner, COMSIG_Z121_CASTING_CIRCLE_END, src, TRUE)
	return ..()

/datum/intent/spell/on_charge_start()
	. = ..()
	if(mastermob)
		SEND_SIGNAL(mastermob, COMSIG_Z121_CASTING_CIRCLE_START, TRUE)

/datum/intent/spell/on_mouse_up()
	// 满蓄时原版会调用此处停止循环音；按键仍按住时，完整法阵应继续显示。
	var/client/controller = mastermob?.client
	if(controller && !(controller.charging && controller.doneset))
		// stop_attack 在通知意图前会清空百分比，但本轮的原生进度和蓄满标志仍在。
		var/complete = controller.doneset || (controller.goal > 0 && controller.progress >= controller.goal)
		SEND_SIGNAL(mastermob, COMSIG_Z121_CASTING_CIRCLE_END, mastermob.ranged_ability, complete)
	return ..()

/obj/effect/z121_casting_circle
	name = "施法法阵"
	icon = 'modular_z121/quirks/casting_circle/circle_160.dmi'
	icon_state = "circle"
	pixel_x = -64
	pixel_y = -64
	alpha = 0
	plane = FLOOR_PLANE
	layer = SIGIL_LAYER
	vis_flags = NONE
	appearance_flags = RESET_COLOR | RESET_TRANSFORM
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	density = FALSE
	var/reveal_step = 0
	var/has_flashed = FALSE

/obj/effect/z121_casting_circle/proc/set_step(step)
	if(step == reveal_step)
		return
	reveal_step = step
	alpha = step ? 255 : 0
	if(!step)
		// 连续施法可能在上一轮淡回原色前复用法阵。
		animate(src)
		color = initial(color)
		has_flashed = FALSE
		filters = null
		return
	if(step == Z121_CIRCLE_STEPS)
		filters = null
		if(!has_flashed)
			has_flashed = TRUE
			color = color_matrix_lightness(0.25)
			animate(src, color = color_matrix_identity(), time = Z121_CIRCLE_FINISH_TIME)
		return
	// 所有法相共用逐笔展开的遮罩，每档仅解码一次。
	var/static/list/masks = list()
	var/state = "phase_[step]"
	if(!masks[state])
		masks[state] = icon('modular_z121/quirks/casting_circle/reveal.dmi', state)
	filters = filter(type = "alpha", icon = masks[state])

#undef TRAIT_Z121_CASTING_CIRCLE
#undef COMSIG_Z121_CASTING_CIRCLE_START
#undef COMSIG_Z121_CASTING_CIRCLE_END
#undef Z121_CIRCLE_STEPS
#undef Z121_CIRCLE_FINISH_TIME
