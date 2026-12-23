// 装备动作不进法术目录。先点选再引导，发射成功后由原生施法流程扣费、返能和计时。
/datum/action/cooldown/spell/z121/invoked/lich_soul
	name = "索魂魔咒"
	desc = "手持巫妖法杖，点选七格内可见的敌人，原地引导后释放亡魂。即使对方隐身或躲入墙后，亡魂仍会追踪最多四秒，最远离开发射点十四格。命中造成 60 点钝击伤害，穿透 20% 护甲吸收。需要熟练级奥术。"
	button_icon = 'modular_z121/icon/lichstaff_soul.dmi'
	button_icon_state = "lichstaff_soul"
	spell_tier = 3
	point_cost = 0
	primary_resource_type = SPELL_COST_ENERGY
	primary_resource_cost = 60
	cooldown_time = 30 SECONDS
	charge_time = 1.5 SECONDS
	charge_required = FALSE
	hold_drain = 0
	cast_range = 7
	self_cast_possible = FALSE
	aim_assist = FALSE
	retrigger_after_cooldown = FALSE
	unset_after_click = TRUE
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_MIND | SPELL_REQUIRES_SAME_Z | SPELL_REQUIRES_NO_MOVE
	gesture_required = TRUE
	associated_skill = /datum/skill/magic/arcane
	invocations = list("魂归杖下！")
	invocation_type = "whisper"
	spell_color = GLOW_COLOR_ZIZO
	glow_intensity = GLOW_INTENSITY_MEDIUM
	sound = 'sound/magic/vlightning.ogg'
	var/datum/weakref/channel_staff_ref
	var/obj/effect/spell_rune_under/soul_mark

/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/soul_channel_time()
	if(!owner)
		return charge_time
	if(HAS_TRAIT(owner, TRAIT_SWIFTCAST))
		return 0
	return get_magedex_charge_time() * (HAS_TRAIT(owner, TRAIT_LEYLINE_HASTE) ? 0.75 : 1)

/datum/action/cooldown/spell/z121/invoked/lich_soul/get_spell_statistics(mob/living/user)
	var/duration = soul_channel_time() * (owner ? owner.do_after_coefficent() : 1)
	var/list/stats = list(
		span_info("用鼠标中键点选 [cast_range] 格内的敌人。"),
		span_info("点选后引导：[duration ? DisplayTimeText(duration, chinese = TRUE) : "瞬发"]"),
		span_info("能量消耗：[owner ? get_adjusted_cost(primary_resource_cost) : primary_resource_cost]"),
		span_info("冷却时间：[DisplayTimeText(owner ? get_adjusted_cooldown() : cooldown_time, chinese = TRUE)]"),
	)
	var/remaining = remaining_cooldown()
	if(remaining > 0)
		stats += span_warning("剩余冷却：[DisplayTimeText(remaining, chinese = TRUE)]")
	return stats

/datum/action/cooldown/spell/z121/invoked/lich_soul/can_cast_spell(feedback = TRUE)
	if(!ishuman(owner) || !owner.mind || holder_mind_ref?.resolve() != owner.mind || !get_staff())
		return FALSE
	if(owner.get_skill_level(associated_skill) < SKILL_LEVEL_JOURNEYMAN)
		if(feedback)
			owner.balloon_alert(owner, "需要熟练级奥术！")
		return FALSE
	var/wait = remaining_cooldown()
	if(wait > 0)
		if(feedback)
			owner.balloon_alert(owner, "还需等待[DisplayTimeText(wait, chinese = TRUE)]！")
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121/invoked/lich_soul/is_valid_target(atom/cast_on)
	if(!..())
		return FALSE
	if(isliving(cast_on) && z121_staff_soul_target(owner, cast_on) && get_dist(owner, cast_on) <= cast_range && z121_staff_soul_bounds(get_turf(owner), get_turf(cast_on)) && z121_visible_in_view(owner, cast_on, cast_range))
		return TRUE
	owner?.balloon_alert(owner, "只能锁定七格内亲眼可见的敌人！")
	return FALSE

/datum/action/cooldown/spell/z121/invoked/lich_soul/InterceptClickOn(mob/living/caller, params, atom/target)
	if(z121_casting)
		return TRUE
	return ..()

/datum/action/cooldown/spell/z121/invoked/lich_soul/PreActivate(atom/target)
	if(z121_casting || !can_cast_spell())
		return FALSE
	. = ..()
	if(!QDELETED(src))
		channel_staff_ref = null
		QDEL_NULL(soul_mark)
		// end_charging 会注销中键监听。失败时也要解除选中，避免留下失效的鼠标接管。
		if(!. && owner?.click_intercept == src)
			unset_click_ability(owner, refund_cooldown = FALSE)

/datum/action/cooldown/spell/z121/invoked/lich_soul/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	var/mob/living/caster = owner
	var/mob/living/victim = cast_on
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff = get_staff()
	if(!staff || caster.doing || caster.channeling_spell || !can_cast_spell())
		return . | SPELL_CANCEL_CAST
	channel_staff_ref = WEAKREF(staff)
	soul_mark = new(null, victim, spell_color)
	victim.vis_contents += soul_mark
	// 与下方私有提示同一时点。只有受术者可据此分辨自己脚下的紫印。
	soul_mark.z121_soul_notice = TRUE
	to_chat(victim, span_userdanger("一道冰冷的紫色印记烙在了我的灵魂上！有什么东西正在追寻我！"))
	playsound(caster, 'sound/magic/mark_max.ogg', 55, TRUE)
	// 不走按住中键的蓄力入口，单独接入原生中断信号，由 end_charging 解绑。
	RegisterSignal(caster, list(COMSIG_MOB_DEATH, COMSIG_MOB_KICKED_SUCCESSFUL, COMSIG_CARBON_SWAPHANDS, COMSIG_MOVABLE_MOVED), PROC_REF(signal_cancel))
	RegisterSignal(caster, COMSIG_MOB_LOGOUT, PROC_REF(signal_cancel_full))
	on_start_charge()
	charge_started_at = world.time
	var/duration = soul_channel_time()
	charge_target_time = duration * caster.do_after_coefficent()
	apply_charge_intent()
	var/success = !duration || do_after(caster, duration, needhand = FALSE, extra_checks = CALLBACK(src, PROC_REF(continue_channel), caster, victim))
	if(QDELETED(src))
		return . | SPELL_CANCEL_CAST
	success = success && continue_channel(caster, victim) && get_dist(caster, victim) <= 14
	if(currently_charging)
		on_end_charge(success)
		charged = FALSE
	if(!success)
		return . | SPELL_CANCEL_CAST

// 引导只绑定施法者和原杖。目标移动、消失在视野中或距离超过七格均不解除印记。
/datum/action/cooldown/spell/z121/invoked/lich_soul/proc/continue_channel(mob/living/caster, mob/living/victim)
	if(QDELETED(src) || QDELETED(caster) || !caster.client || owner != caster || !currently_charging || caster.channeling_spell != src)
		return FALSE
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff = channel_staff_ref?.resolve()
	return staff?.held_by(caster) && can_cast_spell(FALSE) && z121_staff_soul_target(caster, victim) && z121_staff_soul_bounds(get_turf(caster), get_turf(victim))

/datum/action/cooldown/spell/z121/invoked/lich_soul/cancel_casting(voluntary = FALSE, cost_mult_override = 0)
	if(currently_charging && owner)
		owner.set_tempfixeye(FALSE)
		if(!owner.fixedeye)
			owner.nodirchange = FALSE
	channel_staff_ref = null
	QDEL_NULL(soul_mark)
	return ..(FALSE)

/datum/action/cooldown/spell/z121/invoked/lich_soul/z121_apply(atom/cast_on)
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff = channel_staff_ref?.resolve()
	if(!staff?.held_by(owner) || !can_cast_spell(FALSE) || !z121_staff_soul_target(owner, cast_on) || !z121_staff_soul_bounds(get_turf(owner), get_turf(cast_on)))
		return FALSE
	var/obj/effect/z121_staff_soul/orb = new(get_turf(owner), owner, cast_on, soul_mark)
	if(QDELETED(orb))
		return FALSE
	// 发射后由亡魂接管印记，卸下或销毁装备不再中断追踪。
	soul_mark = null
	return TRUE

/datum/action/cooldown/spell/z121/invoked/lich_soul/StartCooldown(override_cooldown_time)
	. = ..()
	var/obj/item/rogueweapon/woodstaff/implement/grand/z121_lich/staff = channel_staff_ref?.resolve()
	if(staff)
		commit_cooldown(staff, next_use_time - world.time)

/datum/action/cooldown/spell/z121/invoked/lich_soul/Destroy()
	QDEL_NULL(soul_mark)
	return ..()
