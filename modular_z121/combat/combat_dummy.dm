#define Z121_DUMMY_LORE "一具由钢铁与木材制成、以灵辉驱动的战斗人偶。它能够模仿不同战士的作战方式，并在战斗结束后评价你的表现。"
#define Z121_DUMMY_TYPE "本产品为近战 1V1 特化型战斗人偶。"
#define Z121_DUMMY_STYLE "人偶不使用摔跤。两种模式均禁止挑战者对人偶使用攻击性摔跤。违规立即中止，不计胜负和评分。结算后若生命高于一半，雷罚会将其降至约一半。"
#define Z121_DUMMY_NOTE "「两个浑身是汗的壮汉抱在一起满地打滚，究竟有什么值得欣赏的？」——创造者留下的批注"
#define Z121_DUMMY_DISMANTLE "此人偶由灵辉维系，无法通过寻常手段破坏。它不会阻挡通行，任何人都可以通过操作面板将其拆除，并取回制造材料。"

/datum/crafting_recipe/roguetown/structure/z121_combat_dummy
	name = "战斗人偶"
	result = /obj/structure/z121_combat_dummy
	reqs = list(/obj/item/reagent_containers/lux = 1, /obj/item/ingot/steel = 2, /obj/item/grown/log/tree/small = 1)
	subtype_reqs = FALSE
	skillcraft = /datum/skill/craft/engineering
	craftdiff = 2

/datum/crafting_recipe/roguetown/structure/z121_combat_dummy/New()
	..()
	// 让原生制作流程保留投入的物品，灵辉的内容和品质随原物一起保存。
	parts = reqs.Copy()

/datum/crafting_recipe/roguetown/structure/z121_combat_dummy/TurfCheck(mob/user, turf/T)
	// 人偶不再阻挡通行，仍须防止多座人偶重叠在同一格。
	return ..() && !(locate(/obj/structure/z121_combat_dummy) in T)

// 仅建筑占用状态共享。配置、弹窗锁和最近一场复盘随连接保存。
/client/var/datum/z121_dummy_settings/z121_dummy_settings

/datum/z121_dummy_settings
	var/datum/z121_practice_config/combat_dummy/config
	var/datum/z121_practice_config/combat_dummy/regular_config
	var/datum/z121_practice_config/combat_dummy/mirror/mirror_config
	var/datum/weakref/mirror_owner
	var/datum/z121_practice_round/combat_dummy/current
	var/difficulty = "normal"
	var/lethal = FALSE
	var/prompting = FALSE
	var/notice
	var/list/recap

/datum/z121_dummy_settings/New()
	..()
	regular_config = new()
	config = regular_config

/datum/z121_dummy_settings/Destroy()
	current?.finish("挑战者已断线。")
	current = null
	config = null
	QDEL_NULL(regular_config)
	QDEL_NULL(mirror_config)
	mirror_owner = null
	recap = null
	return ..()

/obj/structure/z121_combat_dummy
	name = "战斗人偶"
	desc = Z121_DUMMY_LORE + "<br><b>" + Z121_DUMMY_TYPE + "</b><br>" + Z121_DUMMY_STYLE + "<br><i>" + Z121_DUMMY_NOTE + "</i><br>" + Z121_DUMMY_DISMANTLE
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "p_dummy"
	anchored = TRUE
	density = FALSE
	move_resist = INFINITY
	obj_flags = NONE
	flags_1 = NODECONSTRUCT_1 | PREVENT_CONTENTS_EXPLOSION_1
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	light_outer_range = 2
	light_power = 0.6
	light_color = "#9edfff"
	var/const/preparation_seconds = 6
	var/datum/z121_practice_round/combat_dummy/current
	var/list/materials
	var/dismantling = FALSE

/obj/structure/z121_combat_dummy/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_PREQDELETED, PROC_REF(protect_station))

// 有些玩家操作会跳过耐久和 deconstruct 直接请求删除。保留强制删除、管理操作及系统清理。
/obj/structure/z121_combat_dummy/proc/protect_station(datum/source, force)
	SIGNAL_HANDLER
	if(!force && !dismantling && isturf(loc) && !QDELETED(loc) && isliving(usr) && usr.client && !usr.client.holder)
		return TRUE

/obj/structure/z121_combat_dummy/can_be_pulled(user, grab_state, force)
	return FALSE

/obj/structure/z121_combat_dummy/CheckParts(list/parts_list, datum/crafting_recipe/R)
	if(materials || !istype(R, /datum/crafting_recipe/roguetown/structure/z121_combat_dummy))
		return
	// 手推车只在物品删除时自动销账，原生 CheckParts 移走原物前须先更新车内清单和载重。
	for(var/obj/item/item in parts_list)
		if(istype(item.loc, /obj/structure/handcart))
			var/obj/structure/handcart/cart = item.loc
			cart.remove_from(item)
	..()
	materials = list()
	for(var/obj/item/item in parts_list)
		if(!QDELETED(item) && item.loc == src && R.parts[item.type])
			materials |= item
	RegisterSignal(src, COMSIG_ATOM_CANREACH, PROC_REF(block_material_access))

// 原料留在建筑内部，旧的物品引用不能继续通过人偶与玩家相邻来取用。
/obj/structure/z121_combat_dummy/proc/block_material_access()
	SIGNAL_HANDLER
	return COMPONENT_BLOCK_REACH

// 部分天气、机械会直接调用 deconstruct，绕过耐久和 NODECONSTRUCT_1。
// 只有面板拆除才会取出原料。
/obj/structure/z121_combat_dummy/deconstruct(disassembled = TRUE)
	return FALSE

/obj/structure/z121_combat_dummy/proc/stored_materials()
	var/list/stored = list()
	for(var/obj/item/item in materials)
		if(!QDELETED(item) && item.loc == src)
			stored += item
	return stored

/obj/structure/z121_combat_dummy/proc/dismantle(mob/living/carbon/human/user)
	if(current || !available_to(user))
		return
	// 先锁定并关闭所有观察者的面板，避免连点、并发拆除或确认中的挑战抢占建筑。
	dismantling = TRUE
	var/turf/spot = loc
	SStgui.close_uis(src)
	var/list/returned = stored_materials()
	materials = null
	for(var/obj/item/item as anything in returned)
		item.forceMove(spot)
	var/result = length(returned) ? "[length(returned)] 件制造材料已留在原地。" : "人偶中没有可取回的材料。"
	user.visible_message(span_notice("[user]拆除了战斗人偶。"), span_notice("我拆除了战斗人偶。[result]"))
	user.log_message("拆除了战斗人偶，返还 [length(returned)] 件原料。", LOG_GAME)
	qdel(src)

/obj/structure/z121_combat_dummy/Destroy()
	current?.finish("战斗人偶已被摧毁。")
	current = null
	if(!dismantling)
		SStgui.close_uis(src)
	materials = null
	return ..()

/obj/structure/z121_combat_dummy/proc/available_to(mob/living/carbon/human/user)
	return !QDELETED(src) && !dismantling && !obj_broken && anchored && isturf(loc) && ishuman(user) && user.client?.mob == user && z121_practice_target(user) && user.z == z && user.Adjacent(src) && can_interact(user)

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
	var/datum/z121_dummy_settings/settings = user.client.z121_dummy_settings
	if(settings.mirror_config && settings.mirror_owner?.resolve() != user)
		settings.clear_mirror()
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
	data["difficulties"] = z121_dummy_difficulties()
	return data

/obj/structure/z121_combat_dummy/ui_data(mob/user)
	var/datum/z121_dummy_settings/settings = user.client?.z121_dummy_settings
	if(!available_to(user) || QDELETED(settings))
		return list()
	var/list/data = settings.config.panel_data()
	data["hasMirror"] = !!settings.mirror_config
	data["difficulty"] = settings.difficulty
	data["lethal"] = settings.lethal
	data["busy"] = !!current || !!settings.current || settings.prompting
	data["materialCount"] = length(stored_materials())
	data["notice"] = current ? "这座人偶正在对练，请稍后再试。" : settings.notice
	data["recap"] = settings.recap
	return data

/obj/structure/z121_combat_dummy/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || QDELETED(ui) || ui.closing || ui.src_object != src || ui.user != usr || ui.status != UI_INTERACTIVE || !available_to(usr))
		return FALSE
	var/datum/z121_dummy_settings/settings = usr.client.z121_dummy_settings
	if(QDELETED(settings) || settings.prompting || settings.current || current)
		return FALSE
	settings.notice = null
	switch(action)
		if("mirror", "recopy")
			settings.notice = settings.select_mirror(usr, action == "recopy")
		if("preset", "tier")
			if(!islist(params) || !istext(params["id"]))
				return FALSE
			return select_style(usr, settings, ui, action, params["id"])
		if("dismantle")
			dismantle(usr)
			return FALSE
		if("start")
			settings.prompting = TRUE
			try
				challenge(usr, settings, ui)
			catch(var/exception/error)
				log_runtime("战斗人偶确认挑战失败：[error]")
				if(!QDELETED(settings))
					settings.notice = "无法确认挑战，原配置已保留，请重新打开人偶面板。"
					if(usr?.client?.z121_dummy_settings == settings)
						to_chat(usr, span_warning(settings.notice))
			if(!QDELETED(settings))
				settings.prompting = FALSE
		if("difficulty")
			if(!islist(params) || !istext(params["id"]) || !(params["id"] in z121_dummy_difficulties()))
				return FALSE
			settings.difficulty = params["id"]
		if("mode")
			if(!islist(params) || !z121_role_integer(params["lethal"], 0, 1))
				return FALSE
			settings.lethal = params["lethal"]
		else
			settings.notice = settings.config.edit(action, params)
	return TRUE

/obj/structure/z121_combat_dummy/proc/select_style(mob/living/carbon/human/user, datum/z121_dummy_settings/settings, datum/tgui/ui, action, id)
	var/datum/z121_practice_config/combat_dummy/regular = settings.regular_config
	if(action == "tier" && settings.config != regular)
		return FALSE
	var/new_style = action == "preset" ? id : regular.preset
	var/new_tier = action == "tier" ? id : regular.tier
	var/list/styles = z121_dummy_styles()
	var/list/tiers = z121_dummy_tiers()
	if(!(new_style in styles) || !(new_tier in tiers))
		return FALSE
	// 从镜像返回上次的流派时，继续使用修改过的同一份配置。
	if(new_style == regular.preset && new_tier == regular.tier)
		settings.config = regular
		return TRUE
	if(regular.is_customized())
		var/message = "切换到[tiers[new_tier]["name"]] · [styles[new_style]["name"]]将覆盖你对[regular.tier_name()] · [regular.preset_name()]的手动调整。镜像、AI 难度和对练模式不受影响。"
		settings.prompting = TRUE
		var/confirmed = z121_confirm_practice(user, "覆盖流派配置", message, "覆盖并切换")
		if(QDELETED(settings))
			return FALSE
		settings.prompting = FALSE
		if(!confirmed)
			return TRUE
		if(QDELETED(ui) || ui.closing || ui.user != user || ui.src_object != src || ui.status != UI_INTERACTIVE || !available_to(user))
			return FALSE
		if(current || settings.current || user.client.z121_dummy_settings != settings || QDELETED(regular) || settings.regular_config != regular)
			return FALSE
	settings.notice = regular.load_preset(new_style, new_tier)
	if(!settings.notice)
		settings.config = regular
	return TRUE

/obj/structure/z121_combat_dummy/proc/challenge(mob/living/carbon/human/user, datum/z121_dummy_settings/settings, datum/tgui/ui)
	var/datum/z121_practice_config/combat_dummy/selection = settings.config
	var/error = selection.validate_config()
	if(error)
		settings.notice = error
		return
	var/difficulty = settings.difficulty
	var/list/levels = z121_dummy_difficulties()
	if(!istext(difficulty) || !(difficulty in levels))
		settings.notice = "请重新选择 AI 作战难度。"
		return
	var/opponent = "战斗人偶（[selection.opponent_label(levels[difficulty]["name"])]）"
	var/lethal = settings.lethal
	var/mode = lethal ? "真实厮杀" : "安全对练 · 战后恢复伤势"
	var/message = "对手为[opponent]。确认后进入战斗模式，对手会出现在建筑旁，[preparation_seconds] 秒后开战。开战时请留在人偶视野内，开战后同层不限距离。\n\n"
	if(lethal)
		message += "即使你昏迷、入睡或濒死，人偶仍会继续攻击，可能导致残疾或死亡。装备磨损、物资消耗和伤势在战后不会恢复。\n人偶重伤失能或连续昏迷超过 16 秒时，你获胜。关闭战斗模式无法叫停，换层判为弃战。"
	else
		message += "攻击正常结算，可能造成断肢和死亡。战后仅恢复本场人偶造成的伤势，包括尝试接回原肢体和器官、复活因对练死亡的挑战者。身体被毁或原部件丢失可能无法恢复。\n"
		message += "旧伤、耐力和精力消耗、装备磨损及物资消耗均保留。\n"
		message += "关闭战斗模式可叫停，换层会中止。外来攻击和环境伤害不会中止对练。外伤保留，因外伤死亡不会复活。"
	message += "\n对练期间不获得战斗或运动技能经验。"
	if(!z121_confirm_practice(user, mode, message))
		return
	if(!can_start(user, settings, ui, difficulty, selection, lethal))
		return
	if(lethal)
		if(!z121_confirm_practice(user, "最后确认", "对手为[opponent]。你昏迷、入睡或濒死后，人偶仍会攻击你，可能致死。关闭战斗模式无法叫停，换层判弃战。确定接受？", "接受厮杀"))
			return
		if(!can_start(user, settings, ui, difficulty, selection, lethal))
			return
	// 两个玩家可以同时配置。弹窗返回后才独占建筑和挑战者，中间不让出执行权。
	var/datum/z121_practice_round/combat_dummy/duel = new(null, user)
	current = duel
	settings.current = duel
	duel.station = src
	duel.settings = settings
	try
		ui.close()
		duel.start()
	catch(var/exception/problem)
		log_runtime("战斗人偶初始化失败：[problem]")
		duel.finish("人偶启动失败。")

/obj/structure/z121_combat_dummy/proc/can_start(mob/living/carbon/human/user, datum/z121_dummy_settings/settings, datum/tgui/ui, difficulty, datum/z121_practice_config/combat_dummy/selection, lethal)
	if(QDELETED(settings) || QDELETED(user) || user.client?.z121_dummy_settings != settings)
		return FALSE
	if(QDELETED(ui) || ui.closing || ui.user != user || ui.src_object != src || !available_to(user))
		settings.notice = "挑战确认已失效，请回到可用的人偶旁重新发起挑战。"
		to_chat(user, span_warning(settings.notice))
		return FALSE
	if(settings.lethal != lethal || settings.difficulty != difficulty || QDELETED(selection) || settings.config != selection || (selection == settings.mirror_config && settings.mirror_owner?.resolve() != user))
		settings.notice = "人偶配置已变更，请重新确认挑战。"
		return FALSE
	if(current || settings.current || (lethal && user.looks_dead()) || user.z121_combat_ai || user.buckled || user.surrendering || user.client.eye != user || user.remote_control || user.control_object)
		settings.notice = "人偶已被占用，或你现在不能亲自参战。"
		return FALSE
	return TRUE

#undef Z121_DUMMY_LORE
#undef Z121_DUMMY_TYPE
#undef Z121_DUMMY_STYLE
#undef Z121_DUMMY_NOTE
#undef Z121_DUMMY_DISMANTLE
