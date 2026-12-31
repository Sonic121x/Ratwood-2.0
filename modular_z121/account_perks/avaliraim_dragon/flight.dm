/mob/living/carbon/human/species/wildshape/avaliraim_dragon
	var/tmp/dragon_flying = FALSE
	var/tmp/dragon_pass_flags = NONE

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_flight()
	set name = "起飞或降落"
	set category = "RoleUnique.化龙"
	set desc = "展开翅膀飞行，或收起翅膀降落。在空洞上降落会坠落。"
	if(!z121_dragon_can_act())
		return
	if(dragon_flying)
		visible_message(span_notice("[src]收拢双翼，缓缓落下。"), span_notice("我收拢翅膀，准备落地。"))
		z121_set_dragon_pose("idle")
		z121_stop_dragon_flight(TRUE)
		return
	if(resting)
		toggle_rest()
		if(!z121_dragon_can_act() || lying)
			return
	if(pulledby || ismob(pulling) || has_buckled_mobs() || IsImmobilized())
		to_chat(src, span_warning("我得先挣脱束缚、放开身边的人，才能起飞。"))
		return
	if(flying || (movement_type & (FLYING | FLOATING)))
		to_chat(src, span_warning("我已经浮在空中了。"))
		return
	dragon_flying = TRUE
	flying = TRUE
	dragon_pass_flags = (PASSTABLE | PASSMOB) & ~pass_flags
	pass_flags |= dragon_pass_flags
	setMovetype(movement_type | FLYING | FLOATING)
	ADD_TRAIT(src, TRAIT_SILENT_FOOTSTEPS, "z121_dragon_flight")
	set_mob_offsets("z121_dragon_flight", 0, 4)
	update_turf_movespeed(loc)
	z121_set_dragon_pose("fly")
	visible_message(span_notice("[src]拍打着小翅膀飞了起来。"), span_notice("我蹬地一跃，拍打翅膀飞了起来。"))

// 静态飞行图使用固定高度，避免原生 float() 延时结束时覆盖已落地的状态。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/float(on)
	if(dragon_flying)
		return
	return ..()

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_stop_dragon_flight(check_fall = FALSE)
	if(!dragon_flying)
		return
	dragon_flying = FALSE
	flying = FALSE
	pass_flags &= ~dragon_pass_flags
	dragon_pass_flags = NONE
	setMovetype(movement_type & ~(FLYING | FLOATING))
	REMOVE_TRAIT(src, TRAIT_SILENT_FOOTSTEPS, "z121_dragon_flight")
	reset_offsets("z121_dragon_flight")
	update_turf_movespeed(loc)
	if(check_fall && isturf(loc))
		var/turf/floor = loc
		floor.zFall(src)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_ascend()
	set name = "向上飞行"
	set category = "RoleUnique.化龙"
	set desc = "从开阔处飞到上一层。"
	z121_dragon_change_level(UP)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_descend()
	set name = "向下飞行"
	set category = "RoleUnique.化龙"
	set desc = "从开阔处飞到下一层。"
	z121_dragon_change_level(DOWN)

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_dragon_change_level(vertical_dir)
	if(!z121_dragon_can_act())
		return
	if(!dragon_flying || dragon_pose != "fly")
		to_chat(src, span_warning("我得先展翅飞稳。"))
		return
	var/turf/destination = get_step_multiz(src, vertical_dir)
	if(!canZMove(vertical_dir, destination))
		to_chat(src, span_warning("我现在没法朝那个方向飞。"))
		return
	if(!do_after(src, 3 SECONDS, needhand = FALSE, target = src, extra_checks = CALLBACK(src, PROC_REF(canZMove), vertical_dir, destination)))
		return
	if(z121_dragon_can_act() && dragon_flying && zMove(vertical_dir, TRUE))
		to_chat(src, span_notice("我向[vertical_dir == UP ? "上" : "下"]飞了一层。"))

// 原生飞行快捷键也调用此处。保留原版对层间通路、天花板和地面的检查。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/canZMove(dir, turf/target)
	if(!target || dragon_held || z121_dragon_changing || !isturf(loc))
		return FALSE
	if(dragon_flying)
		if(!z121_is_dragon_account() || mind?.current != src || dragon_pose != "fly" || z121_sling_blocks_ability(src, FALSE))
			return FALSE
		if(pulledby || ismob(pulling) || has_buckled_mobs() || buckled || IsImmobilized() || incapacitated())
			return FALSE
	return ..()
