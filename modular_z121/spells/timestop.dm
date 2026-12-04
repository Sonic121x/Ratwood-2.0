// modular_z121 自定义奥术法术：时间暂停（Timestop / "THE WORLD!"）
// ---------------------------------------------------------------------------
// 设计目标：以施法者为中心，把一小片方形区域里的时间“冻结”约 6 秒——区域内的
//           生物被定身/禁言/禁止行动，飞行中的弹射物被悬停，所有物体被反色；
//           施法者本人游离于静止之外。时限结束或法术对象被删除时，一切干净复原。
//
// 性能优化要点（本次优化的“为什么”）：
//   1) affected_turfs 改为“关联表(turf => TRUE)”，使 is_in_field() 由 O(n) 的
//      列表线性查找变为 O(1) 哈希查找——该判定在每次被冻结者尝试移动/点击、以及
//      每刻刷新里都会被频繁调用，是热点路径。
//   2) apply_stasis() 把“只需做一次”的工作（注册信号、记录原始状态、加禁言特质、
//      清打字指示）真正只做一次；定身/禁锢只在“即将失效”时才补一刀，而不是每刻
//      都重复施加，避免无谓的状态机/信号开销。
//   3) 解除时按“来源”精确移除我们加的禁言特质，避免在目标本就被他人禁言时泄漏来源。
//
// 约束：所有代码都只存在于 modular_z121 内，仅“调用”主线已有的 CC/特质/信号接口，
//       不修改 modular_z121 之外的任何文件。
//
// 注册方式（均在 modular_z121 内）：
//   1) modular_z121/_load.dm            -> #include 本文件
//   2) modular_z121/spells/_registry.dm -> 加入 custom_learnable_spells 列表
// ---------------------------------------------------------------------------

// ===== 可调参数（文件末尾统一 #undef，避免污染全局命名空间）=====
#define TIMESTOP_FIELD_HALF_SIZE 5                 // 力场“半径”：半径 5 => 以中心算 11x11 方形
#define TIMESTOP_FIELD_DURATION (6 SECONDS)        // 力场总持续时间（约 6 秒）
#define TIMESTOP_REFRESH_INTERVAL 1                // 刷新最小间隔（游戏刻）；也用作“定身即将失效”的阈值
#define TIMESTOP_HOLD_DURATION (TIMESTOP_FIELD_DURATION + 1 SECONDS) // 定身/禁锢时长，略长于力场以便解除时统一清理
#define TIMESTOP_MUTE_SOURCE "timestop"            // 我们施加禁言特质所用的唯一来源标记
#define TIMESTOP_NULL_COLOR "__z121_timestop_null_color__" // 原 color 为 null 时使用的占位值
#define TIMESTOP_FIELD_ICON 'modular_z121/icon/timestop_field.dmi' // 力场覆盖图标
#define TIMESTOP_SOUND 'modular_z121/sound/timeparadox2.ogg'  // 力场起止音效

// 每日额度属于角色心智，重新获得法术不能刷新。
/datum/mind
	var/z121_timestop_day = -1

// 以 center 所在地块为中心，收集 (2*half_size+1) 见方范围内的所有地块。
// 返回“关联表(turf => TRUE)”而非普通列表：这样后续 is_in_field() 能 O(1) 命中。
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
	var/mob/living/caster               // 施法者；全程豁免于冻结之外
	var/expires_at = 0                  // 力场到期的绝对时刻（world.time 基准）
	var/next_refresh = 0                // 下一次允许刷新的绝对时刻，用于按 REFRESH_INTERVAL 节流
	var/list/affected_turfs             // 关联表(turf => TRUE)：力场覆盖的地块集合
	var/list/grayed_atoms               // 已被反色的原子集合（用于复原颜色）
	var/list/original_colors            // 关联表(REF(atom) => 原 color)
	var/list/original_appearance_flags  // 关联表(REF(atom) => 原 appearance_flags)
	var/list/stopped_movables           // 关联表(movable => state 子表)：被冻结对象及其原始状态

// Initialize：建场。先算覆盖地块，无效则交给初始化系统销毁；否则注册“进入”信号、定时、并立即冻结一次。
/obj/effect/timestop_field/Initialize(mapload, mob/living/new_caster)
	..()
	caster = new_caster
	affected_turfs = timestop_square_turfs(src)
	grayed_atoms = list()
	original_colors = list()
	original_appearance_flags = list()
	stopped_movables = list()

	// 错误处理：没有施法者或没能圈出任何地块，则这次建场无意义，直接销毁。
	if(!caster || !length(affected_turfs))
		return INITIALIZE_HINT_QDEL

	// 起始音效（正常频率）。
	playsound(src, TIMESTOP_SOUND, 75, TRUE)

	// 给每个覆盖地块挂“有人进入”信号：后来者一踏入就被即时冻结，无需依赖逐刻全扫。
	for(var/turf/affected_turf as anything in affected_turfs)
		RegisterSignal(affected_turf, COMSIG_ATOM_ENTERED, PROC_REF(on_turf_entered))

	// 设定到期时刻；next_refresh 置 0 以便本刻就能跑首刷。
	expires_at = world.time + TIMESTOP_FIELD_DURATION
	next_refresh = 0
	refresh_field()                     // 立刻冻结建场瞬间已在场内的一切
	START_PROCESSING(SSfastprocess, src)
	return INITIALIZE_HINT_NORMAL

// Destroy：彻底拆场。顺序敏感——先停处理、退订信号、解除所有冻结、复原颜色，再清空引用。
/obj/effect/timestop_field/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	// 退订地块“进入”信号。
	if(length(affected_turfs))
		for(var/turf/affected_turf as anything in affected_turfs)
			UnregisterSignal(affected_turf, COMSIG_ATOM_ENTERED)
	// 解除所有被冻结对象（恢复其移动/行动/禁言/弹射物悬停等）。
	release_stopped_movables()
	// 复原所有被反色对象的颜色。.Copy() 是因为 restore_atom_color 会就地修改 grayed_atoms。
	if(length(grayed_atoms))
		for(var/atom/A as anything in grayed_atoms.Copy())
			restore_atom_color(A)
	// 清空引用，帮助 GC，并避免拆场后信号回调里误用悬挂列表。
	affected_turfs = null
	grayed_atoms = null
	original_colors = null
	original_appearance_flags = null
	stopped_movables = null
	caster = null
	// 结束音效（频率取反，制造“倒带/解冻”的听感）。
	playsound(src, TIMESTOP_SOUND, 75, TRUE, frequency = -1)
	return ..()

// process：每个快速处理刻被调用。到期则自毁；否则按 REFRESH_INTERVAL 节流后刷新力场。
/obj/effect/timestop_field/process()
	// 到点收场：返回 PROCESS_KILL 让子系统也停止调度（Destroy 里还会再 STOP 一次，双保险）。
	if(world.time >= expires_at)
		qdel(src)
		return PROCESS_KILL
	// 尚未到下一次刷新窗口，跳过本刻，省开销。
	if(world.time < next_refresh)
		return

	next_refresh = world.time + TIMESTOP_REFRESH_INTERVAL
	refresh_field()

// is_in_field：判断某物当前是否处于力场覆盖范围内。借助关联表实现 O(1)。
/obj/effect/timestop_field/proc/is_in_field(atom/thing)
	if(!thing)
		return FALSE
	// 地块直接查表；其它原子则查其所在地块。affected_turfs 为 null（拆场后）时返回假，安全。
	if(isturf(thing))
		return affected_turfs?[thing]
	return affected_turfs?[get_turf(thing)]

// track_atom_color：把某原子反色，并记录处理过的对象以便日后复原。
/obj/effect/timestop_field/proc/track_atom_color(atom/A)
	// 跳过无效对象、力场自身、施法者，以及“已经染过”的对象（避免重复记录覆盖原始色）。
	if(!A || QDELETED(A) || A == src || A == caster || (A in grayed_atoms))
		return

	grayed_atoms += A
	var/atom_ref = REF(A)
	var/original_color = A.color
	if(isnull(original_color))
		original_colors[atom_ref] = TIMESTOP_NULL_COLOR
	else if(islist(original_color))
		var/list/color_list = original_color
		original_colors[atom_ref] = color_list.Copy()
	else
		original_colors[atom_ref] = original_color
	original_appearance_flags[atom_ref] = A.appearance_flags
	A.appearance_flags |= KEEP_TOGETHER
	A.color = timestop_invert_color()

// 返回 20 值颜色矩阵，把 RGB 取反并保持透明度不变。
/proc/timestop_invert_color()
	return list(
		-1, 0, 0, 0,
		0, -1, 0, 0,
		0, 0, -1, 0,
		0, 0, 0, 1,
		1, 1, 1, 0
	)

// restore_atom_color：还原时间静止的反色，并清除其记录。
/obj/effect/timestop_field/proc/restore_atom_color(atom/A)
	if(!A)
		return

	var/atom_ref = REF(A)
	if(atom_ref in original_colors)
		if(!QDELETED(A))
			var/original_color = original_colors[atom_ref]
			A.color = (original_color == TIMESTOP_NULL_COLOR) ? null : original_color
			A.appearance_flags = original_appearance_flags[atom_ref]
		original_colors -= atom_ref
		original_appearance_flags -= atom_ref
	grayed_atoms -= A

// on_turf_entered：覆盖地块的“有人进入”信号回调——后来者一踏入立即被反色并冻结。
/obj/effect/timestop_field/proc/on_turf_entered(datum/source, atom/movable/arrived, atom/oldloc)
	SIGNAL_HANDLER
	// 跳过无效者、力场自身与施法者。
	if(!arrived || QDELETED(arrived) || arrived == src || arrived == caster)
		return
	// 双保险：确认进入者确实落在力场范围内（多 z / 边界等异常情况）。
	if(!is_in_field(arrived))
		return

	track_atom_color(arrived)
	apply_stasis(arrived)

// block_stasis_move：被冻结对象的“移动前”信号回调——只要还在场内就拦下其移动。
/obj/effect/timestop_field/proc/block_stasis_move(datum/source, atom/newloc)
	SIGNAL_HANDLER
	if(is_in_field(source))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

// block_stasis_click：被冻结生物的“点击”信号回调——只要还在场内就取消其点击行为。
/obj/effect/timestop_field/proc/block_stasis_click(datum/source, atom/target, params)
	SIGNAL_HANDLER
	if(is_in_field(source))
		return COMSIG_MOB_CANCEL_CLICKON

// apply_stasis：把某可移动体纳入“冻结”状态。
// 关键优化：把只需一次的工作（建状态、注册信号、加禁言、清打字、记录原状态）只做一次；
//          定身/禁锢仅在“即将失效”时补一刀，避免每刻重复施加带来的开销。
/obj/effect/timestop_field/proc/apply_stasis(atom/movable/thing)
	// 跳过无效者、力场自身与施法者。
	if(!thing || QDELETED(thing) || thing == src || thing == caster)
		return
	// 只冻结“生物”和“飞行中的弹射物”；其它物体仅染色，不进入冻结表。
	if(!isliving(thing) && !istype(thing, /obj/projectile))
		return

	// 取/建该对象的状态子表；newly_stopped 标记本次是否为“首次纳入冻结”。
	var/list/state = stopped_movables[thing]
	var/newly_stopped = isnull(state)
	if(newly_stopped)
		state = list()
		stopped_movables[thing] = state
		// 首次冻结才注册“移动前”拦截信号。
		RegisterSignal(thing, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_stasis_move))

	if(isliving(thing))
		var/mob/living/target = thing
		if(newly_stopped)
			// 仅在首次记录“被我们冻结之前”的原始 CC 状态，作为解除时的还原依据。
			state["had_paralyzed"] = (target.AmountParalyzed() > 0)
			state["had_immobilized"] = (target.AmountImmobilized() > 0)
			// 首次注册点击拦截、施加禁言（来源唯一，便于精确撤销）、清掉打字指示。
			RegisterSignal(target, COMSIG_MOB_CLICKON, PROC_REF(block_stasis_click))
			ADD_TRAIT(target, TRAIT_MUTE, TIMESTOP_MUTE_SOURCE)
			target.clear_typing_indicator()
		// 强制退出战斗姿态（cmode），开销极小，每次都设以确保被压住。
		target.cmode = 0
		// 定身/禁锢直接覆盖完整力场时长；Paralyze 内部以 max 取较大值，
		// 因此重复施加不会缩短或提前结束冻结。
		if(target.AmountParalyzed() <= TIMESTOP_REFRESH_INTERVAL)
			target.Paralyze(TIMESTOP_HOLD_DURATION, ignore_canstun = TRUE)
		if(target.AmountImmobilized() <= TIMESTOP_REFRESH_INTERVAL)
			target.Immobilize(TIMESTOP_HOLD_DURATION, ignore_canstun = TRUE)
	else if(istype(thing, /obj/projectile))
		var/obj/projectile/projectile = thing
		// 首次记录弹射物原本的 paused 状态，解除时据此还原（避免错误地“恢复成运动”）。
		if(newly_stopped)
			state["had_paused"] = projectile.paused
		projectile.paused = TRUE

// release_stasis：解除单个对象的冻结，尽量把它还原到“被我们冻结之前”的状态。
/obj/effect/timestop_field/proc/release_stasis(atom/movable/thing)
	if(!stopped_movables)
		return

	var/list/state = stopped_movables[thing]
	if(!state)
		return

	// 对象可能已被删除；仅在仍存活时才需要退订信号并还原状态。
	if(!QDELETED(thing))
		UnregisterSignal(thing, COMSIG_MOVABLE_PRE_MOVE)
		if(isliving(thing))
			var/mob/living/target = thing
			UnregisterSignal(target, COMSIG_MOB_CLICKON)
			// 定身/禁锢并非按来源记账，只能用启发式还原：若“此前并未被定身”，
			// 且当前剩余时长不超过我们可能施加的上限，则判定为“是我们造成的”，清零。
			if(!state["had_paralyzed"] && target.AmountParalyzed() <= (TIMESTOP_HOLD_DURATION + TIMESTOP_REFRESH_INTERVAL))
				target.SetParalyzed(0)
			if(!state["had_immobilized"] && target.AmountImmobilized() <= (TIMESTOP_HOLD_DURATION + TIMESTOP_REFRESH_INTERVAL))
				target.SetImmobilized(0)
			// 禁言是“按来源”记账的：无条件移除我们这一来源即可——若目标另有来源的禁言，
			// 它仍会保留，绝不会被我们误解。这样也彻底避免来源泄漏。
			REMOVE_TRAIT(target, TRAIT_MUTE, TIMESTOP_MUTE_SOURCE)
		else if(istype(thing, /obj/projectile))
			var/obj/projectile/projectile = thing
			projectile.paused = !!state["had_paused"]

	stopped_movables -= thing

// release_stopped_movables：解除所有被冻结对象。.Copy() 因为 release_stasis 会就地改表。
/obj/effect/timestop_field/proc/release_stopped_movables()
	if(!length(stopped_movables))
		return

	for(var/atom/movable/thing as anything in stopped_movables.Copy())
		release_stasis(thing)

// refresh_field：每刷新刻执行。先清理“已离场/已删除”的记录，再确保场内一切处于冻结。
/obj/effect/timestop_field/proc/refresh_field()
	// 1) 复原那些已不在场内（或已删除、或是施法者）的被反色对象的颜色。
	//    .Copy() 因为 restore_atom_color 会就地修改 grayed_atoms。
	if(length(grayed_atoms))
		for(var/atom/tracked_atom as anything in grayed_atoms.Copy())
			if(QDELETED(tracked_atom) || !is_in_field(tracked_atom) || tracked_atom == caster)
				restore_atom_color(tracked_atom)

	// 2) 解除那些已不在场内（或已删除、或是施法者）的被冻结对象。
	if(length(stopped_movables))
		for(var/atom/movable/stopped_thing as anything in stopped_movables.Copy())
			if(QDELETED(stopped_thing) || !is_in_field(stopped_thing) || stopped_thing == caster)
				release_stasis(stopped_thing)

	// 3) 兜底全扫：逐地块、逐内容物地反色并冻结。新进入者已由信号即时处理，这里主要是
	//    对“非移动方式出现（如就地生成/传送）”的对象做安全网；得益于上面的“补刀”优化，
	//    对已冻结对象的本步开销已降到很低（多为一次剩余时长判断即跳过）。
	for(var/turf/affected_turf as anything in affected_turfs)
		track_atom_color(affected_turf)
		for(var/atom/movable/movable_atom as anything in affected_turf)
			if(movable_atom == src || movable_atom == caster)
				continue
			track_atom_color(movable_atom)
			apply_stasis(movable_atom)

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

/datum/action/cooldown/spell/z121/self/timestop/get_charge_time(mob/living/user)
	return 2 SECONDS

/datum/action/cooldown/spell/z121/self/timestop/can_cast_spell(feedback = TRUE)
	var/mob/living/caster = owner
	if(QDELETED(caster) || !caster.mind)
		return FALSE
	if(caster.mind.z121_timestop_day >= GLOB.dayspassed)
		if(feedback)
			caster.balloon_alert(caster, "今日已经施展过时间暂停！")
		return FALSE
	return ..()

/datum/action/cooldown/spell/z121/self/timestop/after_cast(atom/cast_on)
	. = ..()
	var/mob/living/caster = owner
	if(QDELETED(caster) || !caster.mind)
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
	if(!do_after(user, cast_time, target = user, progress = TRUE))
		if(!QDELETED(src) && !QDELETED(user))
			to_chat(user, span_warning("我的时流操控被打断了！"))
			z121_cancel(user)
		return FALSE
	if(QDELETED(src) || QDELETED(user))
		return
	// 成功后由 z121_cast_selected 调用标准 invocation，真正喊出一次 THE WORLD!。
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
	new /obj/effect/timestop_field(origin, user)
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

/obj/item/book/granter/spell/timestop/onlearned(mob/living/carbon/user)
	..()
	if(oneuse)
		name = "被抽空的卷轴"
		desc = "这张卷轴曾写满魔法经文，如今其中知识已被他人抽走，表面空空如也。它已经毫无用处。"
		icon_state = "scroll"
		user.visible_message(span_warning("[src]上的魔法墨迹被硬生生抽离了！"))

#undef TIMESTOP_FIELD_HALF_SIZE
#undef TIMESTOP_FIELD_DURATION
#undef TIMESTOP_REFRESH_INTERVAL
#undef TIMESTOP_HOLD_DURATION
#undef TIMESTOP_MUTE_SOURCE
#undef TIMESTOP_NULL_COLOR
#undef TIMESTOP_FIELD_ICON
#undef TIMESTOP_SOUND
