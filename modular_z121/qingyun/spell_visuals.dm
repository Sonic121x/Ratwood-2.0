// 随身法光只挂在 vis_contents，不进入背包。短动画自行消失，循环动画由所属法诀或状态释放。
/obj/effect/qingyun_spell
	icon = 'modular_z121/qingyun/spell_effects.dmi'
	plane = GAME_PLANE_UPPER
	layer = ABOVE_ALL_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = NONE

/obj/effect/qingyun_spell/Initialize(mapload, mob/body, visual_state, lifetime)
	. = ..()
	if(QDELETED(body))
		return INITIALIZE_HINT_QDEL
	icon_state = visual_state
	body.vis_contents += src
	if(lifetime)
		QDEL_IN(src, lifetime)

// 风圈以施法者所在格为中心，尾迹按实际位移逐格定向。
/obj/effect/temp_visual/qingyun_repel
	icon = 'modular_z121/qingyun/spell_waves.dmi'
	icon_state = "repel"
	pixel_x = -32
	pixel_y = -32
	randomdir = FALSE
	duration = 0.5 SECONDS

/obj/effect/temp_visual/dir_setting/qingyun_repel_trail
	icon = 'modular_z121/qingyun/spell_effects.dmi'
	icon_state = "repel_trail"
	duration = 0.4 SECONDS

// 沿用原预警的显示层、时限与 AI 识别。雷柱的 32×96 画布从命中格向上延伸。
/obj/effect/temp_visual/telegraph/thunderstrike/qingyun
	icon = 'modular_z121/qingyun/spell_effects.dmi'
	icon_state = "thunder_warning"

/obj/effect/temp_visual/thunderstrike_actual/qingyun
	icon = 'modular_z121/qingyun/spell_bolt.dmi'
	icon_state = "thunder"
	randomdir = FALSE
	duration = 0.6 SECONDS

/obj/effect/temp_visual/qingyun_thunder_arc
	icon = 'modular_z121/qingyun/spell_effects.dmi'
	icon_state = "thunder_arc"
	randomdir = FALSE
	duration = 0.5 SECONDS
