// 原生 combat 只会调暗地面，改用不透明的 combat_v 遮住前方场景。
// 独立全屏层不受战斗模式和后方视锥显隐影响，摄像机平面仍能让携带者看到自己。
/atom/movable/screen/fullscreen/carry_sling_front
	icon = 'icons/mob/vision_cone.dmi'
	icon_state = "combat_v"
	color = COLOR_BLACK
	layer = HUD_LAYER
	plane = CAMERA_STATIC_PLANE

// 原生视野平面的反向 alpha 遮罩负责实际裁去前方人物。
/atom/movable/screen/fullscreen/carry_sling_front/blocker
	color = null
	plane = FIELD_OF_VISION_BLOCKER_PLANE

/datum/carry_sling_link/proc/blocks_front_vision()
	if(passenger.mob_size != carrier.mob_size)
		return passenger.mob_size > carrier.mob_size
	// DNA 身高、娇小及巨化等缩放都已计入 transform。用行列式比较面积，
	// 排除方向、平移和束带姿势的缩放，并容忍等大角色旋转后的浮点误差。
	var/matrix/carrier_matrix = carrier.transform
	var/matrix/passenger_matrix = passenger.transform
	var/carrier_area = abs(carrier_matrix.a * carrier_matrix.e - carrier_matrix.b * carrier_matrix.d)
	var/passenger_area = abs(passenger_matrix.a * passenger_matrix.e - passenger_matrix.b * passenger_matrix.d)
	return passenger_area > carrier_area * pose_scale * pose_scale + 0.0001

/datum/component/riding/human/carry_sling/proc/on_sling_sight()
	SIGNAL_HANDLER
	update_front_vision()

/datum/component/riding/human/carry_sling/proc/update_front_vision(facing)
	var/mob/living/carbon/human/wearer = parent
	var/datum/carry_sling_link/front = get_link(SLING_FRONT)
	if(!front?.is_current() || wearer.client?.eye != wearer || !front.blocks_front_vision())
		clear_front_vision()
		return
	var/atom/movable/screen/fullscreen/shade = wearer.screens["carry_sling_front"]
	var/atom/movable/screen/fullscreen/blocker = wearer.screens["carry_sling_blocker"]
	if(!shade || !blocker)
		shade = wearer.overlay_fullscreen("carry_sling_front", /atom/movable/screen/fullscreen/carry_sling_front)
		blocker = wearer.overlay_fullscreen("carry_sling_blocker", /atom/movable/screen/fullscreen/carry_sling_front/blocker)
		wearer.update_vision_cone()
		to_chat(wearer, span_warning("[front.passenger]挡住了我的前方视野！"))
	// 原生视锥遮挡身后，反转朝向即可仅遮挡正前方。
	var/reversed = turn(facing || wearer.dir, 180)
	shade.dir = reversed
	blocker.dir = reversed

/datum/component/riding/human/carry_sling/proc/clear_front_vision()
	var/mob/living/carbon/human/wearer = parent
	if(!wearer?.screens || (!wearer.screens["carry_sling_front"] && !wearer.screens["carry_sling_blocker"]))
		return
	wearer.clear_fullscreen("carry_sling_front", FALSE)
	wearer.clear_fullscreen("carry_sling_blocker", FALSE)
	if(!QDELETED(wearer))
		wearer.update_vision_cone()

// 和原生后方视锥共用 InCone 判定，鼠标悬停、格挡等也无法看见前方人物。
/mob/living/carbon/human/can_see_cone(mob/L)
	if(sling_rack && screens["carry_sling_blocker"] && isliving(L) && L.InCone(src, dir))
		return FALSE
	return ..()

/mob/living/carbon/human/update_cone()
	. = ..()
	// 原生视锥隐藏时父过程跳过了自身重绘，仍须让携带者看清自己。
	if(sling_rack && screens["carry_sling_blocker"] && hud_used?.fov && hud_used.fov.alpha == 0)
		add_cone_override(src, PIXEL_SCALE)

// 原生重绘会让被拖拽者穿透遮罩，仅阻止对正前方目标的重绘。
/mob/living/carbon/human/add_cone_override(atom/movable/target, extra_flags = NONE)
	if(sling_rack && screens["carry_sling_blocker"] && target != src && target.InCone(src, dir))
		return
	return ..()
