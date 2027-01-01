SUBSYSTEM_DEF(custom_bootstrap)
	name = "Custom Bootstrap"
	ss_flags = SS_NO_FIRE
	dependencies = list(/datum/controller/subsystem/mapping, /datum/controller/subsystem/job, /datum/controller/subsystem/role_class_handler, /datum/controller/subsystem/skills)

/proc/get_custom_admin_verbs()
	return list(
		/client/proc/adminspell,
		/client/proc/removeadminspell,
		/client/proc/bless,
		/client/proc/grandcaster,
		/client/proc/z121_awaken_stand,
		/client/proc/god,
		/client/proc/z121_integrated_commands,
		/client/proc/z121_ai_fight,
		/client/proc/z121_ai_fight_recap,
		/client/proc/z121_ai_enlighten,
		/client/proc/z121_dummy_records,
		/client/proc/z121_antagonist_panel,
		/client/proc/z121_manage_job_whitelist,
		/client/proc/cleanup_world,	// 在此登记后，管理员才能获得世界清理指令。
	)

/datum/controller/subsystem/custom_bootstrap/Initialize()
	GLOB.z121_job_whitelist.initialize()
	z121_exclude_forged_weapons_from_covenant()
	cache_teleport_stone_spawns()
	RegisterSignal(SSdcs, COMSIG_GLOB_PLAYER_LOGIN, PROC_REF(world_cleanup_on_player_login))
	for(var/mob/living/body in GLOB.player_list)
		body.world_cleanup_had_player = TRUE
	register_z121_ethos()
	// 接入角色的 OOC 提示存档、登录与检视信号。
	register_z121_ooc_examine()
	// 玩家切换战斗模式时的音效与头顶浮字提示。
	register_z121_combat_readiness()
	GLOB.dream_omens_handler.register_death_omens()
	// 将美德和缩小术共用的娇小特性加入玩家自检列表。
	register_z121_petite_trait()
	GLOB.z121_stat_limits.register()
	GLOB.time_warden_traits.register()
	register_chronomancy_advclasses()
	register_z121_metamagic()
	var/datum/quirk/z121_casting_circle/casting_circle = GLOB.quirks[/datum/quirk/z121_casting_circle]
	casting_circle.register_trait()
	var/datum/quirk/z121_red_eyes/red_eyes = GLOB.quirks[/datum/quirk/z121_red_eyes]
	red_eyes.register_trait()
	var/datum/quirk/z121_jekyll_hyde/jekyll_hyde = GLOB.quirks[/datum/quirk/z121_jekyll_hyde]
	jekyll_hyde.register_trait()
	register_z121_fortress()
	if(GLOB.custom_learnable_spells?.len)
		GLOB.utility_spells |= GLOB.custom_learnable_spells

	// 登记自定义恶习"洁癖"到可选恶习列表（GLOB.character_flaws）。
	// 为什么放在这里：custom_bootstrap 是本项目统一的启动钩子，其 Initialize 执行时机
	//   晚于全局列表（GLOBAL_LIST_INIT）的初始化，此刻追加可选恶习是安全的；
	//   登记逻辑本身定义在 modular_z121/vices/neat_freak.dm 内，这里只做一次调用。
	register_neat_freak_vice()

	// 登记自定义恶习"病娇"到可选恶习列表（GLOB.character_flaws）。
	// 为什么放在这里：与上面的"洁癖"登记同理——custom_bootstrap 的 Initialize 执行时机
	//   晚于全局列表（GLOBAL_LIST_INIT）的初始化，此刻向"可选恶习列表"追加是安全的；
	//   登记逻辑本身定义在 modular_z121/vices/yandere.dm 内，这里只做一次调用。
	register_yandere_vice()

	// 登记自定义恶习"脸盲症"到可选恶习列表（GLOB.character_flaws）。
	// 为什么放在这里：与上面的"洁癖""病娇"登记同理——custom_bootstrap 的 Initialize 执行时机
	//   晚于全局列表（GLOBAL_LIST_INIT）的初始化，此刻向"可选恶习列表"追加是安全的；
	//   登记逻辑本身定义在 modular_z121/vices/facial_blindness.dm 内，这里只做一次调用。
	register_facial_blindness_vice()
	register_grayscale_vice()
	// 登记超级受虐狂的正式特性，使创角授予的效果在游戏内特性列表中可见。
	register_z121_super_masochist_trait()
	register_z121_sleep_talk()
	register_z121_arcane_gun_expert()
	register_z121_magic_bow_host()
	register_z121_cuisine_trait()

	// 登记自定义恶习"涨奶"到可选恶习列表（GLOB.character_flaws）。
	// 为什么放在这里：与上面的"洁癖""病娇""脸盲症"登记同理——custom_bootstrap 的 Initialize
	//   执行时机晚于全局列表（GLOBAL_LIST_INIT）的初始化，此刻向"可选恶习列表"追加是安全的；
	//   登记逻辑本身定义在 modular_z121/vices/engorged_breasts.dm 内，这里只做一次调用。
	register_engorged_breasts_vice()

	// 登记自定义美德"生命潜能"的特性到玩家可见的特性表（GLOB.roguetraits）。
	// 为什么放在这里：与上面同理——此刻核心表 roguetraits 已由 GLOBAL_LIST_INIT 完成
	//   初始化，向其追加一个键值对，玩家点开特性自检面板时即可看到"生命潜能"及其说明。
	//   登记逻辑定义在 modular_z121/virtues/life_potential.dm 内（那里才有对应的特性宏），
	//   这里只按 proc 名做一次调用，遵守宏的 #include 可见性规则。
	register_life_potential_trait()

	// 登记自定义美德"远古造物"的【亘古长存】特性到玩家可见的特性表（GLOB.roguetraits）。
	// 为什么放在这里：与上面同理——此刻核心表 roguetraits 已由 GLOBAL_LIST_INIT 完成初始化，
	//   向其追加一个键值对，玩家点开特性自检面板时即可看到"亘古长存"及其说明。
	//   登记逻辑定义在 modular_z121/virtues/ancient_creation.dm 内（那里才有对应的特性宏），
	//   这里只按 proc 名做一次调用，遵守宏的 #include 可见性规则。
	register_ancient_existence_trait()

	// 登记自定义美德"魅魔血脉"的【魅魔血脉 / 魅魔女王】特性到玩家可见的特性表（GLOB.roguetraits）。
	// 为什么放在这里：与上面同理——此刻核心表 roguetraits 已由 GLOBAL_LIST_INIT 完成初始化，
	//   向其追加键值对后，玩家点开特性自检面板即可看到这两项特性及其说明，满足"该特性应能被
	//   玩家在游戏内察觉"的需求。登记逻辑定义在 modular_z121/virtues/succubus_bloodline.dm 内
	//   （那里才有对应的 TRAIT_SUCCUBUS_* 宏），这里只按 proc 名做一次调用，遵守宏的 #include 可见性规则。
	// Register the succubus bloodline virtue's "Succubus Bloodline / Succubus Queen" traits into the
	// player-visible GLOB.roguetraits, same rationale as the registrations above.
	register_succubus_bloodline_trait()

	// 登记自定义美德"天才"的【天才】特性到玩家可见的特性表（GLOB.roguetraits）。
	// 为什么放在这里：与上面同理——此刻核心表 roguetraits 已由 GLOBAL_LIST_INIT 完成初始化，
	//   向其追加键值对后，年轻角色点开特性自检面板即可看到【天才】及其说明，满足"该特性
	//   应能被玩家在游戏内看到"的需求。登记逻辑定义在 modular_z121/virtues/genius.dm 内
	//   （那里才有对应的 TRAIT_GENIUS 宏），这里只按 proc 名做一次调用，遵守宏的 #include 可见性规则。
	// Register the Genius virtue's "Genius" trait into the player-visible GLOB.roguetraits,
	// same rationale as the registrations above.
	register_genius_trait()

	// 登记自定义美德"畸变变种"的【畸变变种】特性到玩家可见的特性表（GLOB.roguetraits）。
	// 为什么放在这里：与上面同理——此刻核心表 roguetraits 已由 GLOBAL_LIST_INIT 完成初始化，
	//   向其追加键值对后，血肉之躯角色点开特性自检面板即可看到【畸变变种】及其说明，满足"该特性
	//   应能被玩家在游戏内看到"的需求。登记逻辑定义在 modular_z121/virtues/distortion_variant.dm 内
	//   （那里才有对应的 TRAIT_DISTORTION_VARIANT 宏），这里只按 proc 名做一次调用，遵守宏的
	//   #include 可见性规则。
	// Register the Distortion Variant virtue's trait into the player-visible GLOB.roguetraits,
	// same rationale as the registrations above.
	register_distortion_variant_trait()

	// 登记自定义特性【温暖力场】到玩家可见的特性表（GLOB.roguetraits），同上理由：此刻核心表已初始化，
	//   追加后 Sonic121 点开特性自检面板即可看到【温暖力场】及其说明。登记逻辑定义在
	//   modular_z121/account_perks/warm_power_field.dm 内（那里才有 TRAIT_WARM_POWER_FIELD 宏），
	//   这里只按 proc 名做一次调用，遵守宏的 #include 可见性规则。
	// Register the custom "Warm Power Field" trait into the player-visible GLOB.roguetraits.
	register_warm_power_field_trait()

	// 修复"暗影裔无法选择任何职业"的 Bug：把暗影裔注入所有已允许【野民/anthromorph】的
	//   职业(/datum/job)与进阶职业(/datum/advclass)的 allowed_races 列表。
	// 启动子系统依赖 SSjob 和 SSrole_class_handler，
	//   此刻两套职业实例均已就绪，可安全遍历改写；登记逻辑定义在 modular_z121/jobs/shadekin_job_access.dm。
	// Fix the "Shadekin can't pick any profession" bug: inject Shadekin into the allowed_races of every
	// job/advclass that already allows Wild-Kin (anthromorph). Both job subsystems initialize first.
	grant_shadekin_job_access()

	// 注：暗影裔的"装备准入"修复已改为在 /datum/species/shadekin/can_equip() 内就地放行
	//   （见 modular_z121/species/shadekin_equipment_access.dm），无需在此做启动期注入。
	// Note: the Shadekin equipment-access fix now lives in /datum/species/shadekin/can_equip()
	// (see modular_z121/species/shadekin_equipment_access.dm); no startup-time injection needed here.

	var/list/custom_admin_verbs = get_custom_admin_verbs()
	var/list/spawn_verbs = list(/client/proc/z121_monster_nest_panel, /client/proc/z121_spawn_reagent)
	GLOB.admin_verbs_spawn |= spawn_verbs
	GLOB.admin_verbs_hideable |= spawn_verbs
	if(islist(GLOB.admin_verbs_admin))
		GLOB.admin_verbs_admin |= custom_admin_verbs
	if(islist(GLOB.admin_verbs_hideable))
		GLOB.admin_verbs_hideable |= custom_admin_verbs

	for(var/client/admin_client in GLOB.admins)
		if(!admin_client?.holder)
			continue
		admin_client.remove_admin_verbs()
		admin_client.add_admin_verbs()
	return SS_INIT_SUCCESS
