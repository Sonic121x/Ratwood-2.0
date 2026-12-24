// 蛇腹者：能力属于身体，腹部容器负责消化、语音隔离和释放时的清理。
/datum/quirk/serpent_belly
	name = "蛇腹者"
	desc = "蛇蜕去旧皮，你却将它的饥饿留在了血肉里。你的喉腹懂得一种古老的进食方式，连尚未止息的心跳，也能藏进温热的黑暗。"
	point_cost = 3
	custom_text = "获得【蛇腹】法术。选中后，用替代模式快捷键（默认 Shift+G）切换吞入、吞咽或吐出，中键施放；吐出则在IC面板的【吐出】里。握牢近旁的血肉，耐心完成吞咽；对方若还站着与你僵持，须先使其倒下或就缚才吞得下去。越是庞大的猎物，越难下咽，也越令步履沉重。"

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

// 账本在离腹后保留，只有在外真正治愈并恢复消融部位才开始新的周期。
/datum/component/z121_serpent_digestion
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/size_factor
	var/nutrition_spent = 0
	var/completed = FALSE
	var/inside = TRUE
	var/recovery_seen = FALSE
	var/list/recovery_snapshot
	var/recovery_timer
	// 离腹后长期未被再次吞入，账本自动消失，避免组件一直挂在角色身上。
	var/idle_timer
	var/idle_timeout = 5 MINUTES
	// 胃液痕迹对外可见，用来判断这名角色离上次被吞过了多久。
	var/last_exit_time = 0
	// 非碳基猎物（动物）的所有伤害都会被引擎折进外伤并封顶，只能自行累计灼烧量来推进度。
	var/animal_damage = 0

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
	if(!part || !part.is_organic_limb())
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
			parts += part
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

// 消化不再按时间推进，而是按全身各部位的烧伤程度衡量；缺失或蚀不动的肢体不参与计算，避免缺肢猎物被瞬间判定为消化完毕。
/datum/component/z121_serpent_digestion/proc/progress()
	var/mob/living/prey = parent
	if(!iscarbon(prey))
		// 非碳基猎物没有可骨化的部位：累计灼烧满两份生命值上限才算消化殆尽。
		// 动物的外伤上限就是生命值上限，死后无法再扣血，必须靠这里的累计量推进。
		return clamp(animal_damage / max(1, prey.maxHealth * 2), 0, 1)
	var/list/parts = z121_serpent_digestible_parts(prey)
	if(!length(parts))
		return 0
	var/sum = 0
	for(var/obj/item/bodypart/part as anything in parts)
		sum += part.skeletonized ? 1 : clamp(part.burn_dam / max(1, part.max_damage), 0, 1)
	return sum / length(parts)

/datum/component/z121_serpent_digestion/proc/has_progress()
	var/mob/living/prey = parent
	if(!iscarbon(prey))
		return animal_damage > 0
	for(var/obj/item/bodypart/part as anything in z121_serpent_digestible_parts(prey))
		if(part.burn_dam > 0 || part.skeletonized)
			return TRUE
	return FALSE

/datum/component/z121_serpent_digestion/proc/fully_skeletonized()
	var/mob/living/prey = parent
	if(!iscarbon(prey))
		return progress() >= 1
	// 可消化的部位都已骨化即完成；没有可消化的血肉时同样视为完成（真空成立）。
	// 注意这与 progress() 对空列表返回 0 不同：全义体猎物请先用 z121_serpent_digestible_parts 判断有没有血肉，再决定文案。
	for(var/obj/item/bodypart/part as anything in z121_serpent_digestible_parts(prey))
		if(!part.skeletonized)
			return FALSE
	return TRUE

/datum/component/z121_serpent_digestion/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	// 腹外的胃液随时间变干，旁人据此大致判断这名角色离开腹部多久。
	if(!inside)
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
	if(fully_skeletonized())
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

/datum/component/z121_serpent_digestion/proc/read_recovery()
	var/mob/living/prey = parent
	var/list/state = list("蛮力" = prey.getBruteLoss(), "灼烧" = prey.getFireLoss(), "毒素" = prey.getToxLoss(), "氧气" = prey.getOxyLoss(), "克隆" = prey.getCloneLoss())
	for(var/datum/wound/wound as anything in prey.get_wounds())
		state["伤口[REF(wound)]"] = max(1, wound.whp)
	if(iscarbon(prey))
		var/mob/living/carbon/body = prey
		for(var/obj/item/organ/organ as anything in body.internal_organs)
			state["器官[organ.slot]"] = organ.damage
		for(var/zone in z121_serpent_limbs())
			var/obj/item/bodypart/part = body.get_bodypart(zone)
			state["肢体[zone]"] = part ? (part.skeletonized ? 1 : 0) : 1
	return state

/datum/component/z121_serpent_digestion/proc/leave_belly()
	inside = FALSE
	last_exit_time = world.time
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
	// 蚀伤或骨化尚未痊愈时保留账本，否则这具半消化的躯体再被吞入会重复结算营养。
	if(has_progress())
		arm_idle_timer()
		return
	qdel(src)

// 用水或肥皂清洗会洗掉胃液，账本也随之移除；烧痕未愈也不必一直挂着组件。
/datum/component/z121_serpent_digestion/proc/on_clean_act(datum/source, strength)
	SIGNAL_HANDLER
	if(inside || strength < CLEAN_MEDIUM)
		return
	var/mob/living/prey = parent
	if(has_progress())
		to_chat(prey, span_notice("表面的胃液被冲净了，可渗进伤口的蚀痕一时还洗不掉。"))
	else
		to_chat(prey, span_notice("清水冲去了皮肤上黏腻的胃液。"))
	qdel(src)

/datum/component/z121_serpent_digestion/proc/queue_recovery_check()
	SIGNAL_HANDLER
	if(inside)
		return
	if(!has_progress())
		// 烧伤与骨化都已复原，本轮账本随之清空，重新被吞时从头计算。
		recovery_snapshot = null
		reset_ledger()
		return
	// 每次变化都留痕，但只在本轮治疗结束后判定；同一拍先受伤再治好也不丢失依据。
	observe_recovery()
	if(recovery_timer)
		return
	// 等治疗、断肢和器官更新调用栈完成，不在半更新状态中重置。
	recovery_timer = addtimer(CALLBACK(src, PROC_REF(check_recovery)), 0, TIMER_STOPPABLE)

// 侵蚀痊愈后清空本轮账本，重新被吞时按当时体型从头结算。
/datum/component/z121_serpent_digestion/proc/reset_ledger()
	nutrition_spent = 0
	completed = FALSE
	recovery_seen = FALSE
	size_factor = z121_serpent_size(parent)

/datum/component/z121_serpent_digestion/proc/observe_recovery()
	var/list/current = read_recovery()
	for(var/key in recovery_snapshot)
		if(recovery_snapshot[key] > current[key])
			recovery_seen = TRUE
	recovery_snapshot = current
	return current

/datum/component/z121_serpent_digestion/proc/check_recovery()
	if(recovery_timer)
		deltimer(recovery_timer)
		recovery_timer = null
	var/mob/living/prey = parent
	if(inside || QDELETED(prey) || istype(prey.loc, /obj/effect/z121_serpent_stomach) || !has_progress())
		return
	var/list/current = observe_recovery()
	if(!recovery_seen || prey.stat == DEAD)
		return
	for(var/key in current)
		if(current[key] > 0)
			return
	reset_ledger()
	to_chat(prey, span_notice("那些留在血肉深处的侵蚀终于平息了，我的躯体重新归于完整。"))

// 完整治疗可能在上层继续恢复器官或肢体，因此仍延后核实最终身体状态。
/datum/component/z121_serpent_digestion/proc/on_fully_healed(datum/source, admin_revive)
	SIGNAL_HANDLER
	if(inside)
		return
	recovery_seen = TRUE
	queue_recovery_check()

/datum/wound/heal_wound(heal_amount)
	var/mob/living/patient = owner ? owner : bodypart_owner?.owner
	. = ..()
	if(patient && . > 0)
		var/datum/component/z121_serpent_digestion/digestion = patient.GetComponent(/datum/component/z121_serpent_digestion)
		if(digestion && !digestion.inside)
			digestion.recovery_seen = TRUE
		digestion?.queue_recovery_check()

/obj/item/bodypart/attach_limb(mob/living/carbon/C, special)
	. = ..()
	var/datum/component/z121_serpent_digestion/digestion = C?.GetComponent(/datum/component/z121_serpent_digestion)
	digestion?.queue_recovery_check()

// 器官自然恢复不一定触发整个人物的生命值更新，也需要在结算后核实。
// 只有伤害真的下降时才广播，避免每次 on_life 的无效调用都做一遍全身快照。
/obj/item/organ/applyOrganDamage(d, maximum = maxHealth)
	var/before = damage
	. = ..()
	if(damage >= before)
		return
	var/datum/component/z121_serpent_digestion/digestion = owner?.GetComponent(/datum/component/z121_serpent_digestion)
	digestion?.queue_recovery_check()

// 参与燃烧的全身部位，按固定顺序记录，便于进度与恢复账本共用。
// 列表只读复用，避免每次调用都重新分配。
/proc/z121_serpent_limbs()
	var/static/list/zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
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
	// 胃袋失效时暂停消化，只在刚失效时提示一次。
	var/stomach_halt_warned = FALSE
	// 蛇腹自己塞进宿主体内的肚子，原本已有腹部器官时不重复插入。
	var/obj/item/organ/belly/added_belly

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
	if(!length(stomachs))
		return used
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
	if(!length(stomachs))
		return size
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive) || !belly.digestion)
			continue
		size += belly.digestion.size_factor
	return size

/datum/component/z121_serpent_belly/proc/has_captive()
	if(!length(stomachs))
		return FALSE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(!QDELETED(belly) && !QDELETED(belly.captive))
			return TRUE
	return FALSE

// 腹中正在消化、且有未蚀尽血肉的第一只容器，负责呈现与吐出的提示。
// 已蚀成白骨的容器不再抢占呈现，否则排在后面的猎物会一直没有进度条与腹鸣提示。
/datum/component/z121_serpent_belly/proc/active_stomach()
	if(!length(stomachs))
		return null
	var/obj/effect/z121_serpent_stomach/fallback
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs)
		if(QDELETED(belly) || QDELETED(belly.captive))
			continue
		if(belly.digestion && !belly.digestion.fully_skeletonized())
			return belly
		if(!fallback)
			fallback = belly
	return fallback

/datum/component/z121_serpent_belly/proc/total_mass()
	var/mass = 0
	if(!length(stomachs))
		return mass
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
		host.add_movespeed_modifier("z121_serpent_belly", multiplicative_slowdown = mass, override = TRUE)
	else
		host.remove_movespeed_modifier("z121_serpent_belly")

// 腹中一旦有分量，就显出鼓起的肚子并撑破上衣；吐空后把自己加的那份肚子收回去。
// 复用「臃肿」与卵生所用的同一个腹部器官与贴图，避免另做一套外观。
/datum/component/z121_serpent_belly/proc/refresh_belly_visual()
	var/mob/living/carbon/human/host = parent
	if(!istype(host) || QDELETED(host) || host.stat == DEAD)
		return
	if(space_taken() <= 0)
		if(!QDELETED(added_belly))
			var/obj/item/organ/belly/gone = added_belly
			added_belly = null
			gone.Remove(host)
			qdel(gone)
			host.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
		return
	// 卵生、臃肿等来源已经给了腹部器官，就直接沿用，不再叠加一层。
	if(!host.getorganslot(ORGAN_SLOT_BELLY))
		added_belly = new()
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
		add_verb(host, /mob/living/carbon/human/proc/z121_serpent_toggle_digestion)

/mob/living/carbon/human/proc/z121_serpent_toggle_digestion()
	set name = "消化开关"
	set category = "IC"
	set desc = "让腹中的消化暂歇，或继续尚未完成的消化。"
	set hidden = FALSE
	var/datum/component/z121_serpent_belly/ability = GetComponent(/datum/component/z121_serpent_belly)
	if(!ability)
		return
	ability.digestion_enabled = !ability.digestion_enabled
	for(var/obj/effect/z121_serpent_stomach/belly as anything in ability.stomachs)
		belly.update_presentation()
	if(ability.digestion_enabled)
		to_chat(src, span_notice("消化已开启。我放任腹中的饥饿苏醒，继续蚀去尚未消融的血肉。"))
	else
		to_chat(src, span_notice("消化已停止。我收敛腹中的饥饿，让其中的血肉暂得喘息。"))

// 呕吐前放出腹中之物。改用信号，不再覆写核心的 human/vomit。
/datum/component/z121_serpent_belly/proc/on_pre_vomit(datum/source)
	SIGNAL_HANDLER
	if(!has_captive())
		return
	// 一次呕吐会把腹中的所有容器连同残渣一并倒出来，只让第一个出声。
	var/first = TRUE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = !first
		first = FALSE
		qdel(belly)

/datum/component/z121_serpent_belly/Destroy()
	interrupted = TRUE
	QDEL_NULL(action_audio)
	clear_channel_signals()
	var/first = TRUE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = !first
		first = FALSE
		belly.silent_release = TRUE
		qdel(belly)
	stomachs = null
	if(parent && !QDELETED(parent))
		var/mob/host = parent
		UnregisterSignal(host, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_LIVING_HEALTH_UPDATE, COMSIG_MOB_LOGIN, COMSIG_MOB_APPLY_DAMGE, COMSIG_MOB_ORGAN_REMOVED, COMSIG_CARBON_PRE_VOMIT))
		remove_verb(host, /mob/living/carbon/human/proc/z121_serpent_toggle_digestion)
		REMOVE_TRAIT(host, "蛇腹者", REF(src))
		host.mob_spell_list -= belly_spell
	QDEL_NULL(belly_spell)
	damage_snapshot = null
	return ..()

/datum/component/z121_serpent_belly/proc/on_host_lost()
	SIGNAL_HANDLER
	interrupted = TRUE
	QDEL_NULL(action_audio)
	var/first = TRUE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = !first
		first = FALSE
		qdel(belly)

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
	if(!istype(removed, /obj/item/organ/stomach) || !has_captive())
		return
	var/mob/living/carbon/human/host = parent
	if(QDELETED(host))
		return
	if(host.stat == DEAD)
		var/first = TRUE
		for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
			if(QDELETED(belly))
				continue
			belly.quiet_release = !first
			first = FALSE
			qdel(belly)
		return
	to_chat(host, span_warning("胃袋被摘去了，腹中的分量再也留不住……"))
	// 先自己清空：宿主若带毒素之爱，vomit 会在发出 PRE_VOMIT 前就返回，猎物会被困住。
	var/first = TRUE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = !first
		first = FALSE
		qdel(belly)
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
	channeling = TRUE
	gulping = TRUE
	interrupted = FALSE
	channel_target = null
	damage_snapshot = read_damage()
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_channel_move))
	to_chat(host, span_notice("我收拢喉腹，慢慢把那股翻涌咽回去。"))
	var/completed = do_mob(host, host, (3 SECONDS), extra_checks = CALLBACK(src, PROC_REF(gulp_valid)))
	channeling = FALSE
	gulping = FALSE
	damage_snapshot = null
	clear_channel_signals()
	if(QDELETED(src))
		return FALSE
	if(!completed)
		if(!QDELETED(host))
			to_chat(host, span_warning("喉间的翻搅没能压下去。"))
		return FALSE
	host.adjust_disgust(-25)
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
	channeling = TRUE
	interrupted = FALSE
	channel_target = target
	channel_size = target.mob_size
	channel_big = !!HAS_TRAIT(target, TRAIT_BIGGUY)
	var/factor = z121_serpent_size(target)
	damage_snapshot = read_damage()
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_channel_move))
	RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_channel_move))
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
	channeling = FALSE
	damage_snapshot = null
	clear_channel_signals()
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
	var/delay = max(1 SECONDS, (4 SECONDS) * mass)
	releasing = TRUE
	interrupted = FALSE
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_release_move))
	primary.release_message(mass, FALSE)
	primary.release_sound_mass = mass
	action_audio = new(host, mass, FALSE)
	// 固定时长，不检查受伤或换手，也不受通用动作的速度倍率影响。
	var/end_time = world.time + delay
	var/start_time = world.time
	var/datum/progressbar/bar = new(host, delay, host)
	host.doing = TRUE
	var/completed = TRUE
	while(world.time < end_time)
		stoplag(1)
		if(QDELETED(src) || !release_valid() || !host.doing)
			completed = FALSE
			break
		bar.update(world.time - start_time)
	if(!QDELETED(host))
		host.doing = FALSE
	qdel(bar)
	if(QDELETED(src))
		return FALSE
	completed = completed && release_valid()
	UnregisterSignal(host, COMSIG_MOVABLE_MOVED)
	releasing = FALSE
	QDEL_NULL(action_audio)
	if(!completed)
		if(!QDELETED(host) && has_captive())
			to_chat(host, span_warning("翻涌卡在喉间，我得停稳身子，重新顺过这口气。"))
		return FALSE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = belly != primary
		qdel(belly)
	return TRUE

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
	releasing = TRUE
	interrupted = FALSE
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_release_move))
	primary.release_message(0, TRUE)
	var/delay = 2 SECONDS
	var/start_time = world.time
	var/end_time = start_time + delay
	var/datum/progressbar/bar = new(host, delay, host)
	host.doing = TRUE
	var/completed = TRUE
	while(world.time < end_time)
		stoplag(1)
		if(QDELETED(src) || interrupted || !host.doing)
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
	if(!completed)
		if(!QDELETED(host) && length(stomachs))
			to_chat(host, span_warning("翻涌卡在喉间，我得停稳身子，重新顺过这口气。"))
		return FALSE
	for(var/obj/effect/z121_serpent_stomach/belly as anything in stomachs.Copy())
		if(QDELETED(belly))
			continue
		belly.quiet_release = belly != primary
		qdel(belly)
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
	var/burn_accum = 0
	var/effect_accum = 0
	var/next_struggle = 0
	var/next_auto_struggle
	var/last_stage = 0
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
	// 腹内的循环闷响：direct 模式的短片段重发，灵魂离体后不再重发，声音自然结束。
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

/obj/effect/z121_serpent_stomach/proc/admit(mob/living/target)
	captive = target
	digestion = target.GetComponent(/datum/component/z121_serpent_digestion)
	if(!digestion)
		digestion = target.AddComponent(/datum/component/z121_serpent_digestion)
		// 捞到时已有的烧伤或骨化不算这次消化的成果，只对之后新烧出的部分结算营养。
		digestion.nutrition_spent = 500 * digestion.size_factor * digestion.progress()
	else
		digestion.check_recovery()
	if(!digestion.has_progress())
		digestion.size_factor = z121_serpent_size(target)
	digestion.inside = TRUE
	digestion.cancel_idle_timer()
	digestion.completed = digestion.fully_skeletonized()
	last_tick_time = world.time
	// 首次灼烧需等满 60 秒，之后每十秒结算一次。
	burn_accum = -(50 SECONDS)
	effect_accum = 0
	next_auto_struggle = world.time + 10 SECONDS
	next_digest_sound = world.time + rand(10 SECONDS, 25 SECONDS)
	last_stage = FLOOR(digestion.progress() * 5, 1)
	// 不施加失能或窒息；仅暂停外部寻路、战斗与会提前销毁尸体的流程。
	pause_ai()
	RegisterSignal(target, COMSIG_COMPONENT_ADDED, PROC_REF(on_component_added))
	RegisterSignal(target, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(block_move))
	RegisterSignal(target, COMSIG_MOB_SAY, PROC_REF(on_speech))
	RegisterSignal(target, COMSIG_QDELETING, PROC_REF(on_captive_deleted))
	RegisterSignal(target, COMSIG_CARBON_HANDLE_SLEEP, PROC_REF(on_captive_sleep))
	capture_rot(target.GetComponent(/datum/component/rot))
	target.forceMove(src)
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
		to_chat(target, span_userdanger("光亮在身后合拢，温热而狭窄的黑暗裹住了我……我还能【抵抗】，试着撑开束缚；若要呼救，恐怕也只有吞下我的那个人听得清。"))

/obj/effect/z121_serpent_stomach/proc/block_move()
	SIGNAL_HANDLER
	// 普通移动和自动寻路不能走出腹部；强制传送不经过此信号。
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/obj/effect/z121_serpent_stomach/relaymove(mob/user, direction)
	return

// 腹中如同裹着床单与被褥：恢复强于普通床铺（sleepy = 3），略逊于奥罗拉圣床（4），入睡也更快。
/obj/effect/z121_serpent_stomach/proc/on_captive_sleep()
	SIGNAL_HANDLER
	// 恢复流程里的 energy_add 在体力见底时会触发表情等阻塞调用，交给异步线程，处理器立即返回。
	INVOKE_ASYNC(src, PROC_REF(apply_sleep_recovery))

/obj/effect/z121_serpent_stomach/proc/apply_sleep_recovery()
	if(QDELETED(src) || QDELETED(captive) || captive.stat == DEAD)
		return
	var/mob/living/carbon/body = captive
	if(!istype(body))
		return
	var/delta = 3.5
	// 消化进行时，胃液不断蚀咬血肉，睡眠也不再生肌长肉；消化停工或已蚀尽才照常治疗。
	// 体力、失血、毒素与体温的恢复不受这条影响，两种状态完全一样。
	var/can_mend = !(controller?.digestion_enabled && controller.stomach_functional()) || digestion?.fully_skeletonized()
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

// 营养只在尚未骨化完毕时按烧伤进度结算，进度本身不再由时间推动。
/obj/effect/z121_serpent_stomach/proc/advance_digestion()
	if(QDELETED(captive) || !digestion)
		return
	var/earned = 500 * digestion.size_factor * digestion.progress()
	var/gain = max(0, earned - digestion.nutrition_spent)
	// 即使宿主已饱腹或正在死亡，猎物提供的这一份营养也已经消耗。
	digestion.nutrition_spent = earned
	if(!QDELETED(host) && host.stat != DEAD && gain > 0)
		host.adjust_nutrition(gain)

// 每十秒把一份灼烧落到随机一个仍有功能的部位上；烧至残废便跳过，等全身尽废再一并骨化。
/obj/effect/z121_serpent_stomach/proc/burn_prey()
	if(QDELETED(captive) || !digestion)
		return
	// 体型越大，单次灼烧越少，整体消化更慢；普通体型全身蚀尽约五分钟。
	var/amount = round(40 / max(0.25, digestion.size_factor), 0.1)
	if(!iscarbon(captive))
		// 非碳基猎物的伤害会被引擎折算成外伤并封顶，进度只能靠这里单独累计；死后仍要继续推进。
		digestion.animal_damage += amount
		captive.adjustFireLoss(amount)
		return
	var/mob/living/carbon/body = captive
	// 只把仍有功能、且尚未骨化的血肉部位放进候选表；残废的肢体不再分摊灼烧。
	var/list/candidates = list()
	for(var/obj/item/bodypart/candidate as anything in z121_serpent_digestible_parts(body))
		if(!candidate.skeletonized && candidate.disabled == BODYPART_NOT_DISABLED)
			candidates += candidate
	if(!length(candidates))
		// 全身血肉肢体都已残废：一并骨化、掏空脏器，再了结这具躯体。
		finish_digestion_body()
		return
	var/obj/item/bodypart/part = pick(candidates)
	if(captive.stat != DEAD)
		to_chat(captive, span_userdanger("原先的温热变作灼痛，湿黏的刺疼又一次漫过皮肤！"))
	part.receive_damage(0, amount)
	if(QDELETED(part) || part.skeletonized)
		return
	if(part.disabled == BODYPART_NOT_DISABLED)
		return
	if(!QDELETED(captive) && captive.stat != DEAD)
		to_chat(captive, span_userdanger("一段肢体彻底失去了知觉，沉甸甸地垂着，再也使不上力气。"))
	// 这是最后一段还能动的血肉：当场一并骨化，了结这具躯体。
	if(length(candidates) <= 1)
		finish_digestion_body()
		return
	if(!QDELETED(host))
		to_chat(host, span_notice("腹中的挣动弱了几分，一截肢体已经被彻底蚀废。"))

// 全身血肉肢体都已残废：一并骨化，销毁体内脏器，再让猎物死去。
/obj/effect/z121_serpent_stomach/proc/finish_digestion_body()
	if(QDELETED(captive) || !iscarbon(captive))
		return
	var/mob/living/carbon/body = captive
	for(var/obj/item/bodypart/part as anything in z121_serpent_digestible_parts(body))
		if(!part.skeletonized)
			part.skeletonize(FALSE)
	if(!QDELETED(captive) && captive.stat != DEAD)
		to_chat(captive, span_userdanger("血肉被尽数蚀空，连脏腑也一并消融，意识随即沉了下去。"))
		captive.death()
	if(QDELETED(captive))
		return
	// 脏器随血肉一同化尽；金属义体造的脏器蚀不动，留在原处。
	for(var/obj/item/organ/organ as anything in body.internal_organs.Copy())
		if(organ.organ_flags & ORGAN_SYNTHETIC)
			continue
		qdel(organ)
	if(!QDELETED(host))
		to_chat(host, span_notice("腹中彻底安静下来，最后一点生气也散了。"))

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
	if(!is_primary())
		drop_progress_image()
		return
	if(progress_client != host.client)
		drop_progress_image()
		progress_client = host.client
	if(progress_image)
		// 消化完成后进度条不再有意义，直接从宿主画面移除，避免残留在角色身上。
		if(digestion.completed || digestion.fully_skeletonized())
			drop_progress_image()
			return
		progress_image.icon_state = "prog_bar_[FLOOR(digestion.progress() * 100, 5)]"
		if(progress_client)
			progress_client.images |= progress_image

/obj/effect/z121_serpent_stomach/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(cleaning_up || !captive || !is_primary())
		return
	// 全身皆是义体或构装体：本就没有可消化的血肉，不能说成已经消化完。
	if(iscarbon(captive) && !length(z121_serpent_digestible_parts(captive)))
		examine_list += span_notice("腹部沉甸甸地坠着，里面没有一丝可供消化的血肉。")
		return
	// 全身尽成白骨即消化完成，腹部不再有血肉的分量。
	if(digestion?.fully_skeletonized())
		examine_list += span_notice("腹部沉甸甸地坠着，其中只剩一具被消化完的骨架。")
		return
	// 腹部隆起的程度按腹中所有猎物的残余合并计算。
	var/mass = QDELETED(controller) ? remaining_mass() : controller.total_mass()
	var/description
	if(mass <= 0.25)
		description = "腹部少许隆起。"
	else if(mass <= 0.5)
		description = "腹部微微鼓起。"
	else if(mass <= 1)
		description = "腹部明显鼓胀。"
	else if(mass <= 1.5)
		description = "腹部沉重地坠起。"
	else
		description = "腹部鼓得满满当当，沉甸甸地垂坠着。"
	examine_list += span_notice(description)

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
	if(world.time < next_struggle)
		to_chat(user, span_warning("方才那阵挣动还未平息，我得缓一缓，才能再使上力气。"))
		return
	next_struggle = world.time + 10 SECONDS
	// 挣动透过血肉传开，正常音效范围内都能听见。
	playsound(host, z121_vore_sound("struggle"), 25, TRUE)
	// 力量对抗体质：挣不脱，但会让宿主翻起恶心；体质越高，恶心越轻。
	// 用 d20 拉开随机性，并给拼死挣扎的猎物 +3 补偿，属性差 2 点时胜率约六成。
	var/prey_roll = captive.STASTR + rand(1, 20)
	var/host_roll = carbon_host.STACON + rand(1, 20)
	var/margin = prey_roll - host_roll
	if(margin < -3)
		to_chat(user, span_warning(pick(list(
			"一阵徒劳的挣动过后，四周依旧紧紧裹着我。",
			"我用力挣了几下，肉壁只是稍稍退开，随即又贴了回来。",
			"我拼死一撑，四周却纹丝不动，力气都被那层温热吞掉了。",
			"我扭动身躯想要挤出去，黑暗却把我抱得更紧。",
		))))
		to_chat(carbon_host, span_notice(pick(list(
			"腹中传来一阵无力的顶撞，很快便平息了。",
			"腹里轻轻动了两下，很快就没了动静。",
			"内里传来几下微弱的反抗，转眼便被血肉的温暖压了下去。",
			"腹中挣了一阵，终究没能撼动分毫。",
		))))
		// 挣动会透过血肉显形，旁人能看见吞噬者的腹部起伏。
		host.visible_message(span_warning("[host]的腹部轻轻起伏了几下，随即平静下来。"), ignored_mobs = list(host))
		return
	var/disgust = clamp(round(6 + max(0, margin) * 25 / max(10, carbon_host.STACON)), 6, 25)
	carbon_host.adjust_disgust(disgust)
	// 颜色即结果：猎物绿=压制、黄=勉强得手、红=失败；宿主红=强烈、橙=轻微、黄=无感。
	if(margin >= 0)
		to_chat(user, span_green(pick(list(
			"我拼尽力气一撑，四周的肉壁猛地一颤，外间传来一声压不住的干呕。",
			"我将脊背抵住四周，狠狠一顶，绷紧的血肉随之一颤。",
			"我猛然撑开双臂，逼得四周一阵痉挛，外间传来压抑的干呕。",
		))))
		to_chat(carbon_host, span_danger(pick(list(
			"腹中猛地一顶，一阵翻搅般的恶心涌上喉头。",
			"内里被狠狠顶了一下，酸水直往喉头翻。",
			"腹中一阵乱撞，搅得胃里翻江倒海。",
		))))
		host.visible_message(span_warning("[host]的腹部猛地鼓起一块，有什么在里头剧烈挣动。"), ignored_mobs = list(host))
	else
		to_chat(user, span_notice(pick(list(
			"我拼死一撑，总算在软壁上撬开一线，腹中随之翻起酸潮。",
			"力气几乎耗尽，我仍勉强蹬出一脚，叫那副身躯一阵反胃。",
			"我抵死挣扎，虽未占上风，也让四周的肉壁抽搐了一下。",
		))))
		to_chat(carbon_host, span_warning(pick(list(
			"腹中一阵虚弱却执拗的顶撞，搅起一丝难忍的恶心。",
			"内里被轻轻顶了一下，酸水泛上喉头，又被压了回去。",
			"有什么在腹中无力地撑撞，惹得胃里一阵翻涌。",
		))))
		host.visible_message(span_warning("[host]的腹部起伏了几下，像是有什么在里头翻动。"), ignored_mobs = list(host))
	log_combat(user, carbon_host, "在蛇腹中挣扎，令其恶心")

// 在正常广播前截获，原文不进入普通广播、气泡及普通无线电转发。
/obj/effect/z121_serpent_stomach/proc/on_speech(mob/living/speaker, list/speech_args)
	SIGNAL_HANDLER
	if(speaker != captive || cleaning_up)
		return
	var/message = speech_args[SPEECH_MESSAGE]
	speech_args[SPEECH_MESSAGE] = null
	if(!length(message) || !speaker.can_speak_vocal(message))
		return
	var/datum/language/language = speech_args[SPEECH_LANGUAGE]
	if(language && (initial(language.flags) & SIGNLANG))
		to_chat(speaker, span_warning("我在黑暗中比划，却没有一双眼睛能看见。"))
		return
	to_chat(speaker, span_notice("我向外唤道：“[message]”"))
	host.show_message(span_notice("我腹中传来一阵闷闷的话语：“[message]”"), MSG_AUDIBLE)
	// 腹中的话语当作悄悄话传递：两格内的人能听清字句，再远便什么也听不见。
	for(var/mob/listener in get_hearers_in_view(2, host))
		if(listener == host || listener == speaker)
			continue
		listener.show_message(span_notice("从[host]腹中传来一阵闷闷的话语：“[message]”"), MSG_AUDIBLE)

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
	if(has_audio || emote.emote_type == EMOTE_AUDIBLE)
		// 去掉句末的句号，方便把动作描述嵌进"听着像是……"。
		var/flavor = message
		if(length(flavor) && copytext(flavor, length(flavor)) == "。")
			flavor = copytext(flavor, 1, length(flavor))
		for(var/mob/listener in get_hearers_in_view(2, host))
			if(listener == host || listener == speaker)
				continue
			if(has_audio)
				// 旁人听到的闷响音量减半，同样做闷化处理。
				listener.playsound_local(get_turf(listener), null, round(emote.snd_vol * 0.5), FALSE, speaker.get_emote_pitch(), S = emote_sound, muffled = SOUND_MUFFLE_SOFT)
			listener.show_message(span_notice("从[host]腹中隐约传出一阵闷响，听着像是[flavor]。"), MSG_AUDIBLE)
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
	if(cleaning_up || QDELETED(captive) || captive.loc != src)
		qdel(src)
		return
	var/elapsed = max(0, world.time - last_tick_time)
	last_tick_time = world.time
	advance_rot()
	// 灵魂离体或死亡后循环音会留在旧客户端上，每秒对一次账。
	sync_loop_sound()
	// 暂停期间不累积灼烧与腐食计时，恢复后也不会补算。
	if(controller?.digestion_enabled && controller.stomach_functional())
		controller.stomach_halt_warned = FALSE
		effect_accum += elapsed
		if(effect_accum >= 10 SECONDS)
			effect_accum -= 10 SECONDS
			// 血肉蚀尽后只剩白骨，腐味也随之散去：消化完成就不再恶心。
			if(is_tainted() && !digestion?.fully_skeletonized() && !HAS_TRAIT(host, TRAIT_ROT_EATER) && !HAS_TRAIT(host, TRAIT_NASTY_EATER))
				// 腐尸与不死之物在腹中翻搅，如同一口口咽下腐肉：毒素渗入，恶心也会慢慢积起来。
				host.adjustToxLoss(2)
				host.add_nausea(15)
				if(!rot_taste_warned)
					rot_taste_warned = TRUE
					host.add_stress(/datum/stressevent/rotfood)
					to_chat(host, span_warning("腹中那股腐坏的气味直往上涌，像嚼了一口烂肉……"))
				if(QDELETED(src) || cleaning_up)
					return
		if(iscarbon(captive) && !length(z121_serpent_digestible_parts(captive)))
			// 全是金属义体或构装体：没有可供灼烧的血肉，提示一次后不再重复。
			if(!no_flesh_warned)
				no_flesh_warned = TRUE
				to_chat(host, span_warning("我的胃徒劳地痉挛着，里面全是金属，没有可以消化的血肉。我得把它吐出去。"))
		else if(!digestion.fully_skeletonized())
			burn_accum += elapsed
			while(burn_accum >= 10 SECONDS && digestion && !digestion.fully_skeletonized())
				burn_accum -= 10 SECONDS
				burn_prey()
			advance_digestion()
		else if(!digestion.completed)
			// 血肉已被蚀尽：消化完成，此后不再提供营养，也不自动排出。
			digestion.completed = TRUE
			burn_accum = 0
			// 消化完成的音效只回给宿主本人。
			if(!QDELETED(host))
				host.playsound_local(host, z121_vore_sound("death"), 50, TRUE)
			if(!iscarbon(captive))
				// 非碳基猎物没有残骸可留：蚀到生命值 -100% 便彻底化尽，只把骨头、毛皮之类的残余留在腹中。
				to_chat(host, span_notice("腹中的猎物已消融殆尽，只剩些骨头与毛皮留在了腹中。"))
				// 先把猎物身上的物品收进腹中，再留下屠宰残余，尸体销毁后这些东西仍由腹部保管。
				save_items()
				drop_butcher_remains(captive)
				holding_remains = TRUE
				qdel(captive)
				return
			if(z121_serpent_has_metal_limbs(captive))
				to_chat(host, span_warning("血肉蚀尽了，剩下的只有蚀不掉的金属义体。真是扫兴，该把它吐出去了。"))
			else
				to_chat(host, span_notice("我的肚子发出一声满足的咕噜，这一餐吃干净了。是时候把残骸排出去。"))
			if(!QDELETED(captive) && captive.stat != DEAD)
				to_chat(captive, span_userdanger("最后一丝血肉也被蚀尽，我只剩一副支撑着意识的骨架。"))
		// 消化期间腹部偶尔发出腹鸣，周围的人也听得见。
		if(!digestion.completed && !QDELETED(host) && world.time >= next_digest_sound)
			next_digest_sound = world.time + rand(15 SECONDS, 20 SECONDS)
			playsound(host, z121_vore_sound("growl"), 40, TRUE)
	else if(controller?.digestion_enabled && !controller.stomach_halt_warned)
		// 胃袋废掉后消化停摆，但腹中的猎物仍被关着，需要玩家自行吐出。
		controller.stomach_halt_warned = TRUE
		to_chat(host, span_warning("我的肚子沉甸甸地坠着，却没有半点消化的动静。"))
	var/stage = FLOOR(digestion.progress() * 5, 1)
	if(stage > last_stage)
		last_stage = stage
		if(captive.stat != DEAD)
			to_chat(captive, span_userdanger("黑暗更深地侵入血肉，躯体边缘传来的感觉正一点点变得陌生。"))
	update_presentation()
	if(world.time >= next_auto_struggle)
		next_auto_struggle += 10 SECONDS
		// 无账号的非玩家心智仍可自动挣扎；玩家掉线或离魂后不自动接管。
		if(!digestion.has_player_owner() && captive.stat != DEAD)
			container_resist(captive)
			if(QDELETED(src) || cleaning_up)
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
		// 引擎把"躺在地上"的入睡门槛设成 25、床铺是 12；这里每两秒补 2 点，约十四秒就能越线。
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
	// 消化完成后的销毁：物品已收进腹中，容器继续保管残骸，等待宿主吐出。
	if(holding_remains)
		unregister_captive()
		captive = null
		digestion = null
		// 猎物已化尽，只余残骸；减速随之按剩下的分量重算。
		controller?.refresh_speed()
		return
	// 外部删除只保全物品，不补发尚未消化的营养，也不递归删除正在销毁的角色。
	save_items()
	unregister_captive()
	captive = null
	digestion = null
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), 0)

/obj/effect/z121_serpent_stomach/proc/unregister_captive()
	if(captive)
		UnregisterSignal(captive, list(COMSIG_MOB_SAY, COMSIG_QDELETING, COMSIG_COMPONENT_ADDED, COMSIG_MOVABLE_PRE_MOVE, COMSIG_CARBON_HANDLE_SLEEP))

// 腹内循环闷响：一次只播一个片段，按片段长度重发；灵魂离体后没人再发，声音自然停下。
/datum/looping_sound/z121_serpent_loop
	mid_sounds = 'modular_z121/sound/vore/prey/loop.ogg'
	volume = 30
	reserve_random_channel = TRUE
	never_native_repeat = TRUE

/datum/looping_sound/z121_serpent_loop/New(mob/living/_parent)
	// direct 模式只把声音送给父对象本人；_direct 必须显式传入，New 会用参数覆盖类型默认值。
	. = ..(_parent, FALSE, TRUE)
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

// 循环音跟着灵魂走：活着且有客户端就播放，死亡或离体就停。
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

#include "serpent_belly_magic.dm"
