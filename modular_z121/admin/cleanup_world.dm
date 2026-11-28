// =============================================================================
// 世界清理管理指令 —— "Clean up the world"
// 归类：-GameMaster-
// 行为：管理员触发后，先发布一条全服醒目公告，告知玩家 60 秒后将进行清扫，
//       请大家收好地上需要的物品；60 秒后删除整张地图地面上的下列杂物：
//       器官、武器、头颅、颅骨、肢体、屠宰材料、残骸，以及“非玩家”尸体。
// 设计要点（为什么这样写）：
//   * 用类型缓存(typecache)而非逐个 istype()，因为世界物品数量庞大，
//     O(1) 的关联数组查找能显著降低单次清理造成的卡顿。
//   * 倒计时通过 addtimer 异步排程，避免阻塞游戏主循环；管理员在确认前可取消。
//   * 尸体只删“从未被玩家控制过”的，绝不误删可复活/可返回的玩家躯体。
// 清理逻辑集中在本文件，由模块加载文件引入。
// =============================================================================

// 倒计时时长（单位：游戏刻 deciseconds）。做成宏，使“公告文案”与“定时器”共用
// 同一数值，避免两处各写一遍而产生不一致。60 SECONDS 经 time.dm 宏展开为 600。
#define WORLD_CLEANUP_DELAY (60 SECONDS)

/mob/living/var/world_cleanup_had_player = FALSE

/datum/controller/subsystem/custom_bootstrap/proc/world_cleanup_on_player_login(datum/source, mob/player)
	SIGNAL_HANDLER
	if(isliving(player))
		var/mob/living/body = player
		body.world_cleanup_had_player = TRUE

// -----------------------------------------------------------------------------
// 目标物品类型缓存
// 返回一个 type -> TRUE 的关联表，包含所有需要被清理的物品“基类及其子类”。
// 之所以独立成 proc：倒计时结束后的真正删除逻辑会再次调用它，集中维护一处即可。
// -----------------------------------------------------------------------------
/proc/world_cleanup_item_typecache()
	// typecacheof() 会把列表中每个基类连同其所有子类一并展开进缓存，
	// 因此“头颅”(/obj/item/bodypart/head) 已被“肢体”(/obj/item/bodypart) 覆盖，
	// “生肉/腐肉”同属 rogue/meat 基类（腐肉只改名不换类型）也一并覆盖。
	return typecacheof(list(
		/obj/item/organ,                                       // 器官（内脏、眼睛等）
		/obj/item/rogueweapon,
		/obj/item/gun/ballistic/revolver/grenadelauncher/bow,
		/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow,
		/obj/item/clothing,                                    // 衣服（含 /obj/item/clothing/armor 等子类）
		/obj/item/bodypart,                                    // 肢体（含 /obj/item/bodypart/head 头颅子类）
		/obj/item/skull,                                       // 颅骨（独立于肢体类型）
		/obj/item/natural/head,                                // 动物/怪物的屠宰头颅
		/obj/item/natural/bone,                                // 骨头
		/obj/item/natural/bundle,                              // 物品（如肉、腐肉、皮等）
		/obj/item/reagent_containers/food/snacks/rogue/meat,   // 肉（生肉 + 同类型的腐肉）
		/obj/item/natural/hide,                                // 兽皮（含已鞣制等子类）
		/obj/item/alch/sinew,                                  // 兽筋（炼金素材）
		/obj/item/alch/viscera,                                // 内脏（炼金素材）
		/obj/item/alch/bone,                                   // 骨料（炼金素材，区别于 natural/bone）
		/obj/item/natural/fur,                                 // 毛皮
		/obj/item/natural/feather,                             // 羽毛
		/obj/item/natural/rabbitsfoot,                         // 兔脚
		/obj/item/natural/silk,                                // 蛛丝
		/obj/item/alch/horn,                                   // 兽角
		/obj/item/roguegem/chitin,                             // 甲壳（仅此类，不扩展到所有宝石）
		/obj/item/reagent_containers/food/snacks/fat,           // 脂肪（独立于肉类类型）
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider, // 蜘蛛蜜
		/obj/item/reagent_containers/spidervenom_inert,         // 蛛毒
		/obj/item/reagent_containers/powder/ozium,              // 沼泽怪物的屠宰产物
		/obj/item/reagent_containers/powder/herozium,           // 沼泽怪物的屠宰产物
		/obj/item/natural/worms/leech,                         // 水蛭
		/obj/item/ash,                                         // 灰烬
		/obj/item/natural/stone,                               // 石块
		/obj/item/natural/dirtclod,                            // 土块（部分魔宠的屠宰产物）
	))

// -----------------------------------------------------------------------------
// “受保护承托物”类型缓存
// 这些结构代表玩家有意摆放/收纳物品的表面或容器。只要某个地块上存在它们之一，
// 该地块上的所有待清理物品（与非玩家尸体）都将被豁免，从而避免误删：
//   * 桌上的物品   —— SS13 中“放在桌上”其实是与桌子同处一个 turf，故需按地块豁免；
//   * 货架/陈列架上的物品 —— 同理与货架共享 turf；
//   * 打开的箱子/储物柜里的物品 —— closet.open() 会 dump_contents() 把内容物倒到所在 turf。
// （关着的箱子/柜子其内容物 loc 是 closet 本身、非 turf，本就不会被清理。）
// -----------------------------------------------------------------------------
/proc/world_cleanup_protective_structure_typecache()
	// 桌子和货架始终保护同格物品。箱柜需另查当前开关状态。
	return typecacheof(list(
		/obj/structure/table,     // 桌子
		/obj/structure/rack,      // 货架 / 陈列架（shelf 为其子类）
	))

// -----------------------------------------------------------------------------
// 判断某个地块是否“受保护”（其上存在桌子/货架/箱柜等承托物）。
// protective_typecache：预先构建好的受保护结构类型缓存，避免每次重建。
// 受保护时返回 TRUE，调用方据此跳过该地块上所有物品/尸体的删除。
// -----------------------------------------------------------------------------
/proc/world_cleanup_turf_is_protected(turf/T, list/protective_typecache)
	// 入参保险：非 turf（理论上不会发生）一律视为不受保护，交由上层的 isturf 判定兜底。
	if(!isturf(T))
		return FALSE
	// 遍历该地块上的结构物，命中受保护类型缓存即判定为受保护地块。
	// 只看 /obj/structure 而非全部内容物，缩小遍历范围、提升性能。
	for(var/obj/structure/S in T)
		if(protective_typecache[S.type])
			return TRUE
		if(istype(S, /obj/structure/closet))
			var/obj/structure/closet/closet = S
			if(closet.opened)
				return TRUE
	return FALSE

// 残骸属于独立的贴花类型，需单独判断，并沿用地面与承托物保护规则。
/proc/world_cleanup_should_delete_remains(obj/effect/decal/remains/remains, list/protective_typecache)
	if(QDELETED(remains) || !isturf(remains.loc))
		return FALSE
	return !world_cleanup_turf_is_protected(remains.loc, protective_typecache)

// -----------------------------------------------------------------------------
// “污渍清理白名单（排除项）”类型缓存
// 游戏里的“污渍”统一是 /obj/effect/decal/cleanable（血迹、泥污、食物残渍、呕吐物等），
// 它们本就是可被拖把/清洁清除的脏污，正是本指令要一并清掉的目标。
// 仪式、传送和召唤符文分属不同分支，均应保留。
// -----------------------------------------------------------------------------
/proc/world_cleanup_stain_excluded_typecache()
	return typecacheof(list(
		/obj/effect/decal/cleanable/sigil,
		/obj/effect/decal/cleanable/roguerune,
		/obj/effect/decal/cleanable/graggar_sigil,
	))

// -----------------------------------------------------------------------------
// 判断单个物品是否应被清理
// 把“是否删除”的判定独立出来，便于阅读，也便于以后扩展更多边界规则。
// -----------------------------------------------------------------------------
/proc/world_cleanup_should_delete_item(obj/item/I, list/item_typecache)
	// 物品已在删除队列/为空，直接跳过，避免对失效对象二次操作。
	if(QDELETED(I))
		return FALSE
	// 只清理“掉在地面上”的物品：loc 必须是 turf。
	// 这样背包、容器、尸体身上、载具内携带的物品都会被保留。
	if(!isturf(I.loc))
		return FALSE
	// 命中目标类型缓存即可删除。
	if(item_typecache[I.type])
		return TRUE
	// 额外兜底“腐肉/腐烂食物”：某些腐烂食物可能并非 rogue/meat 子类，
	// 但其 eat_effect 会在腐烂后被置为 rotfood。据此再捞一遍，确保腐肉被清掉。
	if(istype(I, /obj/item/reagent_containers/food/snacks))
		var/obj/item/reagent_containers/food/snacks/snack = I
		if(snack.eat_effect == /datum/status_effect/debuff/rotfood)
			return TRUE
	return FALSE

// -----------------------------------------------------------------------------
// 判断某个躯体是否为“可被清理的非玩家尸体”
// 安全第一：任何曾经/正在与玩家关联的躯体都必须保留。
// -----------------------------------------------------------------------------
/proc/world_cleanup_is_npc_corpse(mob/living/L)
	// 类型保险：非 living 的 mob（如 /mob/dead/observer 灵魂）一律不处理。
	if(!istype(L))
		return FALSE
	// 已在删除队列则跳过。
	if(QDELETED(L))
		return FALSE
	// 必须确实是“尸体”——已死亡。活着的 NPC 不在清扫范围内。
	if(L.stat != DEAD)
		return FALSE
	// 必须躺在地面（loc 为 turf），而非被容器/载具/其他生物携带。
	if(!isturf(L.loc))
		return FALSE
	// 玩家离体后仍保留原身。纯 NPC 也会初始化 mind，但没有玩家账号。
	if(L.world_cleanup_had_player || L.client || L.key || L.mind?.key)
		return FALSE
	if(iscarbon(L))
		var/mob/living/carbon/body = L
		if(body.last_mind?.key)
			return FALSE
	return TRUE

// 删除地面容器或尸体也会销毁其内容物。保护与角色相连的头颅及其所在的地面对象。
/proc/world_cleanup_linked_head_targets()
	var/list/protected = list()
	for(var/mob/living/carbon/human/body as anything in GLOB.human_list)
		var/obj/item/bodypart/head/head = body.harmless_live_head_source
		if(isdullahan(body))
			var/datum/species/dullahan/species = body.dna.species
			head = species.my_head
		if(QDELETED(head))
			continue
		protected[head] = TRUE
		var/atom/target = get_atom_on_turf(head)
		if(target != body)
			protected[target] = TRUE
	return protected

// -----------------------------------------------------------------------------
// 真正执行清理（倒计时结束后由定时器回调）
// initiator_name：触发者的 key_name 字符串，仅用于日志与管理频道广播。
// -----------------------------------------------------------------------------
/proc/world_cleanup_perform(initiator_name)
	// 预先构建一次类型缓存，循环内重复查表，避免反复重建。
	var/list/item_typecache = world_cleanup_item_typecache()
	var/list/linked_head_targets = world_cleanup_linked_head_targets()
	// 受保护结构类型缓存：用于判定某地块上是否有桌子/货架/箱柜等承托物。
	var/list/protective_typecache = world_cleanup_protective_structure_typecache()
	// 按地块缓存“是否受保护”的结果（turf -> TRUE/FALSE）。
	// 同一地块往往堆叠多件物品，缓存可避免对同一地块反复扫描结构物，显著省时。
	var/list/turf_protected_cache = list()
	// 污渍排除类型缓存：sigil 等功能性符文默认不清。
	var/list/stain_excluded_typecache = world_cleanup_stain_excluded_typecache()
	var/deleted_items = 0       // 统计已删除的地面物品数量，便于反馈与排查。
	var/deleted_corpses = 0     // 统计已删除的非玩家尸体数量。
	var/deleted_remains = 0     // 统计已删除的地面残骸数量。
	var/deleted_stains = 0      // 统计已清除的污渍（可清洁污迹）数量。
	var/protected_items = 0     // 统计因处于受保护地块而被豁免的物品数量，便于反馈。

	// —— 第一步：清理地面物品 ——
	// 遍历世界所有 /obj/item。逐个交由判定函数决定是否删除。
	// 用 try/catch 兜住极端情况下单个对象删除时可能抛出的运行时错误，
	// 保证一颗坏对象不会中断整轮清理（满足“某项效果失败仍继续”的要求）。
	for(var/obj/item/I in world)
		try
			if(linked_head_targets[I] || !world_cleanup_should_delete_item(I, item_typecache))
				continue
			// 物品已确认在地面(turf)上且类型命中；再查它所在地块是否受保护。
			// 先读缓存，未命中再实际扫描并写回缓存（FALSE 也会写回，故用 isnull 判定是否已算过）。
			var/turf/item_turf = I.loc
			var/is_protected = turf_protected_cache[item_turf]
			if(isnull(is_protected))
				is_protected = world_cleanup_turf_is_protected(item_turf, protective_typecache)
				turf_protected_cache[item_turf] = is_protected
			// 处于受保护地块（桌上/货架/打开的箱柜等）的物品一律豁免，不删除。
			if(is_protected)
				protected_items++
				continue
			qdel(I)
			deleted_items++
		catch(var/exception/item_error)
			// 记录但不中断：把出错对象与原因写入管理日志，方便事后定位。
			log_admin("World cleanup failed to delete an item ([I ? I.type : "null"]): [item_error]")

	// —— 第二步：清理非玩家尸体 ——
	// 遍历 GLOB.dead_mob_list（全体死亡生物，性能远优于再遍历一遍 world），
	// 仅删除通过非玩家尸体校验的躯体。
	for(var/mob/living/L in GLOB.dead_mob_list.Copy())
		try
			if(linked_head_targets[L] || !world_cleanup_is_npc_corpse(L))
				continue
			// 与物品一致：处于受保护地块（如停尸台、敞开的棺木/储物柜）上的尸体同样豁免。
			var/turf/corpse_turf = L.loc
			var/is_protected = turf_protected_cache[corpse_turf]
			if(isnull(is_protected))
				is_protected = world_cleanup_turf_is_protected(corpse_turf, protective_typecache)
				turf_protected_cache[corpse_turf] = is_protected
			if(is_protected)
				continue
			qdel(L)
			deleted_corpses++
		catch(var/exception/corpse_error)
			log_admin("World cleanup failed to delete a corpse ([L ? L.type : "null"]): [corpse_error]")

	// —— 第三步：清理残骸 ——
	for(var/obj/effect/decal/remains/remains in world)
		try
			if(linked_head_targets[remains] || !world_cleanup_should_delete_remains(remains, protective_typecache))
				continue
			qdel(remains)
			deleted_remains++
		catch(var/exception/remains_error)
			log_admin("World cleanup failed to delete remains ([remains ? remains.type : "null"]): [remains_error]")

	// —— 第四步：清理污渍 ——
	// 污渍统一为 /obj/effect/decal/cleanable（血迹/泥污/食物残渍/呕吐物等），属于 /obj/effect，
	// 不会被前面的 /obj/item 循环覆盖，故单独遍历清除。
	// 注意：污渍是“满地脏污”，不受桌子/货架/箱柜的地块豁免影响——用户要求清除“全部污渍”，
	// 因此这里不套用 turf 保护逻辑，只跳过排除名单（如符文 sigil）。
	for(var/obj/effect/decal/cleanable/stain in world)
		try
			if(QDELETED(stain) || linked_head_targets[stain])
				continue
			// 命中排除名单（功能性符文等）则保留，避免破坏正在进行的仪式玩法。
			if(stain_excluded_typecache[stain.type])
				continue
			qdel(stain)
			deleted_stains++
		catch(var/exception/stain_error)
			// 单个污渍删除失败只记录、不中断整轮清理。
			log_admin("World cleanup failed to delete a stain ([stain ? stain.type : "null"]): [stain_error]")

	// —— 第五步：结果回执 ——
	// 把本轮清理的统计结果（含污渍数与因承托物而豁免的数量）写入管理日志并广播到管理频道，形成可追溯记录。
	var/result_message = "世界清理完成（发起者：[initiator_name]）：已清除 [deleted_items] 件地面物品、[deleted_corpses] 具非玩家尸体、[deleted_remains] 处残骸和 [deleted_stains] 处污渍；保留了桌子、货架或敞开的箱柜上的 [protected_items] 件物品。"
	log_admin(result_message)
	message_admins(span_adminnotice(result_message))

// -----------------------------------------------------------------------------
// 管理指令本体（GameMaster 分类下的可调用动词）
// -----------------------------------------------------------------------------
/client/proc/cleanup_world()
	set category = "-GameMaster-"
	set name = "清理世界"
	set desc = "提前 60 秒发布公告，随后清除地面装备、器官、肢体、屠宰材料、残骸、非玩家尸体和污渍。"

	// 权限校验：只有具备管理员权限者可执行，防止越权调用。
	if(!check_rights(R_ADMIN))
		return

	// 二次确认对话框：给管理员一个“优雅取消”的入口（满足可取消的要求）。
	// 选择 Cancel 或直接关闭弹窗（返回值非 "Yes"）都会安全中止。
	var/confirm = alert(src,
		"向全服预警，并在 60 秒后清除地面装备（含弓弩）、器官、头颅、颅骨、肢体、屠宰材料、残骸、非玩家尸体和污渍。桌子、货架及敞开的箱柜会保护同格的物品、残骸和尸体。玩家遗体、与角色相连的头颅和仪式符文会保留。继续？",
		"清理世界",
		"是", "取消")
	if(confirm != "是")
		// 明确告知已取消，避免管理员误以为指令已生效。
		to_chat(src, span_notice("世界清理已取消。未发布公告，也不会删除任何内容。"))
		return

	// 先向所有在线客户端发送文字，提示音另按个人设置和角色听力播放。
	to_chat(world, "<h1 class='alert'>世界清理预告</h1><span class='alert'>60 秒后将清除地面上的装备（含弓弩）、器官、头颅、颅骨、肢体、屠宰材料、残骸、非玩家尸体和污渍。请收好要保留的物品，或放在桌子、货架上或箱柜里。玩家遗体、与角色相连的头颅和仪式符文会保留。</span>")
	for(var/client/listener in GLOB.clients)
		if(listener.prefs?.toggles & SOUND_ANNOUNCEMENTS)
			listener.mob?.playsound_local(null, 'sound/misc/bell.ogg', 100)

	// 即时反馈给触发者本人 + 写入管理日志/管理频道，形成操作留痕。
	to_chat(src, span_notice("已发布世界清理公告。地面物品、残骸和非玩家尸体将在 60 秒后清除。"))
	log_admin("[key_name(usr)] started a world cleanup; the ground purge will run in 60 seconds.")
	message_admins(span_adminnotice("[key_name_admin(usr)] 发起了世界清理；地面清理将在 60 秒后执行。"))
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Clean up the world")

	// 排程 60 秒后执行真正的删除逻辑。使用 addtimer 异步回调全局 proc，
	// 既不阻塞主循环，也保证倒计时与公告文案中的 60 秒一致。
	// 传入 key_name(usr) 作为发起者标识，供清理完成后的日志与广播使用。
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(world_cleanup_perform), key_name(usr)), WORLD_CLEANUP_DELAY)

// 用完即清，避免该宏名泄漏到其他文件污染全局命名空间。
#undef WORLD_CLEANUP_DELAY
