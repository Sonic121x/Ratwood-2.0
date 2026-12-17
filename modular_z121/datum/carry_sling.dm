// 改编自 NullDagaf 的 SPLURT PR #685（50ac122），改为按束带维护两名乘客，沿用 Ratwood 的移动与束缚槽。
// https://github.com/SPLURT-Station/S.P.L.U.R.T-tg/pull/685
/mob/living/carbon/human
	var/datum/component/riding/human/carry_sling/sling_rack
	var/datum/carry_sling_link/sling_passage

/proc/z121_has_sling_restraints(mob/living/carbon/human/passenger)
	var/obj/item/arms = passenger.handcuffed
	var/obj/item/legs = passenger.legcuffed
	return !QDELETED(arms) && !QDELETED(legs) && arms != legs && arms.loc == passenger && legs.loc == passenger && istype(arms, /obj/item/rope) && istype(legs, /obj/item/rope)

// 普通背负在目标移入同格之前就会创建组件。未成功背起人时，可能留有空的普通组件。
/mob/living/carbon/human/proc/has_sling_conflict()
	if(has_buckled_mobs())
		return TRUE
	var/datum/component/riding/riding = GetComponent(/datum/component/riding)
	return riding && (riding.type != /datum/component/riding/human || riding.driver)

/proc/z121_attach_sling(datum/carry_sling_link/trip)
	if(QDELETED(trip) || !(trip.position in list(SLING_FRONT, SLING_BACK, SLING_BELLY)))
		return FALSE
	var/mob/living/carbon/human/carrier = trip.carrier
	var/mob/living/carbon/human/passenger = trip.passenger
	var/obj/item/carry_sling/sling = trip.sling
	if(QDELETED(sling) || !sling.can_bind(trip))
		return FALSE
	// 放开抓握会强制解开同一目标，须在扣上束带前完成。
	if(passenger.pulledby)
		passenger.pulledby.stop_pulling()
	if(QDELETED(sling) || !sling.can_bind(trip))
		return FALSE
	var/datum/component/riding/human/carry_sling/rack = carrier.sling_rack
	if(!rack)
		var/datum/component/riding/human/unused = carrier.GetExactComponent(/datum/component/riding/human)
		if(unused && !unused.driver)
			qdel(unused)
		rack = carrier.AddComponent(/datum/component/riding/human/carry_sling)
	if(!rack || rack.boarding)
		return FALSE

	trip.capture_pose()
	rack.boarding = passenger
	// 对角相邻已通过 Adjacent 的边界和拐角检查。用零方向直接尝试进入目标格，
	// 仍走 Exit/Enter 和移动信号，避免 step_towards 拆步后将人留在中间格。
	if(passenger.x != carrier.x && passenger.y != carrier.y)
		passenger.Move(carrier.loc, NONE)
		if(QDELETED(rack) || QDELETED(trip) || passenger.loc != carrier.loc || !sling.can_bind(trip))
			if(!QDELETED(rack))
				rack.boarding = null
				if(!length(rack.links))
					qdel(rack)
			return FALSE
	// 只为本次装载扩容。普通背人仍受原上限和原来的骑乘规则约束。
	var/old_limit = carrier.max_buckled_mobs
	carrier.max_buckled_mobs = max(old_limit, carrier.has_buckled_mobs() + 1)
	var/success = carrier.buckle_mob(passenger, TRUE, TRUE)
	if(!QDELETED(carrier))
		carrier.max_buckled_mobs = old_limit
	if(!QDELETED(rack))
		rack.boarding = null
	// 原生扣带会触发移动与装备回调，须在登记乘客前最后核对一次身份。
	if(!success || QDELETED(rack) || QDELETED(trip) || !trip.valid_passenger() || passenger.buckled != carrier || !z121_has_sling_restraints(passenger) || !sling.is_worn_by(carrier))
		if(!QDELETED(carrier) && !QDELETED(passenger) && passenger.buckled == carrier)
			carrier.unbuckle_mob(passenger, TRUE)
		if(!QDELETED(rack) && !length(rack.links))
			qdel(rack)
		return FALSE

	rack.links += trip
	passenger.sling_passage = trip
	sling.link = trip
	ADD_TRAIT(sling, TRAIT_NODROP, REF(trip))
	if(QDELETED(trip))
		return FALSE
	trip.watch_binding()
	trip.restrict_abilities()
	if(QDELETED(trip))
		return FALSE
	rack.update_load()
	trip.refresh_pose(carrier.dir)
	if(QDELETED(trip))
		return FALSE
	trip.setup_actions()
	return TRUE

/datum/carry_sling_link
	var/mob/living/carbon/human/carrier
	var/mob/living/carbon/human/passenger
	var/datum/mind/passenger_mind
	var/client/passenger_client
	var/obj/item/carry_sling/sling
	var/position
	var/reverse_facing

/datum/carry_sling_link/proc/is_current()
	return !QDELETED(src) && !QDELETED(carrier) && !QDELETED(passenger) && !QDELETED(sling) && sling.link == src && passenger.sling_passage == src && passenger.buckled == carrier && (src in carrier.sling_rack?.links)

/datum/carry_sling_link/proc/valid_passenger()
	return ishuman(passenger) && !QDELETED(passenger) && passenger.stat != DEAD \
		&& passenger_client && passenger.client == passenger_client && passenger_client.mob == passenger \
		&& !QDELETED(passenger_mind) && passenger.mind == passenger_mind && passenger_mind.current == passenger

// 直接清空 current 的离体路径不经过 transfer_to，也就不会发出原生转移信号。
#define COMSIG_Z121_SLING_MIND_LEFT "z121_sling_mind_left"

/datum/mind/set_current(mob/new_current)
	var/mob/old_body = current
	. = ..()
	if(old_body && current != old_body)
		SEND_SIGNAL(src, COMSIG_Z121_SLING_MIND_LEFT)

// 选位置期间离体又返回、死亡又复活或重新登录，都不能沿用上一次捆绑请求。
/datum/carry_sling_link/proc/watch_identity()
	RegisterSignal(passenger, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(on_lost))
	RegisterSignal(passenger_mind, list(COMSIG_QDELETING, COMSIG_MIND_TRANSFERRED, COMSIG_Z121_SLING_MIND_LEFT), PROC_REF(on_lost))
	RegisterSignal(sling, COMSIG_QDELETING, PROC_REF(on_lost))
	RegisterSignal(carrier, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(on_lost))

#undef COMSIG_Z121_SLING_MIND_LEFT

/datum/carry_sling_link/proc/watch_binding()
	// 扣好后，携带者与束带分别由骑乘组件和物品的销毁流程负责解绑。
	UnregisterSignal(carrier, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF))
	UnregisterSignal(sling, COMSIG_QDELETING)
	RegisterSignal(passenger, COMSIG_MOVABLE_MOVED, PROC_REF(on_passenger_moved))
	for(var/obj/item/restraint in list(passenger.handcuffed, passenger.legcuffed))
		RegisterSignal(restraint, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED), PROC_REF(on_lost))

/datum/carry_sling_link/proc/on_lost()
	SIGNAL_HANDLER
	if(passenger?.sling_passage == src)
		release()
	else
		qdel(src)

/datum/carry_sling_link/proc/on_passenger_moved(datum/source, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(forced && passenger.loc != carrier.loc)
		release()

// 所有解绑都走原生流程，post_unbuckle_mob 在角色恢复默认图层后统一收尾。
/datum/carry_sling_link/proc/release()
	if(!passenger || passenger.sling_passage != src || !carrier || passenger.buckled != carrier)
		return FALSE
	return !!carrier.unbuckle_mob(passenger, TRUE)

/datum/carry_sling_link/Destroy()
	if(passenger?.sling_passage == src)
		passenger.sling_passage = null
		restore_abilities()
		remove_actions()
		restore_pose()
	if(sling?.link == src)
		sling.link = null
		REMOVE_TRAIT(sling, TRAIT_NODROP, REF(src))
	sling = null
	passenger_mind = null
	passenger_client = null
	passenger = null
	carrier = null
	return ..()

/datum/component/riding/human/carry_sling
	del_on_unbuckle_all = FALSE
	/// 每个背槽只穿一条束带。身前、身后、腹下三选二，不额外增加载人数。
	var/list/links = list()
	var/mob/living/carbon/human/boarding
	var/old_blocks_spells
	var/old_prevents_pull
	var/old_buckle_lying
	var/old_dodge
	var/turf/step_destination
	var/move_count = 0

/datum/component/riding/human/carry_sling/Initialize()
	var/mob/living/carbon/human/wearer = parent
	if(!istype(wearer) || wearer.has_buckled_mobs() || wearer.sling_rack)
		return COMPONENT_INCOMPATIBLE
	. = ..()
	wearer.sling_rack = src
	old_blocks_spells = wearer.buckle_blocks_spells
	old_prevents_pull = wearer.buckle_prevents_pull
	old_buckle_lying = wearer.buckle_lying
	old_dodge = wearer.mob_can_dodge
	wearer.buckle_blocks_spells = TRUE
	wearer.buckle_prevents_pull = TRUE
	RegisterSignal(wearer, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(release_all))
	RegisterSignal(wearer, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_turn))
	RegisterSignal(wearer, COMSIG_MOB_UPDATE_SIGHT, PROC_REF(on_sling_sight))
	RegisterSignal(wearer, COMSIG_LIVING_LIFE, PROC_REF(check_load))
	RegisterSignal(wearer, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	add_verb(wearer, /mob/living/carbon/human/proc/help_release_sling)

/datum/component/riding/human/carry_sling/Destroy(force, silent)
	var/mob/living/carbon/human/wearer = parent
	if(wearer?.sling_rack == src)
		release_all()
		clear_front_vision()
		wearer.sling_rack = null
		wearer.buckle_blocks_spells = old_blocks_spells
		wearer.buckle_prevents_pull = old_prevents_pull
		wearer.buckle_lying = old_buckle_lying
		wearer.mob_can_dodge = old_dodge
		wearer.remove_movespeed_modifier(MOVESPEED_ID_HUMAN_CARRYING)
		remove_verb(wearer, /mob/living/carbon/human/proc/help_release_sling)
	return ..()

/datum/component/riding/human/carry_sling/proc/get_link(position)
	for(var/datum/carry_sling_link/trip as anything in links)
		if(trip.position == position)
			return trip

/datum/component/riding/human/carry_sling/proc/release_all()
	SIGNAL_HANDLER
	for(var/datum/carry_sling_link/trip as anything in links.Copy())
		trip.release()

/datum/component/riding/human/carry_sling/proc/detach(datum/carry_sling_link/trip)
	links -= trip
	if(trip.position == SLING_FRONT)
		clear_front_vision()
	qdel(trip)
	if(!length(links))
		if(!QDELETED(src))
			qdel(src)
		return
	update_load()

/datum/component/riding/human/carry_sling/proc/update_load()
	var/mob/living/carbon/human/wearer = parent
	wearer.mob_can_dodge = FALSE
	var/delay = (wearer.STASTR < 10 ? 3 : 1) * length(links)
	wearer.add_movespeed_modifier(MOVESPEED_ID_HUMAN_CARRYING, override = TRUE, multiplicative_slowdown = delay)

/datum/component/riding/human/carry_sling/proc/check_load()
	SIGNAL_HANDLER
	var/mob/living/carbon/human/wearer = parent
	for(var/datum/carry_sling_link/trip as anything in links.Copy())
		if(QDELETED(trip))
			continue
		if(!trip.is_current() || !trip.valid_passenger() || !trip.sling.is_worn_by(wearer) || trip.passenger.loc != wearer.loc || !z121_has_sling_restraints(trip.passenger) || (trip.position == SLING_BELLY && !wearer.can_use_sling_belly()))
			trip.release()
			continue
		trip.check_interaction()
		trip.refresh_pose(wearer.dir)
	if(!QDELETED(src))
		update_load()

/datum/component/riding/human/carry_sling/proc/on_examine(mob/living/carbon/human/wearer, mob/viewer, list/lines)
	SIGNAL_HANDLER
	for(var/datum/carry_sling_link/trip as anything in links)
		lines += span_notice("[trip.passenger]被[trip.reverse_facing ? "反绑" : "正绑"]在[wearer][z121_sling_position_name(trip.position)]。")
	if(ishuman(viewer) && viewer != wearer && wearer.Adjacent(viewer) && !viewer.incapacitated())
		lines += "<a href='?src=[REF(src)];help_release_sling=1'>帮忙解开载人束带</a>"

/datum/component/riding/human/carry_sling/Topic(href, list/href_list)
	if(!href_list["help_release_sling"])
		return ..()
	var/mob/living/carbon/human/wearer = parent
	if(ishuman(usr) && wearer?.sling_rack == src && (wearer in oview(1, usr)) && wearer.Adjacent(usr))
		wearer.help_release_sling()

// 人类骑乘的默认逻辑会在首位骑手离开时摔下所有人。束带不选驾驶者，也不发放骑术经验。
/datum/component/riding/human/carry_sling/vehicle_mob_buckle(datum/source, mob/living/M, force)
	M.updating_glide_size = FALSE
	M.refresh_movement_buttons()

/datum/component/riding/human/carry_sling/vehicle_mob_unbuckle(datum/source, mob/living/M, force)
	M.updating_glide_size = TRUE
	M.refresh_movement_buttons()

/datum/component/riding/human/carry_sling/can_rider_steer(mob/user)
	return FALSE

/datum/component/riding/human/carry_sling/handle_ride(mob/user, direction)
	return FALSE

/datum/component/riding/human/carry_sling/force_dismount(mob/living/user)
	return FALSE

/datum/component/riding/human/carry_sling/proc/on_turn(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	for(var/datum/carry_sling_link/trip as anything in links)
		trip.refresh_pose(new_dir)

/datum/component/riding/human/carry_sling/handle_vehicle_layer()
	var/mob/living/carbon/human/wearer = parent
	for(var/datum/carry_sling_link/trip as anything in links)
		trip.refresh_pose(wearer.dir)

/datum/component/riding/human/carry_sling/handle_vehicle_offsets(mob/living/driver)
	handle_vehicle_layer()

/datum/component/riding/human/carry_sling/vehicle_moved(datum/source, atom/old_loc, direction, forced)
	var/mob/living/carbon/human/wearer = parent
	if(old_loc != wearer.loc)
		move_count++
	step_destination = null
	if(!isturf(wearer.loc))
		release_all()
		return
	// 原生 Move 先通知携带者移动，之后才逐个移动乘客。只有 forceMove 需要补上同步。
	if(!forced && isturf(old_loc) && old_loc != wearer.loc && old_loc.z == wearer.z && get_dist(old_loc, wearer) == 1)
		step_destination = wearer.loc
	for(var/datum/carry_sling_link/trip as anything in links.Copy())
		if(!trip?.is_current())
			continue
		var/mob/living/carbon/human/passenger = trip.passenger
		passenger.set_glide_size(wearer.glide_size)
		if(forced && passenger.loc != wearer.loc)
			passenger.forceMove(wearer.loc)
			if(!QDELETED(trip))
				trip.refresh_pose(wearer.dir)

// 一次斜向移动可以触发多次 Moved。仅在客户端实际完成一步后计数，不计外力、传送和回滚。
/client/Move(new_loc, direct)
	if(world.time < move_delay || !ishuman(mob) || !mob.has_buckled_mobs())
		return ..()
	var/mob/living/carbon/human/wearer = mob
	var/datum/component/riding/human/carry_sling/rack = wearer.sling_rack
	if(!rack)
		return ..()
	var/atom/origin = wearer.loc
	rack.step_destination = null
	. = ..()
	if(!QDELETED(rack) && mob == wearer && wearer.loc != origin && rack.step_destination == wearer.loc)
		rack.step_destination = null
		for(var/datum/carry_sling_link/trip as anything in rack.links.Copy())
			trip.count_step()

/datum/component/riding/human/carry_sling/proc/passengers_at(atom/destination)
	for(var/datum/carry_sling_link/trip as anything in links)
		if(trip.passenger.loc != destination)
			return FALSE
	return TRUE

/mob/living/carbon/human/handle_buckled_mob_movement(newloc, direct, glide_size_override)
	// 斜向输入的内层 step 已移动过全部乘客，不能再向同一格 Move 一次。
	if(sling_rack?.passengers_at(newloc))
		sling_rack.handle_vehicle_layer()
		return TRUE
	. = ..()
	if(sling_rack)
		// 乘客自身的 Move 会强制面向行进方向，最后再恢复前后方向。
		sling_rack.handle_vehicle_layer()

/mob/living/carbon/human/CanPass(atom/movable/mover, turf/target)
	if(sling_rack && mover && sling_rack.boarding == mover)
		return TRUE
	if(sling_passage && ishuman(mover))
		var/mob/living/carbon/human/other = mover
		var/mob/living/carbon/human/wearer = sling_passage.carrier
		if(other.sling_passage?.carrier == wearer || wearer.sling_rack?.boarding == other)
			return TRUE
	return ..()

/mob/living/carbon/human/can_zFall(turf/T, levels)
	if(sling_passage && buckled && loc == buckled.loc)
		return FALSE
	return ..()

/mob/living/carbon/human/buckle_mob(mob/living/target, force = FALSE, check_loc = TRUE, lying_buckle = FALSE, hands_needed = 0, target_hands_needed = 0)
	if(sling_passage || (sling_rack && sling_rack.boarding != target))
		return FALSE
	if(ishuman(target))
		var/mob/living/carbon/human/other = target
		if(other.sling_rack || other.sling_passage)
			return FALSE
	return ..()

/mob/living/carbon/human/can_buckle()
	if(sling_rack)
		return FALSE
	return ..()

// 普通防御入口只在格挡和闪避同时禁用时才返回，载人时仍允许格挡。
/mob/living/carbon/human/attempt_dodge(datum/intent/attack_intent, mob/living/user)
	if(sling_rack)
		return FALSE
	return ..()

// 防止抓握的松手回调绕过束带读条，把同一名乘客强制放下。
/mob/living/carbon/human/can_be_pulled(user, grab_state, force)
	if(sling_passage)
		return FALSE
	return ..()

/mob/living/carbon/human/can_unbuckle()
	if(sling_passage)
		return FALSE
	return ..()

/mob/living/carbon/human/post_unbuckle_mob(mob/living/M)
	. = ..()
	if(sling_rack && ishuman(M))
		var/mob/living/carbon/human/passenger = M
		var/datum/carry_sling_link/trip = passenger.sling_passage
		if(trip?.carrier == src)
			sling_rack.detach(trip)
			if(!QDELETED(passenger) && !passenger.zfalling && isturf(passenger.loc))
				var/turf/floor = passenger.loc
				floor.zFall(passenger)

/mob/living/carbon/human/update_handcuffed()
	. = ..()
	if(sling_passage && !z121_has_sling_restraints(src))
		sling_passage.release()

/mob/living/carbon/human/set_legcuffed(obj/item/cuffs, mob/user)
	. = ..()
	if(sling_passage && !z121_has_sling_restraints(src))
		sling_passage.release()

// 躺下、起身、翻身以及匍匐换向都会更新变换矩阵，后两者不一定经过 update_mobility。
/mob/living/carbon/human/update_transform(forcepixel)
	. = ..()
	if(sling_rack && buckle_lying != lying)
		buckle_lying = lying
		sling_rack.handle_vehicle_layer()
	else if(sling_rack)
		sling_rack.update_front_vision()
	else if(sling_passage?.position == SLING_FRONT)
		sling_passage.carrier?.sling_rack?.update_front_vision()

// 点击转身早于原生束缚检查。由束带统一设置乘客朝向，避免点击覆盖正绑或反绑。
/mob/living/carbon/human/face_atom(atom/A)
	if(sling_passage)
		return FALSE
	return ..()

/mob/living/carbon/human/swap_lying_direction()
	if(sling_passage)
		to_chat(src, span_warning("束带固定着我，没法独自翻身。"))
		return FALSE
	return ..()

/mob/living/carbon/human/update_mobility()
	// 原生强制躺卧会写入 resting。起身或解带时先恢复乘客意愿，再由原生逻辑处理昏迷等状态。
	if(sling_passage)
		if(buckled && buckled.buckle_lying)
			if(isnull(sling_passage.prior_resting))
				sling_passage.prior_resting = resting
		else if(!isnull(sling_passage.prior_resting))
			resting = sling_passage.prior_resting
			sling_passage.prior_resting = null
	. = ..()
	if(!sling_rack && !sling_passage)
		return
	if(sling_passage && buckled && lying)
		layer = sling_passage.lying_layer()
	if(sling_rack && buckled)
		sling_rack.release_all()
	if(stat != CONSCIOUS || IsUnconscious() || IsSleeping() || HAS_TRAIT(src, TRAIT_DEATHCOMA))
		sling_passage?.reset_interaction()
		for(var/datum/carry_sling_link/trip in sling_rack?.links)
			trip.reset_interaction()

// 即使两次读条检查之间携带者已经回到原格，移动仍会打断挣扎。
/datum/carry_sling_link/proc/can_keep_struggling(start_move_count)
	return is_current() && carrier.sling_rack.move_count == start_move_count && passenger.loc == carrier.loc

// 挣脱只解开束带。手脚原有的绳索/铁链仍归各自的束缚槽管理。
/mob/living/carbon/human/resist_buckle()
	var/datum/carry_sling_link/trip = sling_passage
	if(!trip)
		return ..()
	if(doing || surrendering || stat != CONSCIOUS || HAS_TRAIT(src, TRAIT_PARALYSIS) || !trip.is_current())
		return FALSE
	var/obj/item/carry_sling/sling = trip.sling
	var/obj/item/rope/rope_type = /obj/item/rope
	var/delay = initial(rope_type.slipouttime) * clamp(1 - (STASTR - 10) * 0.1, 0, 1)
	if(mind?.has_antag_datum(/datum/antagonist/zombie) && STASTR < 20)
		delay = 10 SECONDS
	changeNext_move(CLICK_CD_BREAKOUT)
	last_special = world.time + CLICK_CD_BREAKOUT
	visible_message(span_warning("[src]开始挣扎，试图从束带中脱身。"), span_notice("我开始挣脱束带。"))
	var/datum/callback/checks = CALLBACK(trip, TYPE_PROC_REF(/datum/carry_sling_link, can_keep_struggling), trip.carrier.sling_rack.move_count)
	if(delay && (!do_after(src, delay, needhand = FALSE, target = trip.carrier, extra_checks = checks) || !checks.Invoke()))
		if(sling_passage == trip)
			to_chat(src, span_warning("我没能挣脱束带。"))
		return FALSE
	if(sling_passage != trip || !trip.release())
		return FALSE
	visible_message(span_notice("[src]挣脱了束带！"), span_notice("我挣脱了束带！"))
	log_combat(src, sling, "挣脱了载人束带")
	return TRUE

// 姿态独立于角色自身的尺寸、旋转和其他来源的像素偏移。
/datum/carry_sling_link
	var/original_pose_layer
	var/original_pose_dir
	var/prior_resting
	var/pose_scale = 1
	var/pose_angle = 0
	var/matrix/pose_base
	var/matrix/pose_applied

/datum/carry_sling_link/proc/capture_pose()
	original_pose_layer = passenger.layer
	original_pose_dir = passenger.dir

// 兽形下身也包含鱼尾、蛇尾和双足山羊腿，只有蹄、爪四足适合腹下悬挂。
/mob/living/carbon/human/proc/can_use_sling_belly()
	var/obj/item/bodypart/taur/body = get_taur_tail()
	if(!body)
		return FALSE
	var/static/list/quadrupeds = typecacheof(list(
		/obj/item/bodypart/taur/horse,
		/obj/item/bodypart/taur/deer,
		/obj/item/bodypart/taur/drake,
		/obj/item/bodypart/taur/dragon,
		/obj/item/bodypart/taur/noodle,
		/obj/item/bodypart/taur/sloog,
		/obj/item/bodypart/taur/otie,
		/obj/item/bodypart/taur/canine,
		/obj/item/bodypart/taur/venard,
		/obj/item/bodypart/taur/redpanda,
		/obj/item/bodypart/taur/rat,
		/obj/item/bodypart/taur/skunk,
		/obj/item/bodypart/taur/kitsune,
		/obj/item/bodypart/taur/feline,
		/obj/item/bodypart/taur/snep,
		/obj/item/bodypart/taur/tiger,
	))
	return is_type_in_typecache(body, quadrupeds)

/datum/carry_sling_link/proc/lying_layer()
	if(position == SLING_BELLY)
		return carrier.layer - 0.08
	return carrier.layer + (position == SLING_FRONT ? 0.04 : -0.04)

// 反复转向时从同一底图矩阵计算，避免累计旋转误差。若期间有其他变形，只撤销背带施加的部分。
/datum/carry_sling_link/proc/apply_pose_transform(new_scale, new_angle)
	if(new_scale == pose_scale && new_angle == pose_angle)
		return
	var/matrix/current = matrix(passenger.transform)
	if(pose_applied && current.a == pose_applied.a && current.b == pose_applied.b && current.d == pose_applied.d && current.e == pose_applied.e)
		current.a = pose_base.a
		current.b = pose_base.b
		current.d = pose_base.d
		current.e = pose_base.e
	else if(pose_applied)
		var/shift_x = current.c
		var/shift_y = current.f
		current.Turn(-pose_angle)
		current.Scale(1 / pose_scale)
		current.c = shift_x
		current.f = shift_y
	pose_scale = new_scale
	pose_angle = new_angle
	if(new_scale != 1 || new_angle)
		pose_base = matrix(current)
		current.Scale(new_scale)
		current.Turn(new_angle)
		current.c = pose_base.c
		current.f = pose_base.f
		pose_applied = matrix(current)
	else
		pose_base = null
		pose_applied = null
	passenger.transform = current
	passenger.update_vision_cone()

/datum/carry_sling_link/proc/refresh_pose(facing)
	if(!is_current())
		return
	if(passenger.lying != carrier.lying)
		passenger.update_mobility()
		if(!is_current())
			return
	if(passenger.is_shifted)
		passenger.unpixel_shift()
		if(passenger.lying)
			passenger.update_transform()
	var/is_front = position == SLING_FRONT
	var/belly = position == SLING_BELLY
	var/carrier_size = carrier.dna?.current_body_size || BODY_SIZE_NORMAL
	var/passenger_size = passenger.dna?.current_body_size || BODY_SIZE_NORMAL
	var/side = facing & EAST ? 1 : (facing & WEST ? -1 : 0)
	var/depth = side ? 0 : (facing & NORTH ? 1 : -1)
	var/offset_x = carrier.pixel_x
	var/offset_y = carrier.pixel_y
	var/pose_layer
	var/pose_dir = reverse_facing ? turn(facing, 180) : facing
	if(carrier.lying)
		// 双方已有相同的原生躺卧旋转和落地偏移，避免重复叠加腹下悬挂角度。
		apply_pose_transform(belly ? 0.8 : 1, 0)
		offset_y = carrier.get_standard_pixel_y_offset()
		if(belly)
			offset_x -= (carrier.lying == 90 ? 4 : -4) * carrier_size
			offset_y -= 10 * carrier_size
		else
			offset_y += (is_front ? -5 : 5) * carrier_size
		pose_layer = lying_layer()
	else if(belly)
		var/under_body = 4 + (carrier_size - 1) * 10
		offset_x -= side * under_body
		offset_y -= 12 - (carrier_size - 1) * 3 + depth * under_body
		offset_y -= 16 * (passenger_size - 1) * 0.8
		pose_layer = carrier.layer - 0.08
		apply_pose_transform(0.8, side * 80)
	else
		offset_x += side * (is_front ? 7 * carrier_size - 1 : -8 * carrier_size)
		offset_y += 14 * carrier_size - 10 - 16 * (passenger_size - 1)
		offset_y += depth * (is_front ? 6 : -6) * carrier_size
		var/in_front_of_sprite = is_front ? depth <= 0 : depth > 0
		pose_layer = carrier.layer + (in_front_of_sprite ? 0.04 : -0.04)
		apply_pose_transform(1, 0)
	offset_x = round(offset_x, 1)
	offset_y = round(offset_y, 1)
	var/list/previous = passenger.mob_offsets["carry_sling"]
	if(!previous || previous["x"] != offset_x || previous["y"] != offset_y)
		passenger.set_mob_offsets("carry_sling", offset_x, offset_y)
	if(passenger.dir != pose_dir)
		passenger.setDir(pose_dir)
	if(passenger.layer != pose_layer)
		passenger.layer = pose_layer
	if(is_front)
		carrier.sling_rack.update_front_vision(facing)

/datum/carry_sling_link/proc/restore_pose()
	if(QDELETED(passenger) || isnull(original_pose_layer))
		return
	apply_pose_transform(1, 0)
	passenger.reset_offsets("carry_sling")
	if(passenger.lying)
		passenger.layer = LYING_MOB_LAYER
	else
		passenger.layer = original_pose_layer == LYING_MOB_LAYER ? initial(passenger.layer) : original_pose_layer
	if(passenger.dir != original_pose_dir)
		passenger.setDir(original_pose_dir)
	original_pose_layer = null
