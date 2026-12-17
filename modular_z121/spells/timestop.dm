// 时间暂停法术产生的局部力场。

// ===== 可调参数（文件末尾统一 #undef，避免污染全局命名空间）=====
#define TIMESTOP_FIELD_HALF_SIZE 5                 // 力场“半径”：半径 5 => 以中心算 11x11 方形
#define TIMESTOP_FIELD_DURATION (6 SECONDS)        // 力场总持续时间（约 6 秒）
#define TIMESTOP_FIELD_ICON 'modular_z121/icon/timestop_field.dmi' // 力场覆盖图标
#define TIMESTOP_CAST_SOUND 'modular_z121/sound/the_world.ogg'
#define TIMESTOP_SOUND 'modular_z121/sound/timeparadox2.ogg'  // 力场起止音效
#define TIMESTOP_FILTER "z121_timestop_invert"
#define TRAIT_Z121_TIMESTOP "z121_time_stopped"

// 每日额度属于角色心智，重新获得法术不能刷新。
/datum/mind
	var/z121_timestop_day = -1

// 以 center 所在地块为中心，收集 (2*half_size+1) 见方范围内的所有地块。
// 用地块作键，刷新力场时可直接检查目标是否已经离开。
/proc/timestop_square_turfs(atom/center, half_size = TIMESTOP_FIELD_HALF_SIZE)
	. = list()
	// 没有有效中心地块（例如 center 在 nullspace）直接返回空表，调用方会据此放弃建场。
	var/turf/center_turf = get_turf(center)
	if(!center_turf)
		return

	// 把范围钳制在地图边界内，避免 locate() 取到越界坐标。
	var/min_x = max(center_turf.x - half_size, 1)
	var/max_x = min(center_turf.x + half_size, world.maxx)
	var/min_y = max(center_turf.y - half_size, 1)
	var/max_y = min(center_turf.y + half_size, world.maxy)

	// 逐格收集为关联表的键；值统一为 TRUE，仅用于 O(1) 存在性判断。
	for(var/x in min_x to max_x)
		for(var/y in min_y to max_y)
			var/turf/T = locate(x, y, center_turf.z)
			if(T)
				.[T] = TRUE

// ===========================================================================
// 时间静止力场实体：承载“冻结一片区域”的全部运行期状态与逻辑。
// ===========================================================================
/obj/effect/timestop_field
	name = "凝滞的时间"
	icon = TIMESTOP_FIELD_ICON
	icon_state = "time"
	alpha = 125
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = FLY_LAYER
	plane = GAME_PLANE_UPPER
	pixel_x = -64                       // 160x160 图标相对 32px 地块的居中偏移
	pixel_y = -64
	var/mob/living/caster
	var/mob/living/exempt_partner
	var/expires_at
	var/list/affected_turfs
	var/datum/z121_fight_wave/z121_field_wave
	/// 同一目标只持有一份冻结状态，各力场独立持有它直到离场或到期。
	var/list/affected_atoms = list()

/obj/effect/timestop_field/Initialize(mapload, mob/living/new_caster, mob/living/new_partner, field_duration = TIMESTOP_FIELD_DURATION)
	. = ..()
	caster = new_caster
	exempt_partner = new_partner
	affected_turfs = timestop_square_turfs(src)
	if(QDELETED(caster) || !length(affected_turfs))
		return INITIALIZE_HINT_QDEL

	playsound(src, TIMESTOP_SOUND, 75, TRUE)
	for(var/turf/affected_turf as anything in affected_turfs)
		RegisterSignal(affected_turf, COMSIG_ATOM_ENTERED, PROC_REF(on_turf_entered))

	expires_at = world.time + field_duration
	z121_field_wave = new("时间暂停", caster, world.time, 1)
	z121_field_wave.z121_cover_rule = "stasis"
	// 力场由 fastprocess 实际移除时才恢复通行，不按隐藏的剩余时间预判消散。
	z121_field_wave.z121_hold_until = INFINITY
	refresh_field()
	z121_wake_artifact_observers(src)
	START_PROCESSING(SSfastprocess, src)

/obj/effect/timestop_field/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	z121_field_wave?.z121_finish_impact()
	for(var/turf/affected_turf as anything in affected_turfs)
		UnregisterSignal(affected_turf, COMSIG_ATOM_ENTERED)
	for(var/atom/target as anything in affected_atoms.Copy())
		release_target(target)
	affected_atoms = null
	affected_turfs = null
	caster = null
	exempt_partner = null
	playsound(src, TIMESTOP_SOUND, 75, TRUE, frequency = -1)
	return ..()

/obj/effect/timestop_field/process()
	if(world.time >= expires_at)
		qdel(src)
		return PROCESS_KILL
	refresh_field()

/obj/effect/timestop_field/proc/on_turf_entered(turf/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(arrived.loc == source)
		affect_target(arrived)

/obj/effect/timestop_field/proc/affect_target(atom/target)
	if(QDELETED(target) || target == caster || target == exempt_partner || istype(target, /obj/effect/timestop_field))
		return
	if(istype(target, /mob/living/simple_animal/z121_stand/the_world))
		return
	var/datum/component/z121_timestop/stasis = affected_atoms[target]
	if(!QDELETED(stasis))
		return
	stasis = target.LoadComponent(/datum/component/z121_timestop)
	if(QDELETED(stasis))
		return
	affected_atoms[target] = stasis
	stasis.fields[src] = TRUE
	if(ishuman(target))
		var/mob/living/carbon/human/victim = target
		victim.z121_combat_ai?.confirmed_spell_contact(z121_field_wave)

/obj/effect/timestop_field/proc/release_target(atom/target)
	var/datum/component/z121_timestop/stasis = affected_atoms[target]
	affected_atoms -= target
	if(QDELETED(stasis))
		return
	stasis.fields -= src
	if(!length(stasis.fields))
		qdel(stasis)

/obj/effect/timestop_field/proc/refresh_field()
	for(var/atom/target as anything in affected_atoms.Copy())
		if(QDELETED(target) || !affected_turfs[get_turf(target)])
			release_target(target)
	for(var/turf/affected_turf as anything in affected_turfs)
		affect_target(affected_turf)
		for(var/atom/movable/occupant as anything in affected_turf)
			affect_target(occupant)

/datum/component/z121_timestop
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/fields = list()
	var/raw_invert_filter
	var/projectile_was_paused
	var/projectile_passed_mobs

// 只扩展是否能行动的判断，普通麻痹的计时器和骨折的愈合判定仍各自独立。
/mob/living/IsParalyzed()
	return ..() || HAS_TRAIT(src, TRAIT_Z121_TIMESTOP)

/datum/component/z121_timestop/RegisterWithParent()
	var/atom/target = parent
	if(ismovable(target) && length(target.filters) == length(target.filter_data))
		var/atom/movable/movable_target = target
		movable_target.add_filter(TIMESTOP_FILTER, 110, color_matrix_filter(timestop_invert_color()))
	else
		// 地块没有命名滤镜 API。已有原生滤镜的对象也要保留其动画与顺序。
		target.filters += filter(type = "color", color = timestop_invert_color())
		raw_invert_filter = target.filters[length(target.filters)]
	if(isliving(target))
		var/mob/living/victim = target
		RegisterSignal(victim, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_move))
		RegisterSignal(victim, COMSIG_MOB_CLICKON, PROC_REF(block_click))
		ADD_TRAIT(victim, TRAIT_MUTE, REF(src))
		ADD_TRAIT(victim, TRAIT_Z121_TIMESTOP, REF(src))
		to_chat(victim, span_userdanger("你被时间暂停了！你不会记得被暂停期间发生的事情！"))
		victim.clear_typing_indicator()
		victim.cmode = FALSE
		if(ishuman(victim))
			var/mob/living/carbon/human/human = victim
			human.dismount_on_forced_fall()
		victim.update_mobility()
	else if(istype(target, /obj/projectile))
		var/obj/projectile/projectile = target
		RegisterSignal(projectile, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_move))
		projectile_was_paused = projectile.paused
		projectile.paused = TRUE
		// 已悬停的弹丸仍会收到 Crossed；抑制人物走进弹丸时的被动命中。
		projectile_passed_mobs = projectile.pass_flags & PASSMOB
		projectile.pass_flags |= PASSMOB

/datum/component/z121_timestop/UnregisterFromParent()
	var/atom/target = parent
	if(!QDELETED(target))
		if(raw_invert_filter)
			target.filters -= raw_invert_filter
		else if(ismovable(target))
			var/atom/movable/movable_target = target
			movable_target.remove_filter(TIMESTOP_FILTER)
		if(isliving(target))
			var/mob/living/victim = target
			UnregisterSignal(victim, list(COMSIG_MOVABLE_PRE_MOVE, COMSIG_MOB_CLICKON))
			REMOVE_TRAIT(victim, TRAIT_MUTE, REF(src))
			REMOVE_TRAIT(victim, TRAIT_Z121_TIMESTOP, REF(src))
			victim.update_mobility()
		else if(istype(target, /obj/projectile))
			var/obj/projectile/projectile = target
			UnregisterSignal(projectile, COMSIG_MOVABLE_PRE_MOVE)
			projectile.paused = projectile_was_paused
			if(!projectile_passed_mobs)
				projectile.pass_flags &= ~PASSMOB
			if(!projectile_was_paused)
				// 清掉冻结期间积攒的飞行步数，弹丸解冻后以原速度飞行。
				projectile.last_projectile_move = world.time
	raw_invert_filter = null
	fields = null

/datum/component/z121_timestop/proc/block_move(datum/source)
	SIGNAL_HANDLER
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/component/z121_timestop/proc/block_click(datum/source)
	SIGNAL_HANDLER
	return COMSIG_MOB_CANCEL_CLICKON

/proc/timestop_invert_color()
	return list(
		-1, 0, 0, 0,
		0, -1, 0, 0,
		0, 0, -1, 0,
		0, 0, 0, 1,
		1, 1, 1, 0
	)

// ===========================================================================
// 法术本体：自施法术，引导（若有）后在脚下生成时间静止力场。
// ===========================================================================
/datum/action/cooldown/spell/z121/self/timestop
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_SAME_Z | SPELL_REQUIRES_NO_MOVE
	name = "The World"
	desc = "引导至少2秒后，暂停周围11x11区域的时间6秒；施法者可在静止的时流中自由行动。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "timestop"
	point_cost = 12                           // 法术点/法力消耗（T4 高耗）
	primary_resource_type = SPELL_COST_ENERGY
	primary_resource_cost = 200                  // 施放抽取的巨量奥术能量——体现“征服世界”的代价
	hold_drain = 10
	charge_time = 2 SECONDS              // 施法加速不能缩短，行动减速仍可延长
	cooldown_time = 10 MINUTES           // 冷却 10 分钟
	cooldown_min = 10 MINUTES            // 即便被加速，冷却也不低于 10 分钟
	charge_slowdown = 2
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 4
	gesture_required = TRUE
	invocations = list("The World！")
	invocation_type = "shout"
	spell_color = GLOW_COLOR_DISPLACEMENT
	glow_intensity = GLOW_INTENSITY_VERY_HIGH
	sound = null
	miracle = FALSE
	xp_gain = TRUE
	var/once_per_day = TRUE
	var/field_duration = TIMESTOP_FIELD_DURATION

/datum/action/cooldown/spell/z121/self/timestop/super
	name = "超级时间暂停"
	desc = "引导至少2秒后，暂停周围11×11区域的时间9秒。你可以在时停中自由行动。冷却至少10分钟，每日施放次数不限。"
	once_per_day = FALSE
	field_duration = 9 SECONDS

/datum/action/cooldown/spell/z121/self/timestop/get_charge_time(mob/living/user)
	return 2 SECONDS

/datum/action/cooldown/spell/z121/self/timestop/can_invoke(feedback = TRUE)
	if(istype(owner, /mob/living/simple_animal/z121_stand/the_world))
		return TRUE
	return ..()

/datum/action/cooldown/spell/z121/self/timestop/invocation(mob/living/invoker)
	if(!istype(invoker, /mob/living/simple_animal/z121_stand/the_world))
		return ..()

/datum/action/cooldown/spell/z121/self/timestop/can_cast_spell(feedback = TRUE)
	var/mob/living/caster = owner
	if(QDELETED(caster) || !caster.mind)
		return FALSE
	var/mob/living/simple_animal/z121_stand/the_world/stand = caster
	if(istype(stand) && !stand.can_fight())
		if(feedback)
			to_chat(stand, span_warning("你必须显现并能自由行动，才能暂停时间。"))
		return FALSE
	if(once_per_day && caster.mind.z121_timestop_day >= GLOB.dayspassed)
		if(feedback)
			caster.balloon_alert(caster, "今日已经施展过时间暂停！")
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121/self/timestop/after_cast(atom/cast_on)
	. = ..()
	var/mob/living/caster = owner
	if(!once_per_day || QDELETED(caster) || !caster.mind)
		return
	caster.mind.z121_timestop_day = GLOB.dayspassed

/datum/action/cooldown/spell/z121/self/timestop/z121_choose_targets(mob/user = usr)
	if(QDELETED(user))
		return
	var/action_coefficient = user.do_after_coefficent()
	if(action_coefficient <= 0)
		to_chat(user, span_warning("我现在无法稳定地引导时流。"))
		z121_cancel(user)
		return FALSE
	// do_after 会乘以行动时间系数；抵消加速部分，确保至少引导两秒。
	var/cast_time = get_charge_time() / min(action_coefficient, 1)
	if(!istype(user, /mob/living/simple_animal/z121_stand/the_world))
		playsound(user, TIMESTOP_CAST_SOUND, 75, FALSE)
	if(!do_after(user, cast_time, target = user, progress = TRUE, extra_checks = CALLBACK(src, PROC_REF(z121_lich_can_channel), user)))
		if(!QDELETED(src) && !QDELETED(user))
			to_chat(user, span_warning("我的时流操控被打断了！"))
			z121_cancel(user)
		return FALSE
	if(QDELETED(src) || QDELETED(user))
		return
	z121_cast_selected(null, user = user)

/datum/action/cooldown/spell/z121/self/timestop/z121_apply(atom/cast_on)
	var/mob/living/user = owner
	. = ..()
	// 错误处理：施法者不在任何地块上（理论极端情况）则放弃并退还冷却。
	var/turf/origin = get_turf(user)
	if(!origin)
		z121_cancel()
		return FALSE

	// 生成力场；其 Initialize() 自带“无有效地块即自毁”的兜底，这里无需重复校验。
	var/mob/living/simple_animal/z121_stand/the_world/stand = user
	new /obj/effect/timestop_field(origin, user, istype(stand) ? stand.stand_host : null, field_duration)
	return TRUE

/obj/item/book/granter/spell/timestop
	name = "时间暂停卷轴"
	desc = "教你施展时间暂停。"
	spell = /datum/action/cooldown/spell/z121/self/timestop
	spellname = "The World"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "scrolldarkred"
	oneuse = TRUE
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	pickup_sound = 'sound/blank.ogg'
	remarks = list("你有一股强大的想要征服世界的愿望……", "时间暂停真是有意思……", "世界……")

/obj/item/book/granter/spell/timestop/super
	name = "超级时间暂停卷轴"
	desc = "教你施展超级时间暂停，每次冷却结束后都可再次施放。"
	spell = /datum/action/cooldown/spell/z121/self/timestop/super
	spellname = "超级时间暂停"

/obj/item/book/granter/spell/timestop/onlearned(mob/living/carbon/user)
	..()
	if(oneuse)
		name = "被抽空的卷轴"
		desc = "这张卷轴曾写满魔法经文，如今其中知识已被他人抽走，表面空空如也。它已经毫无用处。"
		icon_state = "scroll"
		user.visible_message(span_warning("[src]上的魔法墨迹被硬生生抽离了！"))

#undef TIMESTOP_FIELD_HALF_SIZE
#undef TIMESTOP_FIELD_DURATION
#undef TIMESTOP_FIELD_ICON
#undef TIMESTOP_CAST_SOUND
#undef TIMESTOP_SOUND
#undef TIMESTOP_FILTER
#undef TRAIT_Z121_TIMESTOP
