// 蛇腹者：能力属于身体，腹部容器负责消化、语音隔离和释放时的清理。
/datum/quirk/serpent_belly
	name = "蛇腹者"
	desc = "蛇蜕去旧皮，你却将它的饥饿留在了血肉里。你的喉腹懂得一种古老的进食方式，连尚未止息的心跳，也能藏进温热的黑暗。"
	point_cost = 3
	custom_text = "获得【蛇腹】法术。选中后，用替代模式快捷键（默认 Shift+G）切换至吞入、吞咽或吐出，再按中键施放。握牢近旁的血肉，耐心完成吞咽；对方若还站着与你僵持，须先使其倒下或就缚才吞得下去。越是庞大的猎物，越难下咽，也越令步履沉重。"

/datum/quirk/serpent_belly/apply_to_human(mob/living/carbon/human/recipient)
	. = ..()
	if(recipient)
		recipient.AddComponent(/datum/component/z121_serpent_belly)

// 优先采用明确的熔炼材质；骨、木、陶器等非金属产物不会因修理技能而误判。
/proc/z121_serpent_metal_equipment(obj/item/item)
	// 这些非金属戒指继承了金属戒指的修理属性，须按明确材质排除。
	if(is_type_in_list(item, list(/obj/item/clothing/ring/jade, /obj/item/clothing/ring/coral, /obj/item/clothing/ring/onyxa, /obj/item/clothing/ring/shell, /obj/item/clothing/ring/amber, /obj/item/clothing/ring/turq, /obj/item/clothing/ring/rose, /obj/item/clothing/ring/chitin, /obj/item/clothing/ring/opal)))
		return FALSE
	if(item.is_silver)
		return TRUE
	if(item.smeltresult)
		return ispath(item.smeltresult, /obj/item/ingot) && !ispath(item.smeltresult, /obj/item/ingot/component)
	return !item.sewrepair && (item.anvilrepair == /datum/skill/craft/armorsmithing || item.anvilrepair == /datum/skill/craft/blacksmithing)

// 采用引擎体型，不凭物种名称猜测大小；首次消化时另行保存这份系数。
/proc/z121_serpent_size(mob/living/prey)
	var/factor = 1
	switch(prey.mob_size)
		if(MOB_SIZE_TINY)
			factor = 0.25
		if(MOB_SIZE_SMALL)
			factor = 0.5
		if(MOB_SIZE_LARGE to INFINITY)
			factor = 2
	if(HAS_TRAIT(prey, TRAIT_BIGGUY))
		factor *= 1.25
	return factor

// 音效统一取自 modular_z121/sound/vore，按类别各取一段。
/proc/z121_vore_sound(category)
	var/static/list/pools = list(
		"insertion" = list('modular_z121/sound/vore/prey/insertion_01.ogg', 'modular_z121/sound/vore/prey/insertion_02.ogg'),
		"squish" = list('modular_z121/sound/vore/prey/squish_01.ogg', 'modular_z121/sound/vore/prey/squish_02.ogg', 'modular_z121/sound/vore/prey/squish_03.ogg', 'modular_z121/sound/vore/prey/squish_04.ogg'),
		"struggle" = list('modular_z121/sound/vore/prey/struggle_01.ogg', 'modular_z121/sound/vore/prey/struggle_02.ogg', 'modular_z121/sound/vore/prey/struggle_03.ogg', 'modular_z121/sound/vore/prey/struggle_04.ogg', 'modular_z121/sound/vore/prey/struggle_05.ogg'),
		"escape" = list('modular_z121/sound/vore/prey/escape.ogg'),
		"growl" = list('modular_z121/sound/vore/prey/growl1.ogg', 'modular_z121/sound/vore/prey/growl2.ogg', 'modular_z121/sound/vore/prey/growl3.ogg', 'modular_z121/sound/vore/prey/growl4.ogg', 'modular_z121/sound/vore/prey/growl5.ogg'),
		"death" = list('modular_z121/sound/vore/prey/death_01.ogg', 'modular_z121/sound/vore/prey/death_02.ogg', 'modular_z121/sound/vore/prey/death_03.ogg', 'modular_z121/sound/vore/prey/death_04.ogg', 'modular_z121/sound/vore/prey/death_05.ogg', 'modular_z121/sound/vore/prey/death_06.ogg', 'modular_z121/sound/vore/prey/death_07.ogg', 'modular_z121/sound/vore/prey/death_08.ogg', 'modular_z121/sound/vore/prey/death_09.ogg', 'modular_z121/sound/vore/prey/death_10.ogg', 'modular_z121/sound/vore/prey/death_11.ogg', 'modular_z121/sound/vore/prey/death_12.ogg', 'modular_z121/sound/vore/prey/death_13.ogg'),
		"walkslosh" = list('modular_z121/sound/vore/walkslosh1.ogg', 'modular_z121/sound/vore/walkslosh2.ogg', 'modular_z121/sound/vore/walkslosh3.ogg', 'modular_z121/sound/vore/walkslosh4.ogg', 'modular_z121/sound/vore/walkslosh5.ogg', 'modular_z121/sound/vore/walkslosh6.ogg', 'modular_z121/sound/vore/walkslosh7.ogg', 'modular_z121/sound/vore/walkslosh8.ogg', 'modular_z121/sound/vore/walkslosh9.ogg', 'modular_z121/sound/vore/walkslosh10.ogg'),
	)
	var/list/pool = pools[category]
	return pool ? pick(pool) : null

// 用穿过防护的烧伤量作为进度单位，避免分数轮和百分比取整积累误差。
#define SERPENT_BURN_PER_ROUND 40
#define SERPENT_LIMB_COST (5 * SERPENT_BURN_PER_ROUND)
#define SERPENT_CORE_COST (13 * SERPENT_BURN_PER_ROUND)

// 同一具身体离腹后保留进度和已发营养，完全恢复后才开始新的周期。
/datum/component/z121_serpent_digestion
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/size_factor
	var/digested = 0
	var/digestion_goal = 0
	// 队首为当前肢体，已骨化的部位出队。中途缺肢时只跳过该部位未完成的份额。
	var/list/limb_zones
	var/limb_progress = 0
	// 只追踪本次被胃液灼烧的部位和被消化的器官，不要求治好无关旧伤。
	var/list/burn_baseline
	var/list/consumed_organs
	var/animal_baseline
	var/nutrition_spent = 0
	var/completed = FALSE
	var/inside = TRUE
	var/recovery_seen = FALSE
	var/list/recovery_snapshot
	var/recovery_timer
	// 离腹后清除表面痕迹，未恢复的进度继续随身体保留。
	var/idle_timer
	var/idle_timeout = 5 MINUTES
	// 胃液痕迹对外可见，用来判断这名角色离上次被吞过了多久。
	var/last_exit_time = 0
	var/acid_visible = FALSE

/datum/component/z121_serpent_digestion/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	size_factor = z121_serpent_size(parent)
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_MOVABLE_MOVED), PROC_REF(queue_recovery_check))
	RegisterSignal(parent, COMSIG_COMPONENT_CLEAN_ACT, PROC_REF(on_clean_act))
	// 完整治疗走核心自带的信号，不再覆写 mob/living/fully_heal。
	RegisterSignal(parent, COMSIG_LIVING_FULLY_HEALED, PROC_REF(on_fully_healed))

/datum/component/z121_serpent_digestion/Destroy()
	if(parent)
		UnregisterSignal(parent, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_MOVABLE_MOVED, COMSIG_PARENT_EXAMINE, COMSIG_COMPONENT_CLEAN_ACT, COMSIG_LIVING_FULLY_HEALED))
	if(recovery_timer)
		deltimer(recovery_timer)
	if(idle_timer)
		deltimer(idle_timer)
	return ..()

// 有玩家心智的猎物不自动挣扎；掉线后 ckey 仍在，仍按玩家处理。
/datum/component/z121_serpent_digestion/proc/has_player_owner()
	var/mob/living/prey = parent
	if(prey.client || prey.ckey || prey.mind?.key)
		return TRUE
	if(iscarbon(prey))
		var/mob/living/carbon/body = prey
		return !!body.last_mind?.key
	return FALSE

// 只有血肉肢体参与消化；金属义体与构装体的肢体蚀不动，一律跳过。
/proc/z121_serpent_digestible(obj/item/bodypart/part, mob/living/prey)
	if(QDELETED(part) || !part.is_organic_limb())
		return FALSE
	return !prey?.construct

// 收集蚀得动的部位；缺失的肢体与金属义体不参与进度、完成判定和灼烧。
/proc/z121_serpent_digestible_parts(mob/living/prey)
	var/list/parts = list()
	if(!iscarbon(prey))
		return parts
	var/mob/living/carbon/body = prey
	for(var/zone in z121_serpent_limbs())
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(z121_serpent_digestible(part, body))
			parts |= part
	return parts

// 是否还留着蚀不动的金属义体；构装体被整具视为金铁。
/proc/z121_serpent_has_metal_limbs(mob/living/prey)
	if(!iscarbon(prey))
		return FALSE
	var/mob/living/carbon/body = prey
	for(var/zone in z121_serpent_limbs())
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(part && !z121_serpent_digestible(part, body))
			return TRUE
	return FALSE

// 只在新一轮消化开始时确定阶段。换宿主时不能将本轮已经骨化的四肢再扣一次。
/datum/component/z121_serpent_digestion/proc/begin_cycle()
	var/mob/living/prey = parent
	size_factor = z121_serpent_size(prey)
	if(!iscarbon(prey))
		digestion_goal = max(1, prey.maxHealth * 2)
		animal_baseline = prey.getBruteLoss() + prey.getFireLoss()
		return
	limb_zones = list()
	burn_baseline = list()
	consumed_organs = list()
	var/has_core = FALSE
	for(var/obj/item/bodypart/part as anything in z121_serpent_digestible_parts(prey))
		if(part.skeletonized)
			continue
		if(part.body_zone == BODY_ZONE_HEAD || part.body_zone == BODY_ZONE_CHEST)
			has_core = TRUE
		else
			limb_zones += part.body_zone
	digestion_goal = length(limb_zones) * SERPENT_LIMB_COST + (has_core ? SERPENT_CORE_COST : 0)

/datum/component/z121_serpent_digestion/proc/progress()
	return digestion_goal ? min(1, digested / digestion_goal) : 0

/datum/component/z121_serpent_digestion/proc/has_progress()
	return digested > 0

// 重新吞入时，原来的目标可能已在腹外变成白骨或换成义体。保留账本，不补发进度。
/datum/component/z121_serpent_digestion/proc/can_burn()
	if(completed || digested >= digestion_goal)
		return FALSE
	if(!iscarbon(parent))
		return TRUE
	var/mob/living/carbon/body = parent
	for(var/zone in limb_zones)
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(z121_serpent_digestible(part, body) && !part.skeletonized)
			return TRUE
	for(var/zone in list(BODY_ZONE_HEAD, BODY_ZONE_CHEST))
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(z121_serpent_digestible(part, body) && !part.skeletonized)
			return TRUE
	return FALSE

/datum/component/z121_serpent_digestion/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	// 腹外的胃液随时间变干，旁人据此大致判断这名角色离开腹部多久。
	if(!inside && acid_visible)
		var/elapsed = max(0, world.time - last_exit_time)
		var/acid
		if(elapsed < 1 MINUTES)
			acid = "体表上还挂着湿亮的胃液，甚至还冒着热气，正顺着躯干缓缓往下淌。"
		else if(elapsed < 2 MINUTES)
			acid = "体表上残留着湿润的胃液，尚未干透。"
		else if(elapsed < 4 MINUTES)
			acid = "体表上只剩一层半干的胃液痕迹。"
		else
			acid = "体表上只有几道干涸的胃液印子。"
		examine_list += span_warning(acid)
	var/current_progress = progress()
	if(current_progress <= 0)
		return
	// 全身骨化即消化完成，检视时直接给出结论。
	if(completed && iscarbon(parent))
		examine_list += span_warning("这具躯体只剩一副白骨，看上去已经被完全消化了。")
		return
	// 蚀痕跟随猎物账本保留；检视只读取进度，不推进消化或触发治疗结算。
	// 不描述特定肢体、呼吸或心跳，使活人、尸体和非玩家生物共用这些阶段。
	var/static/list/descriptions = list(
		"体表留着一层异样的湿润光泽，隐约可见浅淡的蚀痕。",
		"体表的蚀痕已连成斑驳的纹路，原有的色泽渐渐黯淡。",
		"成片的蚀痕深入血肉，躯体表面的纹理已变得模糊。",
		"严重的侵蚀遍及躯体，残存的轮廓透着不自然的残破感。",
		"这具躯体几乎被蚀得面目难辨，仿佛只剩勉强维系的旧日形骸。",
	)
	examine_list += span_warning(descriptions[clamp(FLOOR(current_progress * 5, 1) + 1, 1, 5)])

// 按部位比较相对本次受伤前的烧伤，避免其他旧伤、缺肢或外伤影响恢复。
/datum/component/z121_serpent_digestion/proc/read_recovery()
	var/mob/living/prey = parent
	if(!iscarbon(prey))
		return list("animal" = prey.getBruteLoss() + prey.getFireLoss() - animal_baseline)
	var/mob/living/carbon/body = prey
	var/list/state = list()
	for(var/zone in burn_baseline)
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(!z121_serpent_digestible(part, body) || part.skeletonized)
			state[zone] = INFINITY
		else
			state[zone] = part.burn_dam - burn_baseline[zone]
	for(var/slot in consumed_organs)
		state["organ_[slot]"] = body.getorganslot(slot) ? 0 : 1
	return state

/datum/component/z121_serpent_digestion/proc/leave_belly()
	inside = FALSE
	last_exit_time = world.time
	acid_visible = TRUE
	recovery_seen = FALSE
	recovery_snapshot = read_recovery()
	arm_idle_timer()

// 只在腹外计时；再次被吞入时取消，吐出后重新从零开始计时。
/datum/component/z121_serpent_digestion/proc/arm_idle_timer()
	if(QDELETED(src) || inside)
		return
	if(idle_timer)
		deltimer(idle_timer)
	idle_timer = addtimer(CALLBACK(src, PROC_REF(on_idle_timeout)), idle_timeout, TIMER_STOPPABLE)

/datum/component/z121_serpent_digestion/proc/cancel_idle_timer()
	if(idle_timer)
		deltimer(idle_timer)
		idle_timer = null

/datum/component/z121_serpent_digestion/proc/on_idle_timeout()
	idle_timer = null
	if(QDELETED(src) || inside)
		return
	acid_visible = FALSE
	check_recovery()
	if(!has_progress())
		qdel(src)

// 清洗只移除胃液，不清空消化记录。
/datum/component/z121_serpent_digestion/proc/on_clean_act(datum/source, strength)
	SIGNAL_HANDLER
	if(inside || !acid_visible || strength < CLEAN_MEDIUM)
		return
	acid_visible = FALSE
	if(has_progress())
		to_chat(parent, span_notice("表面的胃液被冲净了，可渗进伤口的蚀痕一时还洗不掉。"))
	else
		to_chat(parent, span_notice("清水冲去了皮肤上黏腻的胃液。"))

/datum/component/z121_serpent_digestion/proc/queue_recovery_check()
	SIGNAL_HANDLER
	if(inside || !has_progress() || recovery_timer)
		return
	// 等一次治疗中所有部位和器官更新完毕后再核实。
	recovery_timer = addtimer(CALLBACK(src, PROC_REF(check_recovery)), 0, TIMER_STOPPABLE)

// 侵蚀痊愈后清空本轮账本，重新被吞时按当时体型从头结算。
/datum/component/z121_serpent_digestion/proc/reset_ledger()
	digested = 0
	digestion_goal = 0
	nutrition_spent = 0
	completed = FALSE
	recovery_seen = FALSE
	recovery_snapshot = null
	limb_zones = null
	limb_progress = 0
	burn_baseline = null
	consumed_organs = null
	animal_baseline = null

/datum/component/z121_serpent_digestion/proc/check_recovery()
	if(recovery_timer)
		deltimer(recovery_timer)
		recovery_timer = null
	var/mob/living/prey = parent
	if(inside || QDELETED(prey) || istype(prey.loc, /obj/effect/z121_serpent_stomach) || !has_progress())
		return
	var/list/current = read_recovery()
	var/restored = TRUE
	for(var/key in current)
		if(current[key] < recovery_snapshot[key])
			recovery_seen = TRUE
		if(current[key] > 0)
			restored = FALSE
	recovery_snapshot = current
	if(!restored || !recovery_seen || prey.stat == DEAD)
		return
	reset_ledger()
	if(!idle_timer)
		arm_idle_timer()
	to_chat(prey, span_notice("皮肤上最后一道被胃液蚀出的红痕也褪尽了。"))

// 完整治疗可能在上层继续恢复器官或肢体，因此仍延后核实最终身体状态。
/datum/component/z121_serpent_digestion/proc/on_fully_healed(datum/source, admin_revive)
	SIGNAL_HANDLER
	if(inside)
		return
	recovery_seen = TRUE
	queue_recovery_check()

/obj/item/bodypart/attach_limb(mob/living/carbon/C, special)
	. = ..()
	var/datum/component/z121_serpent_digestion/digestion = C?.GetComponent(/datum/component/z121_serpent_digestion)
	digestion?.queue_recovery_check()

// 整体按腿、臂、头胸依次处理。部分体型的两条腿可能指向同一个部位。
/proc/z121_serpent_limbs()
	var/static/list/zones = list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_HEAD, BODY_ZONE_CHEST)
	return zones

/datum/component/z121_serpent_belly
	dupe_mode = COMPONENT_DUPE_UNIQUE
	// 每一份腹中余地都是一个独立容器，彼此不影响消化与释放。
	var/list/stomachs = list()
	var/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly/belly_spell
	var/channeling = FALSE
	var/gulping = FALSE
	var/interrupted = FALSE
	var/list/damage_snapshot
	var/mob/living/channel_target
	var/list/channel_grabs = list()
	var/channel_size
	var/channel_big
	var/releasing = FALSE
	var/pending_damage = FALSE
	var/pending_before = 0
	var/obj/item/bodypart/pending_part
	var/datum/z121_serpent_audio/action_audio
	// 开关属于宿主，空腹时也能预先设置，换一名猎物不会自动重置。
	var/digestion_enabled = TRUE
	// 完全消化：人形猎物连骨架也一并化尽，不留残骸；动物仍按屠宰残余处理。
	var/full_digestion = FALSE
	// 胃袋失效时暂停消化，只在刚失效时提示一次。
	var/stomach_halt_warned = FALSE
	// 蛇腹自己塞进宿主体内的肚子，原本已有腹部器官时不重复插入。
	var/obj/item/organ/belly/added_belly
	// 互动状态：双手托着肚子时减速减半，失去空闲手就自动放下。
	var/belly_held = FALSE
	// 托着肚子时占住双手的握持物，与提衣摆同理：松手、被打掉都会解除托举。
	var/list/hold_grips = list()
	// 揉按带来的消化加速窗口，以及各互动的冷却。
	var/kneading_since = 0
	var/kneading_until = 0
	var/next_knead = 0
	var/next_press = 0
	// 抚摸、晃动、托起共用一段短冷却，避免连着点出一串动作与音效。
	var/next_gesture = 0

/datum/component/z121_serpent_belly/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	var/mob/living/carbon/human/host = parent
	belly_spell = new
	host.mob_spell_list |= belly_spell
	belly_spell.Grant(host)
	// 授予后立刻按当前形态刷新名称与图标，初始即为“吞入”。
	belly_spell.apply_mode()
	ADD_TRAIT(host, "蛇腹者", REF(src))
	GLOB.roguetraits["蛇腹者"] = span_info("我的饥饿有着蛇的耐性。握牢血肉，便能慢慢将其纳入腹中；庞然之物难咽，金铁与腐败更会留下苦楚。腹中以一份为底，体质到 12 便再多一份，本身是大块头则另添一份；体型庞大的猎物要占去双份余地。腹中的灼烧会一点点蚀去全身血肉，烧到残废的肢体便不再分摊灼烧；等全身尽废，才会一并化为白骨、连脏腑一起化尽，那具躯体也随之死去。此后须由我主动将其吐出。腹部之人挣不脱，却会叫我恶心；胸腹受创时，隔着血肉的闷响也会透进腹中。")
	RegisterSignal(host, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(on_host_lost))
	RegisterSignal(host, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_update))
	RegisterSignal(host, COMSIG_MOB_APPLY_DAMGE, PROC_REF(on_damage_applied))
	RegisterSignal(host, COMSIG_MOB_ORGAN_REMOVED, PROC_REF(on_organ_removed))
	RegisterSignal(host, COMSIG_CARBON_PRE_VOMIT, PROC_REF(on_pre_vomit))
	// 变形、夺舍、看管等会让心智离开这具身体，腹中猎物必须先放出来。
	RegisterSignal(host, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, PROC_REF(on_mind_left))

// 腹中容量以一份为底：体质到 12 再多一份，宿主本身是大块头则另添一份。
/datum/component/z121_serpent_belly/proc/belly_capacity()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return 0
	var/capacity = 1
	if(host.STACON >= 12)
		capacity++
	if(HAS_TRAIT(host, TRAIT_BIGGUY))
		capacity++
	return capacity

// 体型庞大的猎物占两份余地，其余的占一份。
/datum/component/z121_serpent_belly/proc/prey_slots(mob/living/prey)
	if(QDELETED(prey))
		return 1
	if(prey.mob_size >= MOB_SIZE_LARGE || HAS_TRAIT(prey, TRAIT_BIGGUY))
		return 2
	return 1

/datum/component/z121_serpent_belly/proc/space_taken()
	var/used = 0
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive))
			continue
		used += prey_slots(belly.captive)
	return used

/datum/component/z121_serpent_belly/proc/can_fit(mob/living/prey)
	if(QDELETED(prey))
		return FALSE
	return space_taken() + prey_slots(prey) <= belly_capacity()

// 腹中猎物入腹时的完整分量之和：不随消化缩水，用来判断何时撑破衣物。
/datum/component/z121_serpent_belly/proc/total_size()
	var/size = 0
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive) || !belly.digestion)
			continue
		size += belly.digestion.size_factor
	return size

// 每份猎物至少占一份余地，所以「还有猎物」与「占用了空间」是同一件事。
/datum/component/z121_serpent_belly/proc/has_captive()
	return space_taken() > 0

// 腹中正在消化、且有未蚀尽血肉的第一只容器，负责呈现与吐出的提示。
// 已蚀成白骨的容器不再抢占呈现，否则排在后面的猎物会一直没有进度条与腹鸣提示。
/datum/component/z121_serpent_belly/proc/active_stomach()
	var/obj/effect/z121_serpent_stomach/fallback
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive))
			continue
		if(belly.digestion?.can_burn())
			return belly
		if(!fallback)
			fallback = belly
	return fallback

/datum/component/z121_serpent_belly/proc/total_mass()
	var/mass = 0
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(!QDELETED(belly))
			mass += belly.remaining_mass()
	return mass

// 移动减速按腹中残余的总量结算，容器增减时统一刷新。
/datum/component/z121_serpent_belly/proc/refresh_speed()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	var/mass = total_mass()
	if(mass > 0)
		// 双手托着肚子时分担一半负担；放下或腾不出手就恢复原本的沉重。
		host.add_movespeed_modifier("z121_serpent_belly", multiplicative_slowdown = belly_held ? mass * 0.5 : mass, override = TRUE)
	else
		// 腹中吐空后托举自然解除，免得下次吞人时白得一份减负。
		belly_held = FALSE
		clear_hold_grips()
		host.remove_movespeed_modifier("z121_serpent_belly")

// 腹中一旦有分量，就显出鼓起的肚子并撑破上衣；吐空后把自己加的那份肚子收回去。
// 复用「臃肿」与卵生所用的同一个腹部器官与贴图，避免另做一套外观。
/datum/component/z121_serpent_belly/proc/refresh_belly_visual()
	var/mob/living/carbon/human/host = parent
	if(!istype(host) || QDELETED(host))
		return
	if(host.stat == DEAD || !has_captive())
		if(!QDELETED(added_belly) && added_belly.owner == host)
			QDEL_NULL(added_belly)
			host.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
		return
	// 卵生、臃肿等来源已经给了腹部器官，就直接沿用，不再叠加一层。
	if(!host.getorganslot(ORGAN_SLOT_BELLY))
		added_belly = new()
		// 临时外观不能作为手术材料取出，已有的真实器官不受影响。
		added_belly.organ_flags |= ORGAN_SURGERY_HIDDEN | ORGAN_INTERNAL_ONLY
		added_belly.Insert(host)
		added_belly.build_colors_for_accessory(null)
		host.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	// 分量够沉（一点五份以上）才会撑破上衣；只容下一份普通猎物还撑不破衣料。
	// 这里按猎物入腹时的完整分量计，不随消化缩水，免得第二个吞得晚就永远不爆。
	if(host.wear_shirt && total_size() >= 1.5)
		var/obj/item/clothing/shirt = host.wear_shirt
		if(host.dropItemToGround(shirt))
			shirt.obj_break()
			to_chat(host, span_userdanger("我感觉我吃得太多了……我的上衣被撑破了！"))

/datum/component/z121_serpent_belly/RegisterWithParent()
	. = ..()
	ensure_serpent_verbs()
	RegisterSignal(parent, COMSIG_MOB_LOGIN, PROC_REF(ensure_serpent_verbs))

/datum/component/z121_serpent_belly/proc/ensure_serpent_verbs()
	SIGNAL_HANDLER
	var/mob/living/carbon/human/host = parent
	if(!QDELETED(host))
		add_verb(host, list(
			/mob/living/carbon/human/proc/z121_serpent_toggle_digestion,
			/mob/living/carbon/human/proc/z121_serpent_toggle_full_digestion,
			/mob/living/carbon/human/proc/z121_serpent_pat,
			/mob/living/carbon/human/proc/z121_serpent_shake,
			/mob/living/carbon/human/proc/z121_serpent_knead,
			/mob/living/carbon/human/proc/z121_serpent_press,
			/mob/living/carbon/human/proc/z121_serpent_hold,
		))

// 取组件；动词只可能残留在旧面板里，取不到时给一句提示即可。
/mob/living/carbon/human/proc/z121_serpent_belly_component()
	var/datum/component/z121_serpent_belly/ability = GetComponent(/datum/component/z121_serpent_belly)
	if(!ability)
		to_chat(src, span_warning("我的身体构造不允许这样做！"))
	return ability

// 互动动词统一挂在「蛇腹选项」分类下，只有带蛇腹者怪癖的角色才有这一页。
/mob/living/carbon/human/proc/z121_serpent_toggle_digestion()
	set name = "消化开关"
	// 归入「蛇腹选项」分类：状态面板会据此生成一个独立的蛇腹选项标签页，后续互动也放这里。
	set category = "蛇腹选项"
	set desc = "让腹中的消化暂歇，或继续尚未完成的消化。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	if(!ability)
		return
	ability.digestion_enabled = !ability.digestion_enabled
	for(var/obj/effect/z121_serpent_stomach/belly as anything in ability.stomachs)
		belly.update_presentation()
	if(ability.digestion_enabled)
		to_chat(src, span_notice("我不再压着腹中的饥饿，任由它一层层蚀下去。"))
	else
		to_chat(src, span_notice("我把腹中的饥饿按了回去，让它暂且伏在血肉深处。"))

/mob/living/carbon/human/proc/z121_serpent_toggle_full_digestion()
	set name = "蚀骨开关"
	set category = "蛇腹选项"
	set desc = "开启后，人形猎物的骨肉会被一并化尽，不留骨架；动物仍按屠宰残余处理。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	if(!ability)
		return
	ability.full_digestion = !ability.full_digestion
	if(ability.full_digestion)
		to_chat(src, span_notice("我不再收着胃里的酸液——此后吞下的人形，连骨头也留不下。"))
	else
		to_chat(src, span_notice("胃里的酸液重新安稳下来——此后吞下的人形，终归会剩下一副骨架。"))

/mob/living/carbon/human/proc/z121_serpent_pat()
	set name = "摸肚子"
	set category = "蛇腹选项"
	set desc = "隔着肚皮轻轻抚摸腹中的动静。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	ability?.pat_belly()

/mob/living/carbon/human/proc/z121_serpent_shake()
	set name = "晃肚子"
	set category = "蛇腹选项"
	set desc = "扶着腹部晃一晃，听一听里面的动静。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	ability?.shake_belly()

/mob/living/carbon/human/proc/z121_serpent_knead()
	set name = "揉肚子"
	set category = "蛇腹选项"
	set desc = "缓缓揉按腹部；消化开启时会催快腹中的灼蚀。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	ability?.knead_belly()

/mob/living/carbon/human/proc/z121_serpent_press()
	set name = "压肚子"
	set category = "蛇腹选项"
	set desc = "用力压下鼓胀的腹部，让其中的猎物喘不上气。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	ability?.press_belly()

/mob/living/carbon/human/proc/z121_serpent_hold()
	set name = "托起肚子"
	set category = "蛇腹选项"
	set desc = "用双手从腹下托住肚子，减轻负担；需要双手空着。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = z121_serpent_belly_component()
	ability?.toggle_hold()

// 让腹中所有活着的猎物都收到同一句感受。
/datum/component/z121_serpent_belly/proc/notify_captives(message)
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(!QDELETED(belly) && !QDELETED(belly.captive))
			to_chat(belly.captive, message)

// 只将本次计时与加速窗口重合的时长再计一次，避免揉按瞬间补烧。
/datum/component/z121_serpent_belly/proc/kneading_bonus(elapsed)
	return max(0, min(world.time, kneading_until) - max(world.time - elapsed, kneading_since))

// 互动时的躯体小动作：只挪贴图像素，不改变所在格，收尾一律回到原位置。
/datum/component/z121_serpent_belly/proc/play_belly_anim(kind)
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	var/ox = host.pixel_x
	var/oy = host.pixel_y
	switch(kind)
		if("pat")
			animate(host, pixel_y = oy - 2, time = 2)
			animate(pixel_y = oy, time = 2)
			animate(pixel_y = oy - 2, time = 2)
			animate(pixel_y = oy, time = 2)
		if("shake")
			// 左右连着荡两下，像是被腹里的分量带着晃。
			animate(host, pixel_x = ox - 2, time = 1)
			animate(pixel_x = ox + 2, time = 2)
			animate(pixel_x = ox - 1, time = 1)
			animate(pixel_x = ox, time = 1)
		if("knead")
			// 慢慢往下压、再慢慢抬起，节奏与揉按一致。
			animate(host, pixel_y = oy - 2, time = 3)
			animate(pixel_y = oy, time = 3)
		if("press")
			// 猛地沉一下再弹回，配合重压的手感。
			animate(host, pixel_y = oy - 5, time = 5)
			animate(pixel_y = oy, time = 1)
		if("hold")
			// 先微微下沉蓄力，再把肚子往上托起一点，最后缓缓落回自然的姿态。
			animate(host, pixel_y = oy - 1, time = 2)
			animate(pixel_y = oy + 3, time = 2)
			animate(pixel_y = oy + 1, time = 2)
			animate(pixel_y = oy, time = 4, easing = SINE_EASING)
		if("release")
			// 手一松，肚子先往下坠一截，再慢慢回正，留一点沉甸甸的余韵。
			animate(host, pixel_y = oy - 3, time = 2)
			animate(pixel_y = oy - 1, time = 3)
			animate(pixel_y = oy, time = 6, easing = SINE_EASING)

// 摸肚子：纯互动，旁人与腹中猎物都看得见。
/datum/component/z121_serpent_belly/proc/pat_belly()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	if(space_taken() <= 0)
		to_chat(host, span_warning("我的腹中空空荡荡，没什么可摸的。"))
		return
	if(world.time < next_gesture)
		to_chat(host, span_warning("手还没停下来，先缓一缓。"))
		return
	next_gesture = world.time + 3 SECONDS
	host.visible_message(span_notice("[host]用手掌轻轻抚过隆起的腹部。"), span_notice("我用手掌轻轻抚过隆起的腹部，掌下的温热动了动。"))
	playsound(host, z121_vore_sound("squish"), 25, TRUE)
	play_belly_anim("pat")
	notify_captives(span_notice("外间有只手掌缓缓抚过肉壁，温热而有节奏。"))

// 晃肚子：纯互动。
/datum/component/z121_serpent_belly/proc/shake_belly()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	if(space_taken() <= 0)
		to_chat(host, span_warning("我的腹中空空荡荡，没什么可晃的。"))
		return
	if(world.time < next_gesture)
		to_chat(host, span_warning("腹部还没静下来，先缓一缓。"))
		return
	next_gesture = world.time + 3 SECONDS
	host.visible_message(span_notice("[host]扶着腹部晃了晃，肚皮荡起一阵波纹。"), span_notice("我扶着腹部晃了晃，里面传来闷闷的晃荡声。"))
	playsound(host, z121_vore_sound("walkslosh"), 35, TRUE)
	play_belly_anim("shake")
	notify_captives(span_notice("整具身躯被晃得左右荡开，肉壁一阵翻搅。"))

// 揉肚子：消化开着就把灼蚀催得更急，关着只作安抚。
/datum/component/z121_serpent_belly/proc/knead_belly()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host) || host.incapacitated())
		return
	if(world.time < next_knead)
		to_chat(host, span_warning("手上还留着余力，先缓一缓再揉。"))
		return
	if(space_taken() <= 0)
		to_chat(host, span_warning("我的腹中空空荡荡，没什么可揉的。"))
		return
	next_knead = world.time + 5 SECONDS
	if(digestion_enabled && stomach_functional())
		if(world.time >= kneading_until)
			kneading_since = world.time
		kneading_until = world.time + 30 SECONDS
		host.visible_message(span_notice("[host]双手按着腹部缓缓揉动，肚皮下透出一阵不寻常的燥热。"), span_notice("我双手按着腹部缓缓揉动，把腹中的灼蚀推得更急。"))
		playsound(host, z121_vore_sound("squish"), 35, TRUE)
		playsound(host, z121_vore_sound("growl"), 30, TRUE)
		play_belly_anim("knead")
		notify_captives(span_userdanger("腹外的揉按把蚀痛搅得更急，皮肉一阵阵发烫。"))
	else
		host.visible_message(span_notice("[host]双手按着腹部缓缓揉动。"), span_notice("我双手按着腹部缓缓揉动，里面的动静慢慢平息下去。"))
		playsound(host, z121_vore_sound("squish"), 35, TRUE)
		play_belly_anim("knead")
		notify_captives(span_notice("外间的手掌缓缓揉过肉壁，闷闷的，倒带着些安抚。"))

// 压肚子：给腹中猎物一记耐力上的重压，有使用间隔。
/datum/component/z121_serpent_belly/proc/press_belly()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host) || host.incapacitated())
		return
	if(space_taken() <= 0)
		to_chat(host, span_warning("我的腹中空空荡荡，没什么可压的。"))
		return
	if(world.time < next_press)
		to_chat(host, span_warning("刚压过一回，得等腹部缓一缓。"))
		return
	next_press = world.time + 8 SECONDS
	host.visible_message(span_notice("[host]双手重重压了一下鼓胀的腹部。"), span_notice("我双手压着鼓胀的腹部往下按，里面的挣动一下子乱了。"))
	playsound(host, z121_vore_sound("struggle"), 40, TRUE)
	play_belly_anim("press")
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive))
			continue
		belly.captive.stamina_add(rand(20, 35))
		to_chat(belly.captive, span_userdanger("外间的力道隔着血肉狠狠压下来，四肢一阵酸软。"))

// 托起肚子：双手捧住腹下，减速减半；腾不出手就自动放下。
/datum/component/z121_serpent_belly/proc/toggle_hold()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	if(belly_held)
		release_hold("我放下托着腹部的手，那团分量又沉沉坠了回来。")
		return
	if(space_taken() <= 0)
		to_chat(host, span_warning("我的腹中空空荡荡，没什么需要托着的。"))
		return
	if(world.time < next_gesture)
		to_chat(host, span_warning("刚托过一回，先缓一缓。"))
		return
	// 双手都空着才能托：和提衣摆一样，往两只手里塞握持物把手占住。
	var/list/free = z121_serpent_free_hands(host)
	if(length(free) < 2)
		to_chat(host, span_warning("我得腾出双手，才能从下头把肚子托起来。"))
		return
	var/list/grips = list()
	for(var/i in 1 to 2)
		var/obj/item/z121_belly_grip/grip = new(host)
		grip.controller = src
		if(!host.put_in_hand(grip, free[i]))
			grip.controller = null
			qdel(grip)
			for(var/obj/item/z121_belly_grip/placed as anything in grips)
				placed.controller = null
				qdel(placed)
			to_chat(host, span_warning("我腾不出双手，托不住这副肚子。"))
			return
		grips += grip
	hold_grips = grips
	next_gesture = world.time + 3 SECONDS
	belly_held = TRUE
	refresh_speed()
	host.visible_message(span_notice("[host]双手从腹下托住了沉甸甸的肚子。"), span_notice("我双手从腹下托住肚子，脚步顿时轻了些。"))
	playsound(host, z121_vore_sound("squish"), 30, TRUE)
	play_belly_anim("hold")

// 解除托举：先撤掉占手的握持物，再恢复原本的沉重。握持物被拿掉时也会走这里。
/datum/component/z121_serpent_belly/proc/release_hold(message)
	var/mob/living/carbon/human/host = parent
	clear_hold_grips()
	if(!belly_held)
		return
	belly_held = FALSE
	refresh_speed()
	if(QDELETED(host))
		return
	host.visible_message(span_notice("[host]放下了托着腹部的手。"), span_notice(message))
	playsound(host, z121_vore_sound("squish"), 25, TRUE)
	play_belly_anim("release")

// 收回占手的托腹握持物，不与握持物自身的松手回调互相递归。
/datum/component/z121_serpent_belly/proc/clear_hold_grips()
	var/list/grips = hold_grips
	hold_grips = list()
	for(var/obj/item/z121_belly_grip/grip as anything in grips)
		if(QDELETED(grip))
			continue
		grip.controller = null
		qdel(grip)

// 双手是否还握着那两只托腹握持物；被换成别的东西就算失手。
/datum/component/z121_serpent_belly/proc/hold_intact()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return FALSE
	var/found = 0
	for(var/obj/item/held as anything in host.held_items)
		if(istype(held, /obj/item/z121_belly_grip) && (held in hold_grips))
			found++
	return found >= 2

// 一次倒空腹中所有容器：只让主容器（或第一个）出声与提示，其余静默释放。
/datum/component/z121_serpent_belly/proc/flush_stomachs(obj/effect/z121_serpent_stomach/primary, silent = FALSE)
	if(!length(stomachs))
		return
	var/first = TRUE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = primary ? belly != primary : !first
		belly.silent_release = silent
		first = FALSE
		qdel(belly)

// 呕吐前放出腹中之物。改用信号，不再覆写核心的 human/vomit。
/datum/component/z121_serpent_belly/proc/on_pre_vomit(datum/source)
	SIGNAL_HANDLER
	// 一次呕吐会把腹中的所有容器连同残渣一并倒出来，只让第一个出声。
	flush_stomachs()

/datum/component/z121_serpent_belly/Destroy()
	interrupted = TRUE
	QDEL_NULL(action_audio)
	clear_channel_signals()
	belly_held = FALSE
	clear_hold_grips()
	flush_stomachs(null, TRUE)
	stomachs = list()
	if(parent && !QDELETED(parent))
		// 组件正在销毁时，容器的 Destroy 会跳过对组件的回调。
		refresh_speed()
		refresh_belly_visual()
		var/mob/host = parent
		UnregisterSignal(host, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_HEALTH_UPDATE, COMSIG_MOB_LOGIN, COMSIG_MOB_APPLY_DAMGE, COMSIG_MOB_ORGAN_REMOVED, COMSIG_CARBON_PRE_VOMIT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF))
		remove_verb(host, list(
			/mob/living/carbon/human/proc/z121_serpent_toggle_digestion,
			/mob/living/carbon/human/proc/z121_serpent_toggle_full_digestion,
			/mob/living/carbon/human/proc/z121_serpent_pat,
			/mob/living/carbon/human/proc/z121_serpent_shake,
			/mob/living/carbon/human/proc/z121_serpent_knead,
			/mob/living/carbon/human/proc/z121_serpent_press,
			/mob/living/carbon/human/proc/z121_serpent_hold,
		))
		REMOVE_TRAIT(host, "蛇腹者", REF(src))
		host.mob_spell_list -= belly_spell
	QDEL_NULL(belly_spell)
	damage_snapshot = null
	return ..()

/datum/component/z121_serpent_belly/proc/on_host_lost()
	SIGNAL_HANDLER
	interrupted = TRUE
	QDEL_NULL(action_audio)
	belly_held = FALSE
	clear_hold_grips()
	flush_stomachs()

// 心智转移到其他身体时释放猎物和残骸，避免它们被留在旧躯壳里。
/datum/component/z121_serpent_belly/proc/on_mind_left(datum/source)
	SIGNAL_HANDLER
	if(!length(stomachs))
		return
	to_chat(source, span_warning("这副躯壳即将脱出我的心神，腹中的分量被一并挤了出去。"))
	on_host_lost()

// 胃袋是否还能工作：缺失、标记损坏、或损伤已满都视为失效。
/datum/component/z121_serpent_belly/proc/stomach_functional()
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return FALSE
	var/obj/item/organ/stomach/gut = host.getorganslot(ORGAN_SLOT_STOMACH)
	return gut && !(gut.organ_flags & ORGAN_FAILING) && gut.damage < gut.maxHealth

// 胃袋被摘除时，腹中的分量留不住，会连同胃里的东西一起吐出来。
/datum/component/z121_serpent_belly/proc/on_organ_removed(datum/source, obj/item/organ/removed, special, drop_if_replaced)
	SIGNAL_HANDLER
	if(!istype(removed, /obj/item/organ/stomach) || !length(stomachs))
		return
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	if(host.stat == DEAD)
		flush_stomachs()
		return
	to_chat(host, span_warning("胃袋被摘去了，腹中的分量再也留不住……"))
	// 先自己清空：宿主若带毒素之爱，vomit 会在发出 PRE_VOMIT 前就返回，猎物会被困住。
	flush_stomachs()
	// 呕吐只作表现，允许它自己睡眠，所以异步。
	INVOKE_ASYNC(host, TYPE_PROC_REF(/mob/living/carbon, vomit))

// apply_damage 的第一行就会发出该信号，带伤害数值、类型与实际部位。
/datum/component/z121_serpent_belly/proc/on_damage_applied(datum/source, damage, damagetype, def_zone)
	SIGNAL_HANDLER
	if(damagetype != BRUTE || !damage || !has_captive())
		return
	var/mob/living/carbon/human/host = parent
	var/obj/item/bodypart/part
	if(isbodypart(def_zone))
		part = def_zone
	else if(def_zone)
		part = host.get_bodypart(check_zone(def_zone))
	if(!part || part.body_zone != BODY_ZONE_CHEST)
		return
	if(!pending_damage || pending_part != part)
		pending_before = part.brute_dam
		pending_part = part
		pending_damage = TRUE
	// 伤害在信号之后才写入，等这一拍结束再读实际增量。
	addtimer(CALLBACK(src, PROC_REF(resolve_pending_damage)), 0)

/datum/component/z121_serpent_belly/proc/resolve_pending_damage()
	if(!pending_damage)
		return
	var/obj/item/bodypart/part = pending_part
	var/before = pending_before
	pending_damage = FALSE
	pending_part = null
	if(QDELETED(src) || !part || QDELETED(part) || !has_captive())
		return
	var/mob/living/carbon/human/host = parent
	var/delta = part.brute_dam - before
	if(delta <= 0)
		// 胸部已满伤残废时，任何命中的力道都足以把腹中之物顶出来。
		if(part.brute_dam < part.max_damage - 0.1)
			return
		if(QDELETED(host) || host.stat == DEAD)
			return
		to_chat(host, span_warning("残破的胸腹再也受不住这一下，胃里的东西直涌上来！"))
		host.vomit()
		return
	apply_belly_impact(delta)

// 腹部受击只让整腹的猎物一起感到震荡，不再对他们造成伤害。
/datum/component/z121_serpent_belly/proc/apply_belly_impact(damage)
	var/mob/living/carbon/human/host = parent
	if(QDELETED(src) || QDELETED(host) || damage <= 0 || !has_captive())
		return
	var/disgust = clamp(round(damage * 4 / max(10, host.STACON)), 1, 10)
	host.adjust_disgust(disgust)
	// 腹中所有还活着的猎物都会收到同一句震荡提示。
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive) || belly.captive.stat == DEAD)
			continue
		to_chat(belly.captive, span_userdanger("外间的力道隔着血肉砸了进来！"))
	to_chat(host, span_warning("腹中传来一声闷响，一阵恶心随之翻起。"))
	// 只有恶心已经积到"非常反感"以上，腹部受击才可能直接催吐。
	if(host.stat != DEAD && host.disgust >= 50 && prob(clamp(damage, 3, 20)))
		to_chat(host, span_warning("腹中猛地一震，胃里的东西直往喉头涌！"))
		host.vomit()

// 检查具体抓取物，而不是仅凭拖拽变量；优先吞入当前手中的目标。
/datum/component/z121_serpent_belly/proc/grabbed_target()
	var/mob/living/carbon/human/host = parent
	var/obj/item/grabbing/active_grab = host.get_active_held_item()
	if(istype(active_grab) && isliving(active_grab.grabbed))
		return active_grab.grabbed
	for(var/obj/item/grabbing/grab in host.held_items)
		if(isliving(grab.grabbed))
			return grab.grabbed
	return null

/datum/component/z121_serpent_belly/proc/can_swallow(mob/living/target)
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host) || QDELETED(target) || target == host || !can_fit(target))
		return FALSE
	if(host.incapacitated() || host.stat == DEAD)
		return FALSE
	if(!host.getorganslot(ORGAN_SLOT_STOMACH))
		return FALSE
	// 金属构装体也能吞下，只是它们的肢体蚀不动，消化时会被跳过。
	if(!(target.mob_biotypes & (MOB_ORGANIC | MOB_UNDEAD)) || (target.mob_biotypes & MOB_SPIRIT) || target.incorporeal_move)
		return FALSE
	// 双方必须在地面，防止嵌套吞入和跨容器抓取；固定在家具上时须先解除固定。
	if(!isturf(host.loc) || !isturf(target.loc) || !host.Adjacent(target) || target.buckled || length(target.buckled_mobs))
		return FALSE
	// 沿用原版扒装备的判定：目标站着、处于战斗姿态且未被束缚时绷紧身体，吞不进去。
	if(target_braced(target))
		return FALSE
	var/datum/component/z121_serpent_belly/other = target.GetComponent(/datum/component/z121_serpent_belly)
	if(other?.has_captive())
		return FALSE
	for(var/obj/item/grabbing/grab in host.held_items)
		if(!QDELETED(grab) && grab.grabbee == host && grab.grabbed == target)
			return TRUE
	return FALSE

// 与原版扒装备一致：站立、处于战斗姿态且未被束缚的目标会绷紧身体，令吞咽无从着力。
// 动物默认就处在战斗姿态，却不会为抗拒吞咽而绷紧躯体，因此不受这条限制。
/datum/component/z121_serpent_belly/proc/target_braced(mob/living/target)
	if(!isliving(target) || isanimal(target))
		return FALSE
	var/mob/living/prey = target
	return prey.cmode && (prey.mobility_flags & MOBILITY_STAND) && !prey.restrained()

// 分别记录每个肢体和器官，避免总生命值未变或不同伤害相互抵消而漏判。
/datum/component/z121_serpent_belly/proc/read_damage()
	var/mob/living/carbon/human/host = parent
	var/list/result = list("氧气" = host.getOxyLoss(), "毒素" = host.getToxLoss(), "克隆" = host.getCloneLoss())
	for(var/obj/item/bodypart/part in host.bodyparts)
		result["[REF(part)]蛮力"] = part.brute_dam
		result["[REF(part)]灼烧"] = part.burn_dam
	for(var/obj/item/organ/organ in host.internal_organs)
		result[REF(organ)] = organ.damage
	return result

/datum/component/z121_serpent_belly/proc/on_health_update()
	SIGNAL_HANDLER
	if(!channeling || interrupted || QDELETED(parent))
		return
	var/list/current = read_damage()
	for(var/key in current)
		if(current[key] > damage_snapshot[key])
			interrupted = TRUE
			break
	damage_snapshot = current

/datum/component/z121_serpent_belly/proc/channel_valid(mob/living/target)
	if(QDELETED(src) || !channeling || interrupted || !can_swallow(target))
		return FALSE
	if(target.mob_size != channel_size || !!HAS_TRAIT(target, TRAIT_BIGGUY) != channel_big)
		interrupted = TRUE
		return FALSE
	on_health_update()
	return !interrupted

// 抓取断开或离开相邻范围时立刻锁定失败，不能同一轮内重新抓住来续上读条。
/datum/component/z121_serpent_belly/proc/on_channel_move()
	SIGNAL_HANDLER
	if(!channeling)
		return
	// 吞咽同样要求站定，移动即打断。
	if(gulping || !can_swallow(channel_target))
		interrupted = TRUE

/datum/component/z121_serpent_belly/proc/on_grab_deleted(datum/source)
	SIGNAL_HANDLER
	channel_grabs -= source
	if(channeling && !length(channel_grabs))
		interrupted = TRUE

/datum/component/z121_serpent_belly/proc/clear_channel_signals()
	if(parent)
		UnregisterSignal(parent, COMSIG_MOVABLE_MOVED)
	if(channel_target)
		UnregisterSignal(channel_target, COMSIG_MOVABLE_MOVED)
	for(var/obj/item/grabbing/grab as anything in channel_grabs)
		UnregisterSignal(grab, COMSIG_QDELETING)
	channel_grabs.Cut()
	channel_target = null

/datum/component/z121_serpent_belly/proc/gulp_valid()
	if(QDELETED(src) || !channeling || interrupted)
		return FALSE
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host) || host.stat == DEAD || host.incapacitated())
		return FALSE
	on_health_update()
	return !interrupted

// 吞吐互斥：吞入、吞咽与吐出同一时间只能进行一项。
/datum/component/z121_serpent_belly/proc/busy()
	if(!channeling && !releasing)
		return FALSE
	var/mob/living/carbon/human/host = parent
	to_chat(host, span_warning("我正忙着，分不出余力。"))
	return TRUE

// 吞入与吞咽共用同一套读条状态：记录伤害快照，并把移动视为打断。
/datum/component/z121_serpent_belly/proc/begin_channel(mob/living/target)
	channeling = TRUE
	interrupted = FALSE
	channel_target = target
	damage_snapshot = read_damage()
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_channel_move))
	if(target)
		RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_channel_move))

/datum/component/z121_serpent_belly/proc/end_channel()
	channeling = FALSE
	gulping = FALSE
	damage_snapshot = null
	clear_channel_signals()

// 吞咽：读条压下腹中翻搅的恶心，受伤、移动或失能都会打断。
/datum/component/z121_serpent_belly/proc/gulp()
	var/mob/living/carbon/human/host = parent
	if(busy())
		return FALSE
	if(host.doing || host.stat == DEAD || host.incapacitated())
		return FALSE
	if(host.disgust <= 0)
		to_chat(host, span_notice("腹中并无翻涌的恶心，无需强咽。"))
		return FALSE
	gulping = TRUE
	begin_channel()
	to_chat(host, span_notice("我收拢喉腹，慢慢把那股翻涌咽回去。"))
	var/completed = do_mob(host, host, (3 SECONDS), extra_checks = CALLBACK(src, PROC_REF(gulp_valid)))
	end_channel()
	if(QDELETED(src))
		return FALSE
	if(!completed)
		if(!QDELETED(host))
			to_chat(host, span_warning("喉间的翻搅没能压下去。"))
		return FALSE
	// 与猎物一侧同步削弱：一次吞咽只能压回一小截，来回拉锯而不是一键清空。
	host.adjust_disgust(-18)
	playsound(host, z121_vore_sound("squish"), 35, TRUE)
	to_chat(host, span_notice("我咽下喉间的翻涌，腹中的搅动平息了些。"))
	host.visible_message(span_warning("[host]喉间艰难地滚动了一下，像是把什么强咽了回去。"))
	return TRUE

/datum/component/z121_serpent_belly/proc/swallow()
	var/mob/living/carbon/human/host = parent
	if(busy())
		return FALSE
	if(!host.getorganslot(ORGAN_SLOT_STOMACH))
		to_chat(host, span_warning("我没有胃袋，咽不下任何东西。"))
		return FALSE
	var/mob/living/target = grabbed_target()
	// 对方正绷着身子时先给出专门提示，避免和抓取、腹部占用等失败混在一起。
	if(target_braced(target))
		to_chat(host, span_warning("对方绷得太紧，喉腹使不上力，我吞不下去。"))
		return FALSE
	if(!can_swallow(target) || host.doing)
		if(target && !QDELETED(target) && target != host && !can_fit(target))
			// 腹中分量由体质决定，大型猎物又要占去双份余地，分开给提示。
			if(has_captive())
				to_chat(host, span_warning("腹中已经没有足够的余地再容下一份躯体了。"))
			else
				to_chat(host, span_warning("这份分量太沉，我的腹中还容不下如此庞大的猎物。"))
		else
			to_chat(host, span_warning("我须握牢近旁的血肉；彼此都得脱离座椅、坐骑或藏身之处。"))
		return FALSE
	channel_size = target.mob_size
	channel_big = !!HAS_TRAIT(target, TRAIT_BIGGUY)
	var/factor = z121_serpent_size(target)
	begin_channel(target)
	for(var/obj/item/grabbing/grab in host.held_items)
		if(grab.grabbed == target)
			channel_grabs += grab
			RegisterSignal(grab, COMSIG_QDELETING, PROC_REF(on_grab_deleted))
	swallow_message(host, target, factor, "开始")
	action_audio = new(host, factor, TRUE)
	log_combat(host, target, "开始吞入")
	// do_mob 使用固定时间，不受施法速度或技能影响；普通体型二十秒，大型按体型系数延长。
	// double_progress 让猎物也看到读条，进度条显示在吞噬者身上。
	var/completed = do_mob(host, target, (20 SECONDS) * factor, double_progress = 1, extra_checks = CALLBACK(src, PROC_REF(channel_valid), target))
	if(QDELETED(src))
		return FALSE
	completed = completed && channel_valid(target)
	end_channel()
	QDEL_NULL(action_audio)
	if(!completed)
		if(!QDELETED(host))
			swallow_message(host, target, factor, "中断")
		return FALSE
	var/metal = FALSE
	for(var/obj/item/item in target.get_equipped_items(include_pockets = FALSE, include_beltslots = FALSE))
		// 背部挂载武器、嘴里叼着的物品不算穿戴装备。
		if(ishuman(target))
			var/mob/living/carbon/human/human_target = target
			if(item == human_target.backr || item == human_target.backl || item == human_target.mouth)
				continue
		if(z121_serpent_metal_equipment(item))
			metal = TRUE
			break
	var/obj/effect/z121_serpent_stomach/belly = new(host, src)
	if(QDELETED(belly))
		return FALSE
	stomachs += belly
	// 解除双方与外界的抓取，避免腹中人把地面目标一并拖入或被旧抓取拉出。
	host.stop_pulling()
	target.stop_pulling()
	for(var/obj/item/grabbing/grab as anything in target.grabbedby?.Copy())
		qdel(grab)
	belly.admit(target)
	if(QDELETED(belly) || !belly.captive_valid())
		if(!QDELETED(belly))
			qdel(belly)
		return FALSE
	// 第一份猎物落腹即显出肚子，并撑破上衣。
	refresh_belly_visual()
	swallow_message(host, target, factor, "完成")
	// 落进腹中的那一下水声，宣告吞咽结束。
	playsound(host, z121_vore_sound("squish"), z121_serpent_volume(factor), TRUE)
	log_combat(host, target, "吞入")
	if(metal)
		to_chat(host, span_userdanger("坚硬的金铁刮过内里，一阵锐痛猛地绞住了我的腹部！"))
		host.adjustBruteLoss(20)
	return TRUE

/datum/component/z121_serpent_belly/proc/swallow_message(mob/living/host, mob/living/target, factor, phase)
	var/size_index = z121_serpent_tier(factor)
	var/list/outside
	var/list/inside
	switch(phase)
		if("开始")
			outside = list("[host]将[target]拢近唇边，喉间轻轻一动……", "[host]张开唇齿，将[target]缓缓纳入口中……", "[host]攥紧[target]，下颌缓缓张开，喉颈随吞咽起伏……", "[host]竭力张开下颌，绷紧身躯，艰难地一点点吞咽[target]……")
			inside = list("我将这小小的躯体拢近唇边，慢慢收拢喉间。", "我张开唇齿，缓缓容下眼前的躯体。", "我稳住手中的重量，任喉颈随着吞咽起伏。", "这份重量撑得下颌发紧，我绷紧身躯，艰难地一点点吞咽。")
		if("完成")
			outside = list("[host]轻轻收拢唇齿，[target]已不见踪影。", "随着[host]喉间一阵起伏，[target]终于消失在唇齿之间。", "[host]缓缓咽下最后一口，腹部随之鼓起，再看不见[target]的身影。", "[host]沉重地吐出一口气，绷紧的腹部低低坠起，[target]终于被完全容下。")
			inside = list("喉间一松，那点分量已悄然落下。", "最后一阵吞咽过去，腹中多了一份温沉的重量。", "我终于收拢唇齿，腹中的分量随着呼吸起伏。", "我艰难地咽尽，沉重的分量坠在腹中，连迈步也费力起来。")
		else
			outside = list("[host]喉间轻轻一滞，停下了吞咽。", "[host]忽然松开唇齿，吞咽的节律断了。", "[host]喉颈骤然绷紧，未竟的吞咽被迫停下。", "[host]身躯猛地一颤，再也维持不住那艰难的吞咽。")
			inside = list("喉间一滞，这一口没能咽下。", "唇齿不由得松开，我须重新稳住吞咽。", "喉间骤然绞紧，这番工夫算是白费了。", "我再也撑不住这份重量，艰难的吞咽戛然而止。")
	host.visible_message(span_warning(outside[size_index]), span_notice(inside[size_index]), ignored_mobs = target ? list(target) : null)
	if(!QDELETED(target) && target.stat != DEAD)
		if(phase == "开始")
			var/list/prey_text = list("唇齿的阴影将我笼住，我须趁隙挣脱！", "迫近的唇齿正缓缓收拢，我得赶快挣开！", "下颌在眼前骇人地张开，我得挣开抓握，或让疼痛迫使其松口！", "那艰难的吞咽正一点点将我拖近，我得趁束缚尚未合拢挣脱！")
			to_chat(target, span_userdanger(prey_text[size_index]))
		else if(phase == "中断")
			to_chat(target, span_notice("迫近的唇齿终于退开，这场吞咽停下了。"))

/datum/component/z121_serpent_belly/proc/on_release_move()
	SIGNAL_HANDLER
	interrupted = TRUE

// 吐出期间只要还有一份猎物留在容器里，就继续读条；全部脱出便自然结束。
/datum/component/z121_serpent_belly/proc/release_valid()
	var/mob/living/host = parent
	if(QDELETED(src) || interrupted || QDELETED(host) || host.incapacitated() || host.stat == DEAD)
		return FALSE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(!QDELETED(belly) && !QDELETED(belly.captive) && belly.captive.loc == belly)
			return TRUE
	return FALSE

// 吐出的读条：站定、失能或附加条件失效都会中断；结束后统一恢复状态。
/datum/component/z121_serpent_belly/proc/run_release_bar(delay, datum/callback/valid)
	var/mob/living/carbon/human/host = parent
	releasing = TRUE
	interrupted = FALSE
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_release_move))
	// 固定时长，不检查受伤或换手，也不受通用动作的速度倍率影响。
	var/start_time = world.time
	var/end_time = start_time + delay
	var/datum/progressbar/bar = new(host, delay, host)
	host.doing = TRUE
	var/completed = TRUE
	while(world.time < end_time)
		stoplag(1)
		if(QDELETED(src) || !host.doing || interrupted || (valid && !valid.Invoke()))
			completed = FALSE
			break
		bar.update(world.time - start_time)
	if(!QDELETED(host))
		host.doing = FALSE
	qdel(bar)
	if(QDELETED(src))
		return FALSE
	UnregisterSignal(host, COMSIG_MOVABLE_MOVED)
	releasing = FALSE
	return completed

// 一次把腹中所有容器一并吐出：主容器负责提示与音效，其余静默释放。
/datum/component/z121_serpent_belly/proc/release()
	var/mob/living/host = parent
	if(channeling || releasing || host.doing || host.incapacitated())
		return FALSE
	if(!has_captive())
		if(!length(stomachs))
			to_chat(host, span_warning("腹中空空，只有饥饿回应着我。"))
			return FALSE
		return release_remains()
	var/obj/effect/z121_serpent_stomach/primary = active_stomach()
	if(!primary)
		return release_remains()
	var/mass = total_mass()
	primary.release_message(mass, FALSE)
	primary.release_sound_mass = mass
	action_audio = new(host, mass, FALSE)
	var/completed = run_release_bar(max(1 SECONDS, (4 SECONDS) * mass), CALLBACK(src, PROC_REF(release_valid)))
	if(QDELETED(src))
		return FALSE
	QDEL_NULL(action_audio)
	completed = completed && release_valid()
	if(!completed)
		if(!QDELETED(host) && has_captive())
			to_chat(host, span_warning("翻涌卡在喉间，我得停稳身子，重新顺过这口气。"))
		return FALSE
	flush_stomachs(primary)
	return TRUE

// 读条期间也可能发生呕吐或摘胃，不再重复结算已经排空的残骸。
/datum/component/z121_serpent_belly/proc/remains_release_valid(obj/effect/z121_serpent_stomach/primary)
	var/mob/living/host = parent
	return !QDELETED(src) && !QDELETED(host) && !host.incapacitated() && !QDELETED(primary) && (primary in stomachs)

// 腹中只剩猎物遗留的物品与残骸：同样需要站定吐出，倒空后容器随之消失。
/datum/component/z121_serpent_belly/proc/release_remains()
	var/mob/living/carbon/human/host = parent
	// 空容器无需读条，先一并清掉，只留下确实还装着东西的。
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			stomachs -= belly
			continue
		if(!length(belly.contents))
			stomachs -= belly
			qdel(belly)
	if(!length(stomachs))
		return TRUE
	var/obj/effect/z121_serpent_stomach/primary = stomachs[1]
	primary.release_message(0, FALSE)
	if(!run_release_bar(2 SECONDS, CALLBACK(src, PROC_REF(remains_release_valid), primary)))
		if(!QDELETED(src) && !QDELETED(host) && length(stomachs))
			to_chat(host, span_warning("翻涌卡在喉间，我得停稳身子，重新顺过这口气。"))
		return FALSE
	primary.release_message(0, TRUE)
	flush_stomachs(primary)
	if(!QDELETED(host))
		playsound(host, z121_vore_sound("escape"), 35, TRUE)
		to_chat(host, span_notice("我把腹中的残渣和猎物遗留的东西一并吐了出来。"))
	return TRUE

/obj/effect/z121_serpent_stomach
	name = "蛇腹"
	desc = "温热的黑暗紧贴着躯体，周遭随呼吸缓缓收拢。若还有力气，便仍有抵抗的余地。"
	invisibility = INVISIBILITY_ABSTRACT
	anchored = TRUE
	resistance_flags = INDESTRUCTIBLE
	var/datum/component/z121_serpent_belly/controller
	var/mob/living/carbon/human/host
	var/mob/living/captive
	var/datum/component/z121_serpent_digestion/digestion
	var/turf/last_turf
	var/digestion_timer
	var/last_tick_time
	var/first_burn_remaining = 60 SECONDS
	var/burn_accum = 0
	var/effect_accum = 0
	// 挣扎的间隔与「挣脱」自带的点击冷却一致，只在直接调用时兜底。
	var/next_struggle = 0
	var/next_auto_struggle
	var/cleaning_up = FALSE
	var/releasing_captive = FALSE
	var/image/progress_image
	var/client/progress_client
	var/datum/component/rot/held_rot
	var/saved_del_on_death
	var/saved_can_have_ai
	var/saved_automated_movement
	var/saved_ai_status
	var/saved_human_mode
	var/datum/ai_controller/held_ai
	var/saved_ai_pause
	var/release_sound_mass
	var/silent_release = FALSE
	// 一次吐出多份猎物时，只有主容器负责提示与音效，其余的静默释放。
	var/quiet_release = FALSE
	// 腹中从一开始就没有可蚀血肉时，只在尝试消化时提示一次。
	var/no_flesh_warned = FALSE
	// 腐尸的恶心与压力只在第一次尝到腐味时结算一次，避免每十秒刷同样的提示。
	var/rot_taste_warned = FALSE
	// 消化时的腹鸣间隔，避免每秒都响。
	var/next_digest_sound = 0
	// 腹中有猎物时的脚步水声间隔，避免每一步都叠在一起。
	var/next_slosh = 0
	// 猎物被消化销毁后，腹中仍保管它的遗留物与残骸，容器不随之销毁。
	var/holding_remains = FALSE
	// 本次躺下后是否已经提示过入睡，避免每秒重复，也避免没闭眼就提示。
	var/bed_notice_sent = FALSE
	// 下一次补入睡计数的时刻，按床铺的节奏推进。
	var/next_sleep_boost = 0
	// 宿主被剖开肚子时，腹中猎物每次手术步骤只提示一次，避免重复刷屏。
	var/surgery_seen = FALSE
	var/surgery_notice_index = 0
	// 腹内的循环闷响：挂在猎物坐标上的短片段重发，灵魂离体后不再重发，声音自然结束。
	var/datum/looping_sound/z121_serpent_loop/belly_loop

/obj/effect/z121_serpent_stomach/Initialize(mapload, datum/component/z121_serpent_belly/new_controller)
	. = ..()
	// Validate before storing references or registering host signals.
	if(!ishuman(loc) || !istype(new_controller) || QDELETED(new_controller) || new_controller.parent != loc)
		return INITIALIZE_HINT_QDEL
	controller = new_controller
	host = loc
	last_turf = get_turf(host)
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_host_moved))
	RegisterSignal(host, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(host, COMSIG_MOB_CLIENT_LOGIN, PROC_REF(on_login))
	RegisterSignal(host, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))

/obj/effect/z121_serpent_stomach/proc/on_host_moved()
	SIGNAL_HANDLER
	var/turf/current = get_turf(host)
	if(current)
		last_turf = current
	// 腹中有活物时，走动会带出沉闷的水声，附近的人也能听见；多份猎物只由主容器出声。
	if(!is_primary())
		return
	if(captive && !QDELETED(captive) && world.time >= next_slosh)
		next_slosh = world.time + rand(3, 8)
		// 水声刻意压过环境音，让旁人注意到吞噬者腹中沉甸甸的分量。
		playsound(host, z121_vore_sound("walkslosh"), 55, TRUE)

// 主容器是腹中第一个还关着猎物的容器，只有它负责检视、进度条与走动的水声。
/obj/effect/z121_serpent_stomach/proc/is_primary()
	return !QDELETED(controller) && controller.active_stomach() == src

// 只有「在胃部进行器官处理」这一步才算胃开始被切除；胸腹其他手术不惊动腹中猎物。
/obj/effect/z121_serpent_stomach/proc/surgery_removing_stomach()
	if(QDELETED(host) || !length(host.surgeries))
		return FALSE
	return istype(host.surgeries[BODY_ZONE_PRECISE_STOMACH], /datum/surgery_step/manipulate_organs)

// 胃被剖开翻找、准备摘下时，腹中的猎物会顺着肉壁感到这些动作；每一步只提示一次。
/obj/effect/z121_serpent_stomach/proc/surgery_notice()
	if(!surgery_removing_stomach())
		surgery_seen = FALSE
		return
	if(surgery_seen || QDELETED(captive) || captive.stat == DEAD)
		return
	surgery_seen = TRUE
	var/static/list/notices = list(
		"有利器剖开外层的血肉，冷气顺着缝隙渗进来，我缩得更紧了些。",
		"一只手探进我栖身的黑暗，攥住了四周的血肉，把我挤得几乎喘不上气。",
		"外头的动作就落在我身边，血肉被牵开又合拢，我听见沉闷的水声。",
		"四面忽然透进光来，又很快被合拢的血肉吞没，我能感觉到有人正看着我这里。",
	)
	var/text = notices[(surgery_notice_index % length(notices)) + 1]
	surgery_notice_index++
	to_chat(captive, span_warning(text))

/obj/effect/z121_serpent_stomach/proc/admit(mob/living/target)
	captive = target
	digestion = target.GetComponent(/datum/component/z121_serpent_digestion)
	if(!digestion)
		digestion = target.AddComponent(/datum/component/z121_serpent_digestion)
	else
		digestion.check_recovery()
	if(!digestion.has_progress())
		digestion.begin_cycle()
	digestion.inside = TRUE
	digestion.cancel_idle_timer()
	last_tick_time = world.time
	first_burn_remaining = 60 SECONDS
	burn_accum = 0
	effect_accum = 0
	next_auto_struggle = world.time + 5 SECONDS
	next_digest_sound = world.time + rand(10 SECONDS, 25 SECONDS)
	// 不施加失能或窒息；仅暂停外部寻路、战斗与会提前销毁尸体的流程。
	pause_ai()
	RegisterSignal(target, COMSIG_COMPONENT_ADDED, PROC_REF(on_component_added))
	RegisterSignal(target, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_move))
	RegisterSignal(target, COMSIG_MOB_SAY, PROC_REF(on_speech))
	RegisterSignal(target, COMSIG_QDELETING, PROC_REF(on_captive_deleted))
	RegisterSignal(target, COMSIG_CARBON_HANDLE_SLEEP, PROC_REF(on_captive_sleep))
	capture_rot(target.GetComponent(/datum/component/rot))
	target.forceMove(src)
	if(!captive_valid())
		return
	// 猎物被吞入时躺下，像被裹进一层温热的被褥。
	if(iscarbon(target))
		target.resting = TRUE
		target.update_resting()
	// 腹内的循环闷响只发给猎物本人；离体或死亡后自动停下。
	sync_loop_sound()
	progress_image = image('icons/effects/progessbar.dmi', host, "prog_bar_0", HUD_LAYER)
	progress_image.plane = ABOVE_HUD_PLANE
	progress_image.appearance_flags = APPEARANCE_UI_IGNORE_ALPHA
	progress_image.pixel_y = 40
	update_presentation()
	schedule_tick()
	if(target.stat != DEAD)
		to_chat(target, span_userdanger("光亮在身后合拢，温热而狭窄的黑暗把我裹住了。我还能【抵抗】，试着把这层软肉撑开；若要呼救，声音大概只有吞下我的那个人听得见。"))

/obj/effect/z121_serpent_stomach/proc/block_move()
	SIGNAL_HANDLER
	// 普通移动和自动寻路不能走出腹部；强制传送不经过此信号。
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/obj/effect/z121_serpent_stomach/relaymove(mob/user, direction)
	return

// 腹中如同裹着床单与被褥：恢复强于普通床铺（sleepy = 3），略逊于奥罗拉圣床（4），入睡也更快。
/obj/effect/z121_serpent_stomach/proc/on_captive_sleep()
	SIGNAL_HANDLER
	if(cleaning_up || QDELETED(captive) || captive.loc != src || captive.stat == DEAD)
		return
	// 基础治疗和额外治疗使用同一次判定，消化暂停、胃袋失效或已蚀尽时恢复正常。
	var/can_mend = !(controller?.digestion_enabled && controller.stomach_functional() && digestion?.can_burn())
	// 恢复流程里的 energy_add 在体力见底时会触发表情等阻塞调用，交给异步线程，处理器立即返回。
	INVOKE_ASYNC(src, PROC_REF(apply_sleep_recovery), can_mend)
	if(!can_mend)
		return COMPONENT_BLOCK_SLEEP_MENDING

/obj/effect/z121_serpent_stomach/proc/apply_sleep_recovery(can_mend)
	if(QDELETED(src) || QDELETED(captive) || captive.loc != src || captive.stat == DEAD)
		return
	var/mob/living/carbon/body = captive
	if(!istype(body))
		return
	var/delta = 3.5
	// 体力、失血、毒素与体温的恢复不受这条影响，两种状态完全一样。
	var/doesnt_hunger = HAS_TRAIT(body, TRAIT_NOHUNGER)
	if(body.nutrition > 0 || doesnt_hunger)
		body.energy_add(delta * 15)
	if(body.hydration > 0 || doesnt_hunger)
		if(!body.bleed_rate)
			body.set_blood_volume(min(body.get_blood_volume() + 4 * delta, BLOOD_VOLUME_NORMAL))
		if(can_mend)
			for(var/obj/item/bodypart/affecting in body.bodyparts)
				if(!affecting || affecting.get_bleed_rate() >= 1)
					continue
				if(affecting.heal_damage(delta, delta, required_status = BODYPART_ORGANIC))
					body.update_damage_overlays()
				if(islist(affecting.wounds))
					for(var/datum/wound/wound in affecting.wounds)
						if(wound?.sleep_healing)
							wound.heal_wound(wound.sleep_healing * delta)
		body.adjustToxLoss(-delta)
	if(body.bodytemperature < BODYTEMP_NORMAL_MIN)
		body.adjust_bodytemperature(0.5)

/obj/effect/z121_serpent_stomach/AllowDrop()
	return TRUE

/obj/effect/z121_serpent_stomach/proc/remaining_mass()
	return digestion ? digestion.size_factor * (1 - digestion.progress()) : 0

// 受伤、死亡、掉落物品和器官回调都可能同步释放猎物或删除容器。
/obj/effect/z121_serpent_stomach/proc/captive_valid()
	return !QDELETED(src) && !cleaning_up && !releasing_captive && !QDELETED(host) && !QDELETED(controller) && !QDELETED(captive) && captive.loc == src && !QDELETED(digestion) && digestion.parent == captive

/obj/effect/z121_serpent_stomach/proc/settle_burns(elapsed)
	// 每只猎物独立等待首烧。之后按正常节奏积攒时间，揉按只加快后续积累。
	if(first_burn_remaining > 0)
		var/waited = min(first_burn_remaining, elapsed)
		first_burn_remaining -= waited
		elapsed -= waited
		if(first_burn_remaining > 0)
			return
		burn_accum = 10 SECONDS
	burn_accum += elapsed + controller.kneading_bonus(elapsed)
	while(burn_accum >= 10 SECONDS)
		burn_accum -= 10 SECONDS
		var/previous = digestion.digested
		burn_prey()
		if(!captive_valid())
			return
		if(digestion.digested > previous)
			advance_digestion()
			if(captive_valid() && captive.stat != DEAD)
				to_chat(captive, span_userdanger("一阵灼痛从胃液浸透的地方传来！"))
		if(!captive_valid())
			return
		if(digestion.digested >= digestion.digestion_goal)
			finish_digestion_body()
			return
		if(!controller.digestion_enabled || !controller.stomach_functional())
			burn_accum = 0
			return

// 只发放超过历史最高结算值的部分，饱腹或死亡也不能让旧进度重复提供营养。
/obj/effect/z121_serpent_stomach/proc/advance_digestion()
	var/earned = 500 * digestion.size_factor * digestion.progress()
	var/gain = earned - digestion.nutrition_spent
	if(gain <= 0)
		return
	digestion.nutrition_spent = earned
	if(host.stat != DEAD)
		host.adjust_nutrition(gain)

/obj/effect/z121_serpent_stomach/proc/burn_part(obj/item/bodypart/part, amount)
	if(!z121_serpent_digestible(part, captive) || part.skeletonized || part.owner != captive)
		return 0
	var/zone = part.body_zone
	var/previous = part.burn_dam
	var/penetrated = part.z121_serpent_burn(amount)
	if(!captive_valid() || QDELETED(part) || part.owner != captive || penetrated <= 0)
		return 0
	if(isnull(digestion.burn_baseline[zone]))
		digestion.burn_baseline[zone] = previous
	return penetrated

/obj/effect/z121_serpent_stomach/proc/skeletonize_part(obj/item/bodypart/part)
	if(QDELETED(part) || part.owner != captive || part.skeletonized)
		return
	var/part_name = part.get_limb_display_name()
	if(isnull(digestion.burn_baseline[part.body_zone]))
		digestion.burn_baseline[part.body_zone] = part.burn_dam
	part.skeletonize(FALSE)
	if(!captive_valid() || QDELETED(part) || part.owner != captive)
		return
	part.update_disabled()
	if(!captive_valid() || QDELETED(part) || part.owner != captive)
		return
	if(part.held_index && part.disabled)
		var/obj/item/held = captive.get_item_for_held_index(part.held_index)
		if(held)
			captive.dropItemToGround(held)
			if(!captive_valid())
				return
	if(captive.stat != DEAD)
		to_chat(captive, span_userdanger("我的[part_name]已被蚀成白骨！"))
	to_chat(host, span_notice("腹中猎物的[part_name]已被消化得只剩白骨。"))

/obj/effect/z121_serpent_stomach/proc/burn_prey()
	var/amount = round(SERPENT_BURN_PER_ROUND / max(0.25, digestion.size_factor), DAMAGE_PRECISION)
	if(!iscarbon(captive))
		// 普通动物的 adjustHealth 返回减伤后、生命值封顶前的伤害，死亡后也可继续结算。
		if(captive.z121_has_spatial_barrier() || (captive.status_flags & GODMODE))
			return
		var/applied = captive.adjustFireLoss(amount)
		if(captive_valid() && applied > 0)
			digestion.digested = min(digestion.digestion_goal, digestion.digested + applied)
		return

	var/mob/living/carbon/body = captive
	// 小体型或部分防护可能让同一次灼烧跨过阶段。把尚未用掉的伤害交给下一部位。
	while(amount > 0 && digestion.digested < digestion.digestion_goal)
		if(!length(digestion.limb_zones))
			burn_core(body, amount)
			return
		var/obj/item/bodypart/part = body.get_bodypart(digestion.limb_zones[1])
		var/remaining = SERPENT_LIMB_COST - digestion.limb_progress
		if(!z121_serpent_digestible(part, body) || part.skeletonized)
			digestion.limb_zones.Cut(1, 2)
			digestion.limb_progress = 0
			digestion.digestion_goal -= remaining
			// 分母缩小时不补发旧进度产生的营养差额。
			digestion.nutrition_spent = max(digestion.nutrition_spent, 500 * digestion.size_factor * digestion.progress())
			continue
		// 这里只估算达到阈值需投入的原始伤害。护盾消耗及进度均以实际命中结果为准。
		var/share = min(amount, part.z121_serpent_burn_budget(remaining))
		if(share <= 0)
			return
		var/penetrated = min(remaining, burn_part(part, share))
		if(!captive_valid())
			return
		digestion.digested = round(digestion.digested + penetrated, DAMAGE_PRECISION)
		digestion.limb_progress = round(digestion.limb_progress + penetrated, DAMAGE_PRECISION)
		if(digestion.limb_progress < SERPENT_LIMB_COST)
			return
		digestion.limb_zones.Cut(1, 2)
		digestion.limb_progress = 0
		skeletonize_part(part)
		if(!captive_valid())
			return
		amount = round(amount - share, DAMAGE_PRECISION)

/obj/effect/z121_serpent_stomach/proc/burn_core(mob/living/carbon/body, amount)
	var/obj/item/bodypart/head = body.get_bodypart(BODY_ZONE_HEAD)
	var/obj/item/bodypart/chest = body.get_bodypart(BODY_ZONE_CHEST)
	var/has_head = z121_serpent_digestible(head, body) && !head.skeletonized
	var/has_chest = z121_serpent_digestible(chest, body) && !chest.skeletonized
	if(!has_head && !has_chest)
		return
	var/head_share = has_head ? (has_chest ? round(amount * 0.4, DAMAGE_PRECISION) : amount) : 0
	var/penetrated = 0
	if(head_share)
		penetrated = burn_part(head, head_share)
		if(!captive_valid())
			return
	if(has_chest && !QDELETED(chest) && chest.owner == body)
		penetrated += burn_part(chest, amount - head_share)
		if(!captive_valid())
			return
	digestion.digested = min(digestion.digestion_goal, round(digestion.digested + penetrated, DAMAGE_PRECISION))

// 只有原猎物确实死亡且仍在这里，才进行不可逆的器官与残骸处理。
/obj/effect/z121_serpent_stomach/proc/finish_digestion_body()
	if(!captive_valid() || digestion.completed || !digestion.digestion_goal)
		return
	if(captive.stat != DEAD)
		if(!(captive.status_flags & GODMODE) && !HAS_TRAIT(captive, TRAIT_NODEATH))
			captive.death()
		if(!captive_valid())
			return
		if(captive.stat != DEAD)
			to_chat(host, span_warning("腹中的猎物仍有生机，消化暂时停了下来。"))
			return
	digestion.completed = TRUE
	burn_accum = 0
	drop_progress_image()
	stop_loop_sound()
	host.playsound_local(host, z121_vore_sound("death"), 50, TRUE)
	if(!iscarbon(captive))
		save_items()
		if(!captive_valid())
			return
		drop_butcher_remains(captive)
		if(!captive_valid())
			return
		to_chat(host, span_notice("腹中的猎物已消融殆尽，只剩些骨头与毛皮。"))
		holding_remains = TRUE
		qdel(captive)
		return

	var/mob/living/carbon/body = captive
	var/dissolve_bones = controller.full_digestion && ishuman(body)
	for(var/obj/item/bodypart/part as anything in z121_serpent_digestible_parts(body))
		skeletonize_part(part)
		if(!captive_valid() || body.stat != DEAD)
			return
	for(var/obj/item/organ/organ as anything in body.internal_organs.Copy())
		if(QDELETED(organ) || organ.owner != body)
			continue
		if((organ.organ_flags & ORGAN_SYNTHETIC) || organ.status == ORGAN_ROBOTIC)
			if(!dissolve_bones)
				continue
			organ.Remove(body, special = TRUE)
			if(captive_valid() && !QDELETED(organ))
				organ.forceMove(src)
		else
			if(organ.slot)
				digestion.consumed_organs |= organ.slot
			qdel(organ)
		if(!captive_valid() || body.stat != DEAD)
			return
	if(!dissolve_bones)
		to_chat(host, span_notice(z121_serpent_has_metal_limbs(body) ? "血肉已蚀尽，只剩骨架和金属义肢。" : "腹中的血肉已蚀尽，只剩一副骨架。"))
		return

	// 蚀骨只消耗骨架，先将装备、合成器官和金属义肢转移到容器。
	save_items()
	if(!captive_valid() || body.stat != DEAD)
		return
	for(var/obj/item/bodypart/part as anything in body.bodyparts.Copy())
		if(QDELETED(part) || part.is_organic_limb())
			continue
		part.drop_limb(special = TRUE)
		if(!captive_valid() || body.stat != DEAD)
			return
		if(!QDELETED(part) && !part.owner && part.loc != src)
			part.forceMove(src)
			if(!captive_valid() || body.stat != DEAD)
				return
	to_chat(host, span_notice("连最后的骨架也化开了，只有无法消化的物品留在腹中。"))
	holding_remains = TRUE
	qdel(body)

// 消化殆尽后按屠宰列表留下残余：血肉与脂肪都化尽了，只把骨头、毛皮、筋腱之类收进腹中。
/obj/effect/z121_serpent_stomach/proc/drop_butcher_remains(mob/living/prey)
	if(QDELETED(prey))
		return
	var/list/drops = list()
	for(var/list/source in list(prey.butcher_results, prey.guaranteed_butcher_results))
		if(!islist(source))
			continue
		for(var/path in source)
			drops[path] = (drops[path] || 0) + source[path]
	for(var/path in drops)
		if(ispath(path, /obj/item/reagent_containers/food/snacks))
			continue
		for(var/i in 1 to drops[path])
			new path(src)

/obj/effect/z121_serpent_stomach/proc/on_login()
	SIGNAL_HANDLER
	update_presentation()

/obj/effect/z121_serpent_stomach/proc/on_logout()
	SIGNAL_HANDLER
	drop_progress_image()

// 进度条跟随呈现给宿主，换人或完成时统一移除。
/obj/effect/z121_serpent_stomach/proc/drop_progress_image()
	if(progress_client)
		progress_client.images -= progress_image
		progress_client = null

/obj/effect/z121_serpent_stomach/proc/update_presentation()
	if(QDELETED(host) || !digestion || cleaning_up)
		return
	// 腹中残余的总量决定减速，多份猎物一并计入，由组件统一刷新。
	controller?.refresh_speed()
	// 腹中尚有分量时，重新穿上的上衣也会被撑破。
	controller?.refresh_belly_visual()
	if(!captive_valid() || !is_primary())
		drop_progress_image()
		return
	if(progress_client != host.client)
		drop_progress_image()
		progress_client = host.client
	if(progress_image)
		// 消化完成后进度条不再有意义，直接从宿主画面移除，避免残留在角色身上。
		if(!digestion.can_burn())
			drop_progress_image()
			return
		progress_image.icon_state = "prog_bar_[FLOOR(digestion.progress() * 100, 5)]"
		if(progress_client)
			progress_client.images |= progress_image

// 分量还小时，上衣或护甲遮得住胸腹，旁人看不出肚子；撑满一份半以后衣料再也盖不住。
/obj/effect/z121_serpent_stomach/proc/belly_hidden_from(mob/user)
	if(user == host || QDELETED(host) || !ishuman(host))
		return FALSE
	var/size = QDELETED(controller) ? remaining_mass() : controller.total_size()
	if(size >= 1.5)
		return FALSE
	return !is_human_part_visible(host, HIDEBOOB|HIDEJUMPSUIT)

/obj/effect/z121_serpent_stomach/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(cleaning_up || !captive || !is_primary())
		return
	// 肚子还小又被衣物盖住时，旁人只当是寻常身形，看不出异样。
	if(belly_hidden_from(user))
		return
	if(digestion?.completed)
		examine_list += span_userdanger("腹部沉甸甸地坠着，其中只剩一具被消化完的骨架。")
		return
	if(!digestion?.can_burn())
		examine_list += span_userdanger("腹部沉甸甸地坠着，里面的消化已经停了下来。")
		return
	if(user == host && digestion)
		examine_list += span_notice("当前消化进度为 [round(digestion.progress() * 100, 0.01)]%。")
	// 腹部隆起的程度按腹中所有猎物的残余合并计算；色阶沿用提示色：普通→加粗→危险→强烈危险。
	var/mass = QDELETED(controller) ? remaining_mass() : controller.total_mass()
	var/static/list/belly_lines = list(
		list(0.5, "notice", "腹部少许隆起。"),
		list(1, "boldnotice", "腹部微微鼓起。"),
		list(1.5, "danger", "腹部明显鼓胀。"),
		list(INFINITY, "userdanger", "腹部鼓得满满当当，沉甸甸地垂坠着。"),
	)
	for(var/list/line as anything in belly_lines)
		if(mass <= line[1])
			examine_list += "<span class='[line[2]]'>[line[3]]</span>"
			break

/obj/effect/z121_serpent_stomach/proc/release_message(mass, completed)
	if(QDELETED(host))
		return
	if(!completed)
		if(mass <= 0.25)
			host.visible_message(span_warning("[host]稍稍低头，喉间泛起一阵轻微的干呕。"), span_notice("我停住脚步，缓缓松开喉间。"))
		else if(mass <= 1)
			host.visible_message(span_warning("[host]俯下身，随着一口浊息缓缓收紧腹部……"), span_notice("我俯身顺气，任腹中的重量缓缓上涌。"))
		else
			host.visible_message(span_warning("[host]撑住身躯，鼓胀的腹部一阵阵收缩，喉间传来沉重的干呕……"), span_notice("我稳住这份沉重的分量，等待翻涌越过喉间。"))
	else
		if(mass <= 0.25)
			host.visible_message(span_warning("[host]轻轻一呕，将腹中之物送回外间。"))
		else if(mass <= 1)
			host.visible_message(span_warning("[host]俯身一阵干呕，腹中的躯体随着翻涌重新显出形状。"))
		else
			host.visible_message(span_warning("[host]的腹部剧烈收缩，终于将沉重的躯体艰难地吐了出来。"))

// 吞噬者已死或濒死时，腹中的束缚随之松脱，猎物可以直接挣脱。
/obj/effect/z121_serpent_stomach/proc/break_free(mob/living/carbon/human/failing_host)
	if(cleaning_up || QDELETED(captive))
		return
	if(captive.stat != DEAD)
		to_chat(captive, span_userdanger("吞噬者的气息乱得几乎接不上，裹着我的力气也松了。我拼力一挣，从他合不拢的喉腹里滑了出来！"))
	if(!QDELETED(failing_host) && failing_host.stat != DEAD)
		to_chat(failing_host, span_warning("腹中的挣动猛然变得狂暴，我再也含不住那份重量……"))
	qdel(src)

/obj/effect/z121_serpent_stomach/container_resist(mob/living/user)
	// 抵抗入口已经设置 next_move，不能再次用 can_resist 否决合法操作。
	if(user != captive || cleaning_up || user.stat == DEAD || user.incapacitated(ignore_restraints = TRUE, ignore_stasis = TRUE))
		return
	if(QDELETED(host))
		return
	var/mob/living/carbon/human/carbon_host = host
	// 吞噬者已死或濒死时，束缚随之松脱，不必再等力气恢复。
	if(carbon_host.stat == DEAD || carbon_host.InCritical())
		break_free(carbon_host)
		return
	// 右键意图定力道：收力只打个照面，强力更费力气也更容易得手；中键意图定行为：咬、跳、踢。
	var/datum/rmb_intent/intent = user.rmb_intent
	var/soft = istype(intent, /datum/rmb_intent/weak)
	var/hard = istype(intent, /datum/rmb_intent/strong)
	var/datum/intent/action_intent = user.mmb_intent
	var/act = "plain"
	if(istype(action_intent, INTENT_BITE))
		act = "bite"
	else if(istype(action_intent, INTENT_JUMP))
		act = "jump"
	else if(istype(action_intent, INTENT_KICK))
		act = "kick"
	if((act == "jump" || act == "kick") && !user.get_num_legs())
		act = "plain"
	var/word = soft ? pick("轻轻", "缓缓", "柔柔", "慢慢") : z121_serpent_force_word(act)
	if(world.time < next_struggle)
		to_chat(user, span_warning("方才那阵挣动还未平息，我得缓一缓，才能再使上力气。"))
		return
	// 收力不花力气，也不受力竭限制；其余意图每挣一次都要掉一截体力。
	if(!soft && user.stamina >= user.max_stamina)
		to_chat(user, span_warning("我力竭得厉害，手脚软得使不上劲，只能贴在肉壁上喘气。"))
		return
	// 与「挣脱」自带的点击冷却同一段间隔：腹中挣扎不再另加一档等待，
	// 玩家按正常节奏点击即可，不会在点击冷却结束后还被拦一次。
	next_struggle = world.time + CLICK_CD_RESIST
	if(soft)
		// 收力是互动：不消耗体力、不惹恶心，也不会真的伤到吞噬者，只是隔着血肉打个招呼。
		switch(act)
			if("bite")
				to_chat(user, span_notice(pick(list(
					"我用唇齿[word]叼住一块软肉，只留下一片温热的湿痕。",
					"我[word]含住身边的软壁，像在试探这具身躯的温度。",
				))))
				to_chat(carbon_host, span_notice(pick(list(
					"腹中被什么轻轻含了一下，湿润又温热。",
					"内里传来一阵细细的吮咬，痒得人心里发软。",
				))))
			if("jump")
				to_chat(user, span_notice(pick(list(
					"我顺着软壁[word]一纵，像在厚垫上蹭了一下。",
					"我[word]撑起身子往上探了探，又落回温热的深处。",
				))))
				to_chat(carbon_host, span_notice(pick(list(
					"腹中轻轻一荡，像有谁在里头翻了个身。",
					"内里被[word]顶了顶，痒痒的，并不难受。",
				))))
			if("kick")
				to_chat(user, span_notice(pick(list(
					"我脚掌抵住肉壁[word]推了推，像在伸个懒腰。",
					"我[word]蹬了一下，脚心陷进软肉里又慢慢松开。",
				))))
				to_chat(carbon_host, span_notice(pick(list(
					"腹中被慢慢推了一下，软软的一股力道。",
					"内里传来一阵舒展似的撑动，倒像是在伸懒腰。",
				))))
			else
				to_chat(user, span_notice(pick(list(
					"我贴住温热的肉壁，[word]蹭了蹭，像是同这具身躯打个照面。",
					"我把掌心按在软肉上，[word]推了推，听着四周细细的回应。",
					"我[word]蜷起身子，让脊背顺着肉壁缓缓滑过。",
				))))
				to_chat(carbon_host, span_notice(pick(list(
					"腹中传来一阵细碎的摩挲，软软的，并不叫人难受。",
					"内里被[word]推了推，像是有谁在里头换了个姿势。",
					"腹中有些温吞的动静，听着倒像是在撒娇。",
				))))
		return
	// 跳与踢要拼上双倍力气，咬着与寻常挣动一样，右键选强力时再多耗一截。
	switch(act)
		if("jump", "kick")
			user.stamina_add(rand(20, 40))
		else
			user.stamina_add(hard ? rand(16, 28) : rand(8, 18))
	// 挣动透过血肉传开，正常音效范围内都能听见。
	playsound(host, z121_vore_sound("struggle"), 25, TRUE)
	// 力量对抗体质：挣不脱，但会让宿主翻起恶心；体质越高，恶心越轻。
	// 用 d20 拉开随机性，差值不为负才算得手；右键选强力时额外 +5。
	var/prey_roll = captive.STASTR + rand(1, 20) + (hard ? 5 : 0)
	var/host_roll = carbon_host.STACON + rand(1, 20)
	var/margin = prey_roll - host_roll
	if(margin < 0)
		z121_serpent_struggle_failure(user, carbon_host, act, word)
		return
	// 拉扯式对抗：单次挣动的恶心量压低，变成来回消长的拉锯，而不是几下就分出结果。
	var/disgust = clamp(round(4 + max(0, margin) * 20 / max(10, carbon_host.STACON)), 4, 18)
	// 寻常挣动没有咬那样的后手，全靠纯粹的蛮力翻搅，恶心比咬更足。
	if(act == "plain")
		disgust = clamp(round(disgust * 1.25), 4, 22)
	// 踢踹专攻恶心，翻搅得比寻常挣动厉害得多，但同样收在拉锯范围内。
	if(act == "kick")
		disgust = clamp(round(disgust * 1.5), 4, 26)
	carbon_host.adjust_disgust(disgust)
	// 颜色即结果：猎物绿=得手、红=失败；宿主红=强烈、橙=轻微、黄=无感。
	z121_serpent_struggle_success(user, carbon_host, act, margin, word)
	log_combat(user, carbon_host, "在蛇腹中挣扎，令其恶心")

// 挣扎得手：按行为意图结算额外效果。差值 15 以上才算大成功，否则只是普通得手。
/proc/z121_serpent_struggle_success(mob/living/user, mob/living/carbon/human/carbon_host, act, margin, word)
	var/big = margin >= 15
	switch(act)
		if("bite")
			to_chat(user, span_green(pick(list(
				"我[word]咬住包裹周身的软肉，齿间渗出一丝腥甜。",
				"我把牙关深深嵌进四周的血肉，听见外间一声闷哼。",
			))))
			to_chat(carbon_host, span_danger(pick(list(
				"腹中猛地一咬，一阵尖锐的疼痛从里面钻出来。",
				"内里被狠狠咬住，痛得我险些弯下腰。",
			))))
			if(big)
				to_chat(carbon_host, span_userdanger("那一口几乎撕下一块肉来，痛得眼前发白。"))
			z121_serpent_bite_host(carbon_host, big ? 25 : 8)
			carbon_host.visible_message(span_warning("[carbon_host]的腹部猛地一颤，像是被什么狠狠咬了一口。"), ignored_mobs = list(carbon_host))
		if("jump")
			to_chat(user, span_green(pick(list(
				"我[word]蹬住软壁纵身一撞，外间整个人晃了一下。",
				"我撑住四周发力一纵，把那具身躯撞得偏了开去。",
			))))
			var/turf/landing = get_ranged_target_turf(carbon_host, pick(NORTH, SOUTH, EAST, WEST), 1)
			if(landing)
				carbon_host.throw_at(landing, 1, 3)
			if(big)
				to_chat(carbon_host, span_userdanger("腹中猛地一撞，我整个人被掀得翻倒在地！"))
				carbon_host.Knockdown(3 SECONDS)
				carbon_host.visible_message(span_warning("[carbon_host]的腹部猛地一鼓，整个人被掀得摔在地上！"), ignored_mobs = list(carbon_host))
			else
				to_chat(carbon_host, span_danger("腹中猛地一撞，我脚下一空，踉跄着挪了半步。"))
				carbon_host.Immobilize(2 SECONDS)
				carbon_host.visible_message(span_warning("[carbon_host]的腹部猛地一鼓，整个人踉跄着挪了半步。"), ignored_mobs = list(carbon_host))
		if("kick")
			to_chat(user, span_green(pick(list(
				"我[word]一脚踹在软壁上，四周的肉猛地缩紧。",
				"我屈膝发力，[word]踹开，外间传来一声干呕。",
			))))
			to_chat(carbon_host, span_danger(pick(list(
				"腹中挨了一记重踹，胃里翻江倒海，恶心直冲喉头。",
				"内里被[word]蹬了一脚，酸水直往上顶。",
			))))
			carbon_host.visible_message(span_warning("[carbon_host]的腹部猛地一鼓，有什么在里头狠狠蹬了一脚。"), ignored_mobs = list(carbon_host))
		else
			to_chat(user, span_green(pick(list(
				"我[word]一撑，四周的肉壁猛地一颤，外间传来一声压不住的干呕。",
				"我将脊背抵住四周，[word]一顶，绷紧的血肉随之一颤。",
				"我[word]撑开双臂，逼得四周一阵痉挛，外间传来压抑的干呕。",
			))))
			to_chat(carbon_host, span_danger(pick(list(
				"腹中[word]一顶，一阵翻搅般的恶心涌上喉头。",
				"内里被[word]顶了一下，酸水直往喉头翻。",
				"腹中一阵乱撞，[word]地搅得胃里翻江倒海。",
			))))
			carbon_host.visible_message(span_warning("[carbon_host]的腹部猛地鼓起一块，有什么在里头剧烈挣动。"), ignored_mobs = list(carbon_host))

// 彻底失败：力气都被那层温热吞掉，只有一点余波。
/proc/z121_serpent_struggle_failure(mob/living/user, mob/living/carbon/human/carbon_host, act, word)
	switch(act)
		if("bite")
			to_chat(user, span_warning(pick(list(
				"我[word]咬下去，只咬到自己发酸的牙关。",
				"四周软滑得厉害，我的牙齿没能挂住任何东西。",
			))))
			to_chat(carbon_host, span_notice("腹中一阵徒劳的啃咬，很快就停了。"))
		if("jump")
			to_chat(user, span_warning(pick(list(
				"我[word]蹬出去，脚下一滑，什么也没撞到。",
				"我发力一纵，软壁只是把我弹了回去。",
			))))
			to_chat(carbon_host, span_notice("腹中只是空顶了一下，没什么力道。"))
		if("kick")
			to_chat(user, span_warning(pick(list(
				"我[word]踢出去，脚掌陷进软肉里，使不上劲。",
				"我抬膝一顶，软壁厚得像棉，力道尽数被吞了。",
			))))
			to_chat(carbon_host, span_notice("腹中传来一下闷响，随即没了动静。"))
		else
			to_chat(user, span_warning(pick(list(
				"一阵徒劳的挣动过后，四周依旧紧紧裹着我。",
				"我[word]挣了几下，肉壁只是稍稍退开，随即又贴了回来。",
				"我[word]一撑，四周却纹丝不动，力气都被那层温热吞掉了。",
				"我[word]地扭动身躯，黑暗却把我抱得更紧。",
			))))
			to_chat(carbon_host, span_notice(pick(list(
				"腹中传来一阵[word]的顶撞，很快便平息了。",
				"腹里[word]动了两下，很快就没了动静。",
				"内里传来几下[word]的反抗，转眼便被血肉的温暖压了下去。",
				"腹中挣了一阵，终究没能撼动分毫。",
			))))
	carbon_host.visible_message(span_warning("[carbon_host]的腹部轻轻起伏了几下，随即平静下来。"), ignored_mobs = list(carbon_host))

// 力道取词：咬、跳、踢拼尽全力，寻常挣动用中等力度；收力另在调用处取词。
/proc/z121_serpent_force_word(act)
	if(act != "plain")
		return pick("狠狠", "拼命", "死死", "使尽力气")
	return pick("用力", "使劲", "奋力", "狠命")

// 腹中的啃咬不再落在皮肉上，而是伤在贴着猎物的胃：胃伤到极限时消化会暂时停摆。
/proc/z121_serpent_bite_host(mob/living/carbon/human/host, amount)
	if(QDELETED(host))
		return
	var/obj/item/organ/gut = host.getorganslot(ORGAN_SLOT_STOMACH)
	if(!gut)
		return
	gut.applyOrganDamage(amount)
	// 剧痛的即时表现，本身不构成外伤。
	host.emote("pain")
	if(amount >= 15)
		host.Immobilize(1 SECONDS)

// 只更改发言模式，让原生 say 继续处理发声资格、耳语日志、遗言和濒死判定。
/obj/effect/z121_serpent_stomach/proc/on_speech(mob/living/speaker, list/speech_args)
	SIGNAL_HANDLER
	if(speaker != captive || speaker.loc != src || cleaning_up || !speech_args[SPEECH_MESSAGE])
		return
	var/datum/language/language = speech_args[SPEECH_LANGUAGE]
	if(language && (initial(language.flags) & SIGNLANG))
		speech_args[SPEECH_MESSAGE] = null
		to_chat(speaker, span_warning("我在黑暗中比划，却没有一双眼睛能看见。"))
		return
	speech_args[SPEECH_MODE] = MODE_WHISPER

// 声音从宿主所在位置传出，发言者身份仍是腹中角色。
/mob/living/proc/z121_serpent_speech_host()
	var/obj/effect/z121_serpent_stomach/stomach = loc
	if(istype(stomach) && stomach.captive == src && !stomach.cleaning_up && !QDELETED(stomach.host))
		return stomach.host
	return null

// 所有表情都经由 /datum/emote/run_emote 分发：腹中猎物改用私密转达，其余情况原样交回上游。
/datum/emote/run_emote(mob/user, params, type_override, intentional = FALSE, targetted = FALSE, anthro_noise = FALSE, travel = null, erp = FALSE)
	var/obj/effect/z121_serpent_stomach/stomach = user?.loc
	if(istype(stomach) && stomach.captive == user && stomach.intercept_emote(src, user, params, intentional))
		return TRUE
	return ..()

// 腹中的表情只让猎物自己和吞噬者看到同一句动作描述，不发声、不向周围广播。
/obj/effect/z121_serpent_stomach/proc/intercept_emote(datum/emote/emote, mob/living/speaker, params, intentional)
	if(QDELETED(host) || QDELETED(speaker) || !emote)
		return FALSE
	// 遵循表情自身的状态限制；不满足时当作没有发生，不留任何提示。
	if(!emote.can_run_emote(speaker, TRUE, intentional))
		return TRUE
	var/message = emote.select_message_type(speaker, intentional)
	if(!message)
		return TRUE
	if(params && emote.message_param)
		message = emote.select_param(speaker, params)
	message = emote.replace_pronoun(speaker, message)
	speaker.log_message(message, LOG_EMOTE)
	to_chat(speaker, "<b>[speaker]</b> [message]")
	// 有声表情与动作表情分开描述，让宿主能分辨腹中是在出声还是在动。
	var/notice = emote.emote_type == EMOTE_AUDIBLE ? "腹中传来一声闷闷的响动：<b>[speaker]</b> [message]" : "腹中传来一阵轻微的动静：<b>[speaker]</b> [message]"
	host.show_message(span_notice(notice), MSG_AUDIBLE)
	// 宿主自己听得清楚一些；有声表情再给两格内的人留一点动静与提示。
	var/sound/emote_sound = emote.get_sound(speaker)
	if(!istype(emote_sound))
		emote_sound = sound(get_sfx(emote_sound))
	var/has_audio = emote_sound && emote_sound.file && (!emote.only_forced_audio || !intentional)
	if(has_audio)
		host.playsound_local(get_turf(host), null, emote.snd_vol, FALSE, speaker.get_emote_pitch(), S = emote_sound, muffled = SOUND_MUFFLE_SOFT)
	// 同腹中的其他人始终能感知这具身体里的动静，纯动作表情也看得见；
	// 腹外的人只在有声或带音效时才会察觉，免得隔着血肉把动作也看穿。
	var/audible = has_audio || emote.emote_type == EMOTE_AUDIBLE
	for(var/mob/listener in get_hearers_in_view(2, host))
		if(listener == host || listener == speaker)
			continue
		var/same_belly = FALSE
		if(istype(listener.loc, /obj/effect/z121_serpent_stomach))
			var/obj/effect/z121_serpent_stomach/found_belly = listener.loc
			same_belly = found_belly.host == host
		if(!same_belly && !audible)
			continue
		if(has_audio)
			// 旁人听到的闷响音量减半，同样做闷化处理。
			listener.playsound_local(get_turf(listener), null, round(emote.snd_vol * 0.5), FALSE, speaker.get_emote_pitch(), S = emote_sound, muffled = SOUND_MUFFLE_SOFT)
		if(same_belly)
			var/kind = audible ? "一阵闷响" : "一阵轻微的动静"
			listener.show_message(span_notice("身旁传来[kind]：<b>[speaker]</b> [message]"), MSG_AUDIBLE)
		else
			listener.show_message(span_notice("从[host]腹中隐约传出一阵闷响：<b>[speaker]</b> [message]"), MSG_AUDIBLE)
	return TRUE

/obj/effect/z121_serpent_stomach/proc/pause_ai()
	if(istype(captive, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = captive
		saved_del_on_death = animal.del_on_death
		saved_can_have_ai = animal.can_have_ai
		saved_automated_movement = animal.stop_automated_movement
		saved_ai_status = animal.AIStatus
		animal.del_on_death = FALSE
		animal.toggle_ai(AI_OFF)
		SSnpcpool.currentrun -= animal
		animal.can_have_ai = FALSE
		animal.stop_automated_movement = TRUE
	if(ishuman(captive))
		var/mob/living/carbon/human/human = captive
		saved_human_mode = human.mode
		human.mode = NPC_AI_OFF
		human.clear_path()
		STOP_PROCESSING(SShumannpc, human)
		SShumannpc.currentrun -= human
	held_ai = captive.ai_controller
	if(held_ai)
		saved_ai_pause = held_ai.paused_until
		held_ai.paused_until = INFINITY
		held_ai.CancelActions()
	walk(captive, 0)

/obj/effect/z121_serpent_stomach/proc/restore_ai()
	if(QDELETED(captive))
		return
	if(istype(captive, /mob/living/simple_animal))
		var/mob/living/simple_animal/animal = captive
		animal.del_on_death = saved_del_on_death
		animal.can_have_ai = saved_can_have_ai
		animal.stop_automated_movement = saved_automated_movement
		animal.toggle_ai(saved_ai_status)
	if(ishuman(captive))
		var/mob/living/carbon/human/human = captive
		human.mode = saved_human_mode
		if(human.mode != NPC_AI_OFF && human.stat != DEAD)
			human.handle_ai()
	if(!QDELETED(held_ai))
		if(held_ai.paused_until == INFINITY)
			held_ai.paused_until = saved_ai_pause
		held_ai.reset_ai_status()
	held_ai = null

/obj/effect/z121_serpent_stomach/proc/on_component_added(datum/source, datum/component/added)
	SIGNAL_HANDLER
	if(istype(added, /datum/component/rot))
		capture_rot(added)

/obj/effect/z121_serpent_stomach/proc/capture_rot(datum/component/rot/rot)
	if(QDELETED(rot) || held_rot == rot)
		return
	held_rot = rot
	// 保留原组件与累计时间，暂停可能化灰的处理；释放后仍由原组件接管。
	STOP_PROCESSING(SSroguerot, rot)
	SSroguerot.currentrun -= rot
	if(!rot.last_process)
		rot.last_process = world.time
	rot.set_flies(FALSE)

// 腹中隔绝腐败：尸体在里面不会烂，只同步计时基准，吐出后从原处接着算。
/obj/effect/z121_serpent_stomach/proc/advance_rot()
	if(QDELETED(held_rot))
		held_rot = null
		return
	held_rot.last_process = world.time

/obj/effect/z121_serpent_stomach/proc/is_tainted()
	if(captive.mob_biotypes & MOB_UNDEAD)
		return TRUE
	if(captive.stat != DEAD)
		return FALSE
	if(iscarbon(captive))
		var/mob/living/carbon/body = captive
		for(var/obj/item/bodypart/part in body.bodyparts)
			// 只有真正的腐肉算数；被消化成白骨的残躯是腹中的成果，不应再令人作呕。
			if(part.rotted)
				return TRUE
		return FALSE
	return held_rot && held_rot.amount > 15 MINUTES

/obj/effect/z121_serpent_stomach/proc/schedule_tick()
	// 暂停消化仍须处理挣扎、腐烂与界面，不停止腹部容器的生命周期。
	digestion_timer = addtimer(CALLBACK(src, PROC_REF(digest_tick)), 1 SECONDS, TIMER_STOPPABLE)

/obj/effect/z121_serpent_stomach/proc/digest_tick()
	digestion_timer = null
	if(!captive_valid())
		qdel(src)
		return
	var/elapsed = max(0, world.time - last_tick_time)
	last_tick_time = world.time
	advance_rot()
	if(!captive_valid())
		return
	// 灵魂离体或死亡后循环音会留在旧客户端上，每秒对一次账。
	sync_loop_sound()
	// 宿主正被开刀时，腹中的猎物会隔着血肉感到外头的动作。
	surgery_notice()
	// 托着肚子的手一旦被占用，托举立刻失效，旁人能看到放下动作。
	if(controller?.belly_held && !controller.hold_intact())
		controller.release_hold("手一松，腹中的分量又沉沉坠了下来。")
	// 暂停期间不累积灼烧与腐食计时，恢复后也不会补算。
	if(controller?.digestion_enabled && controller.stomach_functional())
		controller.stomach_halt_warned = FALSE
		var/can_burn = digestion.can_burn()
		effect_accum += elapsed
		if(effect_accum >= 10 SECONDS)
			effect_accum -= 10 SECONDS
			// 血肉蚀尽后只剩白骨，腐味也随之散去：消化完成就不再恶心。
			if(can_burn && is_tainted() && !HAS_TRAIT(host, TRAIT_ROT_EATER) && !HAS_TRAIT(host, TRAIT_NASTY_EATER))
				// 腐尸与不死之物在腹中翻搅，如同一口口咽下腐肉：毒素渗入，恶心也会慢慢积起来。
				host.adjustToxLoss(2)
				if(!captive_valid())
					return
				host.add_nausea(15)
				if(!captive_valid())
					return
				if(!rot_taste_warned)
					rot_taste_warned = TRUE
					host.add_stress(/datum/stressevent/rotfood)
					to_chat(host, span_warning("腹中那股腐坏的气味直往上涌，像嚼了一口烂肉……"))
				if(!captive_valid())
					return
		if(can_burn)
			settle_burns(elapsed)
		else if(!digestion.completed && digestion.digestion_goal && digestion.digested >= digestion.digestion_goal)
			// 免死生效后只等待实际死亡，不反复强制死亡或清除活体器官。
			if(captive.stat == DEAD)
				finish_digestion_body()
		else if(!no_flesh_warned && !digestion.completed)
			no_flesh_warned = TRUE
			to_chat(host, span_warning("腹中没有可以消化的血肉，我得把它吐出去。"))
		if(!captive_valid())
			return
		// 消化期间腹部偶尔发出腹鸣，周围的人也听得见。
		if(can_burn && !digestion.completed && !QDELETED(host) && world.time >= next_digest_sound)
			next_digest_sound = world.time + rand(15 SECONDS, 20 SECONDS)
			playsound(host, z121_vore_sound("growl"), 40, TRUE)
	else if(controller?.digestion_enabled && !controller.stomach_halt_warned)
		// 胃袋废掉后消化停摆，但腹中的猎物仍被关着，需要玩家自行吐出。
		controller.stomach_halt_warned = TRUE
		to_chat(host, span_warning("我的肚子沉甸甸地坠着，却没有半点消化的动静。"))
	update_presentation()
	if(!captive_valid())
		return
	if(world.time >= next_auto_struggle)
		next_auto_struggle += 5 SECONDS
		// 无账号的非玩家心智仍可自动挣扎，每五秒挣一次；玩家掉线或离魂后不自动接管。
		if(!digestion.has_player_owner() && captive.stat != DEAD)
			container_resist(captive)
			if(!captive_valid())
				return
	// 腹中躺下时先占住入睡计数，跳过引擎那句"有张床会更舒服"；真正闭眼后才提示一次。
	if(iscarbon(captive) && !captive.IsSleeping() && !(captive.mobility_flags & MOBILITY_STAND))
		var/mob/living/carbon/napper = captive
		if(!napper.fallingas)
			napper.fallingas = 1
			bed_notice_sent = FALSE
		if(!napper.eyesclosed)
			bed_notice_sent = FALSE
		if(!bed_notice_sent && napper.eyesclosed && napper.stat != DEAD)
			bed_notice_sent = TRUE
			to_chat(napper, span_notice("我很快就要睡着了，真是一张舒服又奇怪的床……"))
		// 腹部直接视作床铺：重甲与"裸睡者"在引擎里会拒绝的地面入睡，这里不再拦截。
		if(napper.eyesclosed && napper.stat != DEAD && world.time >= next_sleep_boost)
			next_sleep_boost = world.time + 2 SECONDS
			napper.fallingas += 2
			if(HAS_TRAIT(napper, TRAIT_FASTSLEEP))
				napper.fallingas++
			if(napper.has_status_effect(/datum/status_effect/debuff/sleepytime/t2))
				napper.fallingas++
			if(napper.has_status_effect(/datum/status_effect/debuff/sleepytime/t3))
				napper.fallingas += 2
			// 越过床铺阈值就直接入睡，绕开引擎针对地面与裸睡者的拦截；无法入睡者照旧跳过。
			if(napper.fallingas > 12 && !HAS_TRAIT(napper, TRAIT_NOSLEEP))
				napper.Sleeping(300)
	else
		bed_notice_sent = FALSE
	schedule_tick()

/obj/effect/z121_serpent_stomach/proc/save_items()
	if(!captive)
		return
	captive.spill_embedded_objects()
	var/list/equipment = list()
	equipment |= captive.get_equipped_items(TRUE)
	equipment |= captive.held_items
	for(var/obj/item/item in equipment)
		if(!QDELETED(item) && !istype(item, /obj/item/grabbing))
			captive.transferItemToLoc(item, src, force = TRUE)
	var/list/anatomy = list()
	if(iscarbon(captive))
		var/mob/living/carbon/body = captive
		anatomy |= body.bodyparts
		anatomy |= body.internal_organs
	for(var/obj/item/item in captive.contents.Copy())
		if(item in anatomy || istype(item, /obj/item/grabbing))
			continue
		item.forceMove(src)

/obj/effect/z121_serpent_stomach/proc/on_captive_deleted()
	SIGNAL_HANDLER
	// 外部删除只保全物品，不补发尚未消化的营养，也不递归删除正在销毁的角色。
	var/remains = holding_remains
	if(!remains)
		save_items()
	unregister_captive()
	drop_progress_image()
	stop_loop_sound()
	captive = null
	digestion = null
	// 消化完成后的销毁：物品已收进腹中，容器继续保管残骸；减速随之按剩下的分量重算。
	if(remains)
		controller?.refresh_speed()
		controller?.refresh_belly_visual()
		return
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), 0)

/obj/effect/z121_serpent_stomach/proc/unregister_captive()
	if(captive)
		UnregisterSignal(captive, list(COMSIG_MOB_SAY, COMSIG_QDELETING, COMSIG_COMPONENT_ADDED, COMSIG_MOVABLE_PRE_MOVE, COMSIG_CARBON_HANDLE_SLEEP))

// 腹内循环闷响：一次只播一个片段，按片段长度重发；灵魂离体后没人再发，声音自然停下。
/datum/looping_sound/z121_serpent_loop
	mid_sounds = 'modular_z121/sound/vore/prey/loop.ogg'
	// 贴身处最清楚，隔开几格就只剩隐约的闷响；不再直接推给客户端，所以音量按场地音来定。
	volume = 100
	reserve_random_channel = TRUE
	never_native_repeat = TRUE

/datum/looping_sound/z121_serpent_loop/New(atom/_parent)
	// 不用 direct：声音挂在角色所在的位置由服务端播放，随角色移动、离开或销毁自然收束，
	// 不会像客户端直推那样在灵魂离体后留下没人停的残留频道。
	. = ..(_parent, FALSE, FALSE)
	// 重发间隔取片段本身的长度，rustg 取不到时退回 10 秒。
	var/length = SSsounds.get_sound_length(mid_sounds)
	if(!length)
		length = 10 SECONDS
	mid_length = max(1, length)

// 停掉腹内循环音并释放它占用的频道。
/obj/effect/z121_serpent_stomach/proc/stop_loop_sound()
	if(!belly_loop)
		return
	belly_loop.stop(TRUE)
	QDEL_NULL(belly_loop)

// 循环音照着腹中角色所在的位置播放：活着且有客户端就响，死亡、离体或容器销毁就停。
/obj/effect/z121_serpent_stomach/proc/sync_loop_sound()
	if(QDELETED(captive))
		return
	var/should_play = captive.client && captive.stat != DEAD
	if(should_play && !belly_loop)
		belly_loop = new /datum/looping_sound/z121_serpent_loop(captive)
		belly_loop.start()
	else if(!should_play && belly_loop)
		stop_loop_sound()

/obj/effect/z121_serpent_stomach/proc/finish_release()
	if(QDELETED(captive) || releasing_captive)
		return
	releasing_captive = TRUE
	stop_loop_sound()
	advance_rot()
	digestion?.leave_belly()
	if(!QDELETED(captive))
		restore_ai()
		if(!QDELETED(held_rot))
			held_rot.last_process = world.time
			START_PROCESSING(SSroguerot, held_rot)
		// 离开腹部时仍是躺着出来，得由他自己撑起身子。
		if(iscarbon(captive))
			captive.resting = TRUE
			captive.update_resting()
	held_rot = null
	unregister_captive()

// 任何进入腹中的活物都不能自己走出去；变形后的兽形不是 captive，也要一并拦住。
/obj/effect/z121_serpent_stomach/Entered(atom/movable/arrived, atom/old_loc)
	. = ..()
	if(isliving(arrived))
		RegisterSignal(arrived, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_move), override = TRUE)

/obj/effect/z121_serpent_stomach/Exited(atom/movable/gone, direction)
	. = ..()
	if(isliving(gone))
		UnregisterSignal(gone, COMSIG_MOVABLE_PRE_MOVE)
	if(gone == captive && !cleaning_up && !releasing_captive)
		finish_release()
		captive = null
		digestion = null
		qdel(src)

/obj/effect/z121_serpent_stomach/Destroy()
	cleaning_up = TRUE
	stop_loop_sound()
	if(controller)
		QDEL_NULL(controller.action_audio)
	if(digestion_timer)
		deltimer(digestion_timer)
		digestion_timer = null
	on_logout()
	QDEL_NULL(progress_image)
	if(host)
		UnregisterSignal(host, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_EXAMINE, COMSIG_MOB_CLIENT_LOGIN, COMSIG_MOB_LOGOUT))
	var/turf/destination = get_turf(host)
	if(!destination)
		destination = last_turf
	if(!QDELETED(captive))
		// 消化完成后不再自动销毁，一律按吐出处理。
		var/mass = remaining_mass()
		finish_release()
		if(!QDELETED(captive) && captive.loc == src)
			// 同一轮吐出多份猎物时，只有主容器出声与提示。
			if(!quiet_release)
				release_message(mass, TRUE)
			if(!quiet_release && !silent_release && !QDELETED(host) && host.stat != DEAD)
				playsound(host, z121_vore_sound("escape"), z121_serpent_volume(isnull(release_sound_mass) ? mass : release_sound_mass), TRUE)
			to_chat(captive, span_notice("一阵翻涌将我推向外间，紧裹躯体的束缚终于退去。"))
	// 包括尸体和散落物品，全部移出后才允许父类清理容器。
	for(var/atom/movable/content as anything in contents.Copy())
		content.forceMove(destination)
	// 容器先从腹中列表摘下，再按剩余分量重算减速。
	if(!QDELETED(controller) && islist(controller.stomachs))
		controller.stomachs -= src
		controller.refresh_speed()
		controller.refresh_belly_visual()
	captive = null
	digestion = null
	held_rot = null
	held_ai = null
	host = null
	controller = null
	return ..()

/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly
	name = "蛇腹"
	desc = "用替代模式快捷键（默认 Shift+G）在吞入、吞咽、吐出间循环，中键施放。吞入需握牢目标并使其无法绷紧身体，体型越大耗时越久。吞咽可压下腹中挣扎惹起的恶心。吐出需站定，腹中残余越重耗时越久，一次吐尽腹中所有猎物。"
	spell_requirements = NONE
	associated_skill = null
	charge_required = FALSE
	self_cast_possible = TRUE
	cooldown_time = 1 SECONDS
	// 三种形态各用一枚图标：吞入、吞咽、吐出，取自 modular_z121/quirks/serpent_belly.dmi。
	button_icon = 'modular_z121/quirks/serpent_belly.dmi'
	button_icon_state = "swallow"
	// 吞吐不是奥术，不显示施法者脚下的符文与施法后的上升波纹。
	has_visual_effects = FALSE
	// 不播基类的通用奥术施法音；三种形态各自在完成时播放吞咽或呕吐声。
	sound = null
	var/mode = "swallow"

/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly/PreActivate(atom/target)
	// 点击仅用于发动；吞吐对象仍由自身腹部和手中的抓取决定。
	return ..(owner)

/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly/toggle_alt_mode(mob/user)
	if(user != owner || QDELETED(owner))
		return FALSE
	var/datum/component/z121_serpent_belly/ability = owner.GetComponent(/datum/component/z121_serpent_belly)
	if(!ability)
		return FALSE
	if(z121_casting || ability.channeling || ability.releasing)
		to_chat(user, span_warning("喉腹仍在翻涌，暂时无法切换。"))
		return TRUE
	switch(mode)
		if("swallow")
			mode = "gulp"
		if("gulp")
			mode = "release"
		else
			mode = "swallow"
	apply_mode()
	to_chat(user, span_notice("已切换为[name]。"))
	return TRUE

/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly/proc/apply_mode()
	switch(mode)
		if("gulp")
			name = "蛇腹：吞咽"
			button_icon = 'modular_z121/quirks/serpent_belly.dmi'
			button_icon_state = "gulp"
		if("release")
			name = "蛇腹：吐出"
			button_icon = 'modular_z121/quirks/serpent_belly.dmi'
			button_icon_state = "release"
		else
			name = "蛇腹：吞入"
			button_icon = 'modular_z121/quirks/serpent_belly.dmi'
			button_icon_state = "swallow"
	build_all_button_icons()

/datum/action/cooldown/spell/z121/invoked/z121_serpent_belly/z121_apply(atom/cast_on)
	var/mob/living/carbon/human/user = owner
	var/datum/component/z121_serpent_belly/ability = user.GetComponent(/datum/component/z121_serpent_belly)
	var/success
	switch(mode)
		if("gulp")
			success = ability?.gulp()
		if("release")
			success = ability?.release()
		else
			success = ability?.swallow()
	if(!success)
		if(!QDELETED(src) && !QDELETED(user))
			z121_cancel(user)
		return FALSE
	return TRUE

// 体型与残余质量共用四档：0.25、0.5、1、2。
/proc/z121_serpent_tier(value)
	if(value <= 0.3125)
		return 1
	if(value <= 0.625)
		return 2
	if(value <= 1.25)
		return 3
	return 4

// 动作音独占声道，中断时只停止本次动作，不影响环境或其他角色的声音。
/proc/z121_serpent_volume(mass)
	var/static/list/volumes = list(25, 35, 45, 55)
	return volumes[z121_serpent_tier(mass)]

/datum/z121_serpent_audio
	var/datum/weakref/source_ref
	var/channel
	var/timer
	var/volume
	var/swallowing
	var/first_play = TRUE

/datum/z121_serpent_audio/New(mob/living/source, mass, is_swallowing)
	. = ..()
	source_ref = WEAKREF(source)
	channel = SSsounds.reserve_sound_channel(src)
	volume = z121_serpent_volume(mass)
	swallowing = is_swallowing
	play()

/datum/z121_serpent_audio/proc/play()
	timer = null
	var/mob/living/source = source_ref.resolve()
	if(QDELETED(source) || source.stat == DEAD)
		qdel(src)
		return
	playsound(source, z121_vore_sound(swallowing ? "insertion" : "squish"), first_play ? volume : max(15, volume - 10), TRUE, channel = channel)
	first_play = FALSE
	if(swallowing)
		timer = addtimer(CALLBACK(src, PROC_REF(play)), 5 SECONDS, TIMER_STOPPABLE)

/datum/z121_serpent_audio/Destroy()
	if(timer)
		deltimer(timer)
	if(channel)
		for(var/client/listener in GLOB.clients)
			listener.mob?.stop_sound_channel(channel)
		SSsounds.free_datum_channels(src)
	source_ref = null
	return ..()

// 找出两只空手，用来托住腹部；断手与缺失的手不算。
/proc/z121_serpent_free_hands(mob/living/carbon/human/host)
	var/list/free = list()
	for(var/index in 1 to length(host.held_items))
		if(host.held_items[index])
			continue
		if(!host.has_hand_for_held_index(index))
			continue
		free += index
		if(length(free) >= 2)
			break
	return free

// 托着肚子时占住双手的握持物，与提衣摆的 hem_grip 同理：松手即解除托举。
/obj/item/z121_belly_grip
	name = "腹下"
	desc = "托着沉甸甸腹部的一双手。"
	icon = 'icons/mob/roguehudgrabs.dmi'
	icon_state = "grabbing"
	item_state = "grabbing"
	item_flags = ABSTRACT | NOBLUDGEON
	w_class = WEIGHT_CLASS_HUGE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	no_effect = TRUE
	experimental_inhand = FALSE
	experimental_onhip = FALSE
	drop_sound = 'sound/blank.ogg'
	pickup_sound = 'sound/blank.ogg'
	var/datum/component/z121_serpent_belly/controller

/obj/item/z121_belly_grip/dropped(mob/user)
	. = ..()
	if(!QDELETED(controller))
		controller.release_hold("手一松，腹中的分量又沉沉坠了下来。")
	if(!QDELETED(src))
		qdel(src)

/obj/item/z121_belly_grip/Destroy()
	controller = null
	return ..()

#undef SERPENT_BURN_PER_ROUND
#undef SERPENT_LIMB_COST
#undef SERPENT_CORE_COST

#include "serpent_belly_magic.dm"
