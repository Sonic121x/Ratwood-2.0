#define Z121_DUMMY_LORE "一具由钢铁与木材制成、以灵辉驱动的战斗人偶。它能够模仿不同战士的作战方式，并在战斗结束后评价你的表现。"
#define Z121_DUMMY_TYPE "本产品为近战 1V1 特化型战斗人偶。"
#define Z121_DUMMY_STYLE "由于其创造者认为摔跤毫无美感，因此并未赋予它这方面的作战能力。"
#define Z121_DUMMY_NOTE "「两个浑身是汗的壮汉抱在一起满地打滚，究竟有什么值得欣赏的？」——创造者留下的批注"

/datum/crafting_recipe/roguetown/structure/z121_combat_dummy
	name = "战斗人偶"
	result = /obj/structure/z121_combat_dummy
	reqs = list(/obj/item/reagent_containers/lux = 1, /obj/item/ingot/steel = 2, /obj/item/grown/log/tree/small = 1)
	subtype_reqs = FALSE
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2

// 仅建筑占用状态共享。配置、弹窗锁和最近一场复盘随连接保存。
/client/var/datum/z121_dummy_settings/z121_dummy_settings

/datum/z121_dummy_settings
	var/datum/z121_practice_config/combat_dummy/config
	var/datum/z121_practice_round/combat_dummy/current
	var/lethal = FALSE
	var/prompting = FALSE
	var/notice
	var/list/recap

/datum/z121_dummy_settings/New()
	..()
	config = new()

/datum/z121_dummy_settings/Destroy()
	current?.finish("挑战者已断线。")
	current = null
	QDEL_NULL(config)
	recap = null
	return ..()

/obj/structure/z121_combat_dummy
	name = "战斗人偶"
	desc = Z121_DUMMY_LORE + "<br><b>" + Z121_DUMMY_TYPE + "</b><br>" + Z121_DUMMY_STYLE + "<br><i>" + Z121_DUMMY_NOTE + "</i>"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "p_dummy"
	anchored = TRUE
	density = TRUE
	light_outer_range = 2
	light_power = 0.6
	light_color = "#9edfff"
	var/const/preparation_seconds = 6
	var/datum/z121_practice_round/combat_dummy/current

/obj/structure/z121_combat_dummy/Destroy()
	current?.finish("战斗人偶已被摧毁。")
	current = null
	SStgui.close_uis(src)
	return ..()

/obj/structure/z121_combat_dummy/proc/available_to(mob/living/carbon/human/user)
	return !QDELETED(src) && !obj_broken && anchored && isturf(loc) && ishuman(user) && user.client?.mob == user && z121_practice_target(user) && user.Adjacent(src) && can_interact(user)

/obj/structure/z121_combat_dummy/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/z121_combat_dummy/ui_status(mob/user, datum/ui_state/state)
	if(!available_to(user))
		return UI_CLOSE
	return ..()

/obj/structure/z121_combat_dummy/ui_interact(mob/user, datum/tgui/ui)
	if(!available_to(user))
		ui?.close()
		return
	if(QDELETED(user.client.z121_dummy_settings))
		user.client.z121_dummy_settings = new()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CombatDummy", "战斗人偶")
		ui.close_on_mob_transfer = TRUE
		ui.open()
	return TRUE

/obj/structure/z121_combat_dummy/ui_static_data(mob/user)
	var/datum/z121_dummy_settings/settings = user.client?.z121_dummy_settings
	if(!available_to(user) || QDELETED(settings))
		return list()
	var/list/data = settings.config.panel_static()
	data["intro"] = list(Z121_DUMMY_LORE, Z121_DUMMY_TYPE, Z121_DUMMY_STYLE, Z121_DUMMY_NOTE)
	data["preparationSeconds"] = preparation_seconds
	return data

/obj/structure/z121_combat_dummy/ui_data(mob/user)
	var/datum/z121_dummy_settings/settings = user.client?.z121_dummy_settings
	if(!available_to(user) || QDELETED(settings))
		return list()
	var/list/data = settings.config.panel_data()
	data["lethal"] = settings.lethal
	data["busy"] = !!current || !!settings.current || settings.prompting
	data["notice"] = current ? "这座人偶正在对练，请稍后再试。" : settings.notice
	data["recap"] = settings.recap
	return data

/obj/structure/z121_combat_dummy/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || !ui || ui.user != usr || ui.status != UI_INTERACTIVE || !available_to(usr))
		return FALSE
	var/datum/z121_dummy_settings/settings = usr.client.z121_dummy_settings
	if(QDELETED(settings) || settings.prompting || settings.current || current)
		return FALSE
	settings.notice = null
	switch(action)
		if("start")
			settings.prompting = TRUE
			challenge(usr, settings, ui)
			if(!QDELETED(settings))
				settings.prompting = FALSE
		if("mode")
			if(!islist(params) || !z121_role_integer(params["lethal"], 0, 1))
				return FALSE
			settings.lethal = params["lethal"]
		else
			settings.notice = settings.config.edit(action, params)
	return TRUE

/obj/structure/z121_combat_dummy/proc/challenge(mob/living/carbon/human/user, datum/z121_dummy_settings/settings, datum/tgui/ui)
	var/error = settings.config.validate_config()
	if(error)
		settings.notice = error
		return
	var/mode = settings.lethal ? "真实厮杀" : "安全对练"
	var/stop_rule = settings.lethal ? "关闭战斗模式不会停手，离开范围判为弃战。" : "关闭战斗模式可立即叫停。"
	var/message = "对手为[settings.config.preset_name()]。确认后进入战斗模式，对手会出现在建筑旁，[preparation_seconds] 秒后开战。\n\n双方会真实受伤、残疾甚至死亡，装备会磨损，结束后不恢复。请留在建筑周围 10 格内。[stop_rule]"
	if(!z121_confirm_practice(user, mode, message))
		return
	if(!can_start(user, settings, ui))
		return
	if(settings.lethal)
		if(!z121_confirm_practice(user, "最后确认", "人偶会一直战斗到一方失去战斗能力。关闭战斗模式无法叫停，确定接受？", "接受厮杀"))
			return
		if(!can_start(user, settings, ui))
			return
	// 两个玩家可以同时配置。弹窗返回后才独占建筑和挑战者，中间不让出执行权。
	var/datum/z121_practice_round/combat_dummy/duel = new(null, user)
	current = duel
	settings.current = duel
	ui.close()
	try
		duel.start(src, settings)
	catch(var/exception/problem)
		log_runtime("战斗人偶初始化失败：[problem]")
		duel.finish("人偶启动失败。")

/obj/structure/z121_combat_dummy/proc/can_start(mob/living/carbon/human/user, datum/z121_dummy_settings/settings, datum/tgui/ui)
	if(QDELETED(ui) || ui.user != user || !available_to(user) || user.client.z121_dummy_settings != settings || QDELETED(settings))
		return FALSE
	if(current || settings.current || user.z121_combat_ai || user.buckled || user.surrendering || user.client.eye != user || user.remote_control || user.control_object)
		settings.notice = "人偶已被占用，或你现在不能亲自参战。"
		return FALSE
	return TRUE

#undef Z121_DUMMY_LORE
#undef Z121_DUMMY_TYPE
#undef Z121_DUMMY_STYLE
#undef Z121_DUMMY_NOTE
