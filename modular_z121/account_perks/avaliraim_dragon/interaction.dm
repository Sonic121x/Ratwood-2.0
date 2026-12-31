/mob/living/carbon/human/species/wildshape/avaliraim_dragon
	var/tmp/dragon_beg_timer
	var/tmp/dragon_beg_ready = 0
	var/tmp/dragon_wag_ready = 0

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_sync_dragon_actions()
	var/list/commands = list(
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_flight,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_ascend,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_descend,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_rest,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_wag,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_beg,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_claw,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_breath,
		/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_leave_arms,
	)
	if(!z121_is_dragon_account())
		remove_verb(src, commands)
		z121_release_dragon()
		z121_stop_dragon_flight(TRUE)
		z121_reset_dragon_actions()
		return
	var/list/missing = list()
	for(var/command in commands)
		if(!(command in verbs))
			missing += command
	if(length(missing))
		add_verb(src, missing)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_can_act(allow_held = FALSE)
	if(usr != src || !z121_is_dragon_account() || !mind || mind.current != src || z121_dragon_changing || incapacitated())
		return FALSE
	if(dragon_held)
		if(!allow_held)
			to_chat(src, span_warning("我得先从怀里跳下去。"))
		return allow_held
	return isturf(loc) && !buckled && !z121_sling_blocks_ability(src)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_reset_dragon_actions()
	z121_stop_dragon_flight()
	dragon_wagging = FALSE
	z121_set_dragon_pose(lying ? "rest" : "idle")

// 只有撒娇需要定时恢复。移动沿用当前姿势，起飞、趴下和被抱起时立即取消撒娇。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_set_dragon_pose(pose)
	if(dragon_beg_timer)
		deltimer(dragon_beg_timer)
		dragon_beg_timer = null
	if(pose == "beg")
		dragon_beg_timer = addtimer(CALLBACK(src, PROC_REF(z121_finish_dragon_beg)), 1 SECONDS, TIMER_STOPPABLE)
	dragon_pose = pose
	z121_refresh_dragon()

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_finish_dragon_beg()
	dragon_beg_timer = null
	if(QDELETED(src) || z121_dragon_changing || dragon_held)
		return
	z121_set_dragon_pose(dragon_flying ? "fly" : (lying ? "rest" : "idle"))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/get_standard_pixel_y_offset(lying = 0)
	// 趴卧图本身已贴地，无需人形躺倒时的额外下移。
	return ..(FALSE)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/update_mobility()
	var/was_lying = !!lying
	. = ..()
	if(!mind || dragon_held || z121_dragon_changing || was_lying == !!lying)
		return
	if(lying)
		z121_set_dragon_pose("rest")
		z121_stop_dragon_flight(TRUE)
	else
		z121_set_dragon_pose("idle")

// 复用躺下和起身的行动限制，但不播放人形切换姿势时的音效。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/set_resting(rest, silent = TRUE)
	var/was_resting = resting
	. = ..(rest, TRUE)
	if(silent)
		return
	if(!was_resting && resting)
		visible_message(span_notice("[src]收起翅膀，把下巴搁在前爪上。"), span_notice("我收拢翅膀，舒舒服服地趴了下来。"))
	else if(was_resting && !resting)
		visible_message(span_notice("[src]撑起前爪，站了起来。"), span_notice("我伸了个懒腰，站了起来。"))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_rest()
	set name = "趴卧或起身"
	set category = "RoleUnique.化龙"
	set desc = "伏在前爪上休息，或重新站起。"
	if(!z121_dragon_can_act())
		return
	if(flying)
		to_chat(src, span_warning("先落地再趴下吧。"))
		return
	toggle_rest()

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_wag()
	set name = "摇尾巴"
	set category = "RoleUnique.化龙"
	set desc = "让尾巴持续摆动，再次使用停止。"
	if(!z121_dragon_can_act() || world.time < dragon_wag_ready)
		return
	dragon_wag_ready = world.time + 1 SECONDS
	dragon_wagging = !dragon_wagging
	z121_refresh_dragon()
	if(dragon_wagging)
		visible_message(span_notice("[src]欢快地摇起了尾巴。"), span_notice("我的尾巴欢快地晃了起来。"))
	else
		visible_message(span_notice("[src]的尾巴慢慢停了下来。"), span_notice("我停下了摆动的尾巴。"))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_beg()
	set name = "撒娇"
	set category = "RoleUnique.化龙"
	set desc = "抬起前爪，送上一颗小小的爱心。"
	if(!z121_dragon_can_act(TRUE) || world.time < dragon_beg_ready)
		return
	if(!dragon_held && (flying || lying))
		to_chat(src, span_warning("我得先站稳，才能抬起前爪。"))
		return
	dragon_beg_ready = world.time + 2.5 SECONDS
	if(dragon_held)
		visible_message(span_notice("[src]窝在怀里，亲昵地蹭了蹭。"), span_notice("我蜷起尾巴，往怀里蹭了蹭。"))
	else
		z121_set_dragon_pose("beg")
		visible_message(span_notice("[src]歪着头，抬起两只前爪撒起娇来。"), span_notice("我抬起前爪，眯了眯眼睛。"))
	new /obj/effect/temp_visual/heart(get_turf(src))
