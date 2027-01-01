// 检查时从施法者和当前模式取值。引擎提供的操作说明和修正明细仍可展开查阅。
/proc/chrono_inspect(mob/living/user, datum/action/cooldown/spell/S, title, list/lines, list/notes, strain = 0, passive = FALSE)
	var/list/output = list("<br>[span_notice("<b>[title]</b>")]")
	output += lines
	if(!passive)
		var/charge = S.get_magedex_charge_time()
		if(HAS_TRAIT(user, TRAIT_SWIFTCAST))
			charge = 0
		else if(HAS_TRAIT(user, TRAIT_LEYLINE_HASTE))
			charge *= 0.75
		var/charge_text = charge ? "吟唱 [round(charge / 10, 0.01)] 秒" : "瞬发"
		var/cd = S.owner ? S.get_adjusted_cooldown() : S.cooldown_time
		output += span_info("[charge_text]　冷却 [round(cd / 10, 0.01)] 秒")
		var/price = S.primary_resource_cost
		var/stamina_cost = 0
		if(istype(S, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow))
			var/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow/R = S
			var/ratio = R.get_damage_ratio()
			price = round(price * ratio)
			stamina_cost = round(R.upfront_stamina_cost * ratio)
		else if(istype(S, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow))
			var/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/W = S
			stamina_cost = W.upfront_stamina_cost
		if(price > 0 && S.owner && S.primary_resource_type != SPELL_COST_DEVOTION)
			price = S.get_adjusted_cost(price)
		var/resource = price ? "[S.get_resource_label(S.primary_resource_type)] [price]　" : ""
		if(stamina_cost)
			resource += "体力 [S.get_adjusted_cost(stamina_cost)]　"
		output += "[span_info(resource)]<font color='#c89cf0'>悖论 +[strain]</font>"
	if(length(notes))
		output += "<details><summary><small>详细机制与操作</small></summary>[notes.Join("<br>")]</details>"
	if(!passive)
		var/list/stats = S.get_spell_statistics(user)
		if(length(stats))
			output += "<details><summary><small>施法修正</small></summary>[stats.Join("<br>")]</details>"
	to_chat(user, output.Join("<br>"))

// 摘要与折叠区使用相同的效果列表。始终先列出当前模式。
/proc/chrono_mode_details(list/notes, label, active, list/effects)
	var/section = "<b>[label][active ? " · 当前" : ""]</b><br>[effects.Join("<br>")]"
	if(active)
		notes.Insert(1, section)
	else
		notes += section

/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/examine(mob/user)
	if(!QDELETED(conjured_ward))
		chrono_inspect(user, src, "解除时流结界", list("耐久 [conjured_ward.obj_integrity] / [conjured_ward.max_integrity]", "瞬发 · 主动解除不触发恢复，按剩余耐久返还冷却。"), list(desc), passive = TRUE)
		return
	chrono_inspect(user, src, name, list(desc, span_warning("引导期间无法防御")), list("主动解除不会触发恢复。"))

/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow/examine(mob/user)
	chrono_inspect(user, src, name, list("修复时流结界至满耐久。", "实际消耗按缺损比例计算。"), list(desc))

/datum/action/cooldown/spell/chrono/examine(mob/user)
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	if(!C)
		return ..()
	var/list/lines = list()
	var/list/notes = list()
	var/title = name
	var/passive = istype(src, /datum/action/cooldown/spell/chrono/warden/passive)
	var/coordination = C.hound_path ? "残影与猎犬" : "残影"
	if(istype(src, /datum/action/cooldown/spell/chrono/warden/needle))
		var/obj/item/I = H.get_active_held_item()
		var/shot = chrono_ranged_weapon(I)
		var/melee = chrono_melee_weapon(I)
		var/list/ranged_lines = list("下一发改为七格射线 · 穿刺 · 穿甲 0", "本体 <b>100/80/60%</b> · 残影 <b>60/45/30%</b>")
		if(C.hound_path)
			ranged_lines += "猎犬 45/33.75/22.5%"
		var/list/blade_lines = list("下次近战命中横扫 3×3 · 预警 0.4 秒", "本体 <b>85%</b> · 协同 <b>65%</b> 近战威力")
		if(shot)
			title += " · 远程"
			lines += ranged_lines
		else if(melee)
			title += " · 近战"
			lines += blade_lines
		else
			lines += span_warning("需要手持近战或远程武器")
		chrono_mode_details(notes, "远程", shot, ranged_lines)
		chrono_mode_details(notes, "近战", !shot && melee, blade_lines)
		lines += "准备 8 秒 · [coordination]协同 · 不消耗残影"
		notes += "远程按命中顺序衰减，本体沿用弹药对简单生物的倍率，协同射线最高 3 倍。仅本体回收实际弹药。"
		notes += "近战本体以自身为中心，残影以目标为中心。协同冷却 4 秒，编织期间 2 秒。"
		if(C.hound_path)
			notes += "猎犬在自身周围撕咬，可闪避或格挡，协同冷却独立于普通撕咬。"
	else if(istype(src, /datum/action/cooldown/spell/chrono/stabilize))
		var/datum/action/cooldown/spell/chrono/stabilize/S = src
		var/p = S.locked_paradox || C.paradox
		title += " · 悖论 [p] / [C.paradox_cap()]"
		lines += "静止引导清空悖论 · 射程 5 格 · 半径 3 格"
		var/list/tiers = S.anomaly_tiers()
		var/index = clamp(FLOOR(p / 40, 1) + 1, 1, length(tiers))
		lines += span_notice("当前　[tiers[index]]")
		var/warning_text = p >= 40 ? "引导期间无法防御 · 波及未同调的友军" : "引导期间无法防御"
		lines += span_warning(warning_text)
		if(p >= 200)
			lines += span_danger("反噬　自身损失 40 体力，眩晕 1 秒")
		notes += "建筑钝伤　悖论 40/120/160/200 时为 40/60/80/100。"
		notes += "按开始引导时的悖论结算。达到 200 时反噬。"
		notes += "时滞使速度降低 2 点，与引力井的时滞不叠加。"
		for(var/i in 1 to length(tiers))
			notes += "[40 * (i - 1)]+　[tiers[i]]"
	else if(istype(src, /datum/action/cooldown/spell/chrono/dust))
		var/datum/action/cooldown/spell/chrono/dust/D = src
		var/list/rebuild = list("贯穿 7 格 · <b>90/68/45 凿伤</b> · 穿甲 2 · 晶尘 +25%", "筑墙成功时<b>消耗该格自有晶尘</b> · 不引爆屏障")
		var/list/breakdown = list("锁定单格 · 预警 1.2 秒 · 铺尘 5×5 去四角", "生物 <b>80 凿伤</b> · 穿甲 3 · 盾牌无法格挡", "建筑 200 钝伤 ＋ 200 砍伤", "只引爆目标格自有屏障 · 5×5 去四角 · 无视遮挡", "普通 0.8 秒 · 90 凿伤 · 穿甲 1", "已有晶尘 1.2 秒 · 中心九格 90 穿甲 3 · 外圈 60 穿甲 2")
		lines += (D.disassemble_mode ? breakdown : rebuild)
		lines += "选点 [cast_range] 格 · Shift+G 切换 · 共用冷却"
		rebuild += "无法筑墙的格子保留晶尘。新墙不占具现名额，需重新铺尘才能强化爆炸。"
		rebuild += "可命中倒地者，第三个目标起伤害不再递减。建筑受 60 钝伤。"
		breakdown += "可透过开口瞄准相邻楼层。爆炸后铺尘，周围屏障可留待下次引爆。仅已有晶尘能强化当次爆炸。没有屏障时仍铺尘，伤害仅限目标格。"
		chrono_mode_details(notes, "物质重构", !D.disassemble_mode, rebuild)
		chrono_mode_details(notes, "物质分解", D.disassemble_mode, breakdown)
		notes += "<b>屏障爆炸</b>"
		notes += "间接引爆预警 1 秒，晶尘中 1.5 秒。预警期间击碎屏障可阻止爆炸。"
		notes += "0.5 秒内连续命中同一目标，碎片伤害依次为 100%、75%、50%、25%，最低 25%。"
		notes += "每段对建筑造成 90 钝伤，留下 12 秒晶尘。站在自己的晶尘中智力 +2。不伤自身，仍波及未同调的友军。"
	else if(istype(src, /datum/action/cooldown/spell/chrono/pull))
		var/datum/action/cooldown/spell/chrono/pull/G = src
		var/list/pull_lines = list("半径 2 格 · 预警 1 秒 · 向中心牵引 2 格", "<b>75 钝伤</b> · 耗井后井心 2 格内改为 <b>80 凿伤 · 穿甲 3</b>")
		var/list/push_lines = list("前方 3 格扇形 · 预警 1 秒 · 推离 2 格", "<b>85 钝伤</b> · 耗井后井心 2 格内改为 <b>200 钝伤</b>")
		lines += (G.blast_mode ? push_lines : pull_lines)
		lines += "建筑 60 钝伤 · Shift+G 切换 · 共用冷却"
		pull_lines += "选取 [cast_range] 格内的落点，可透过开口瞄准相邻楼层。大型目标可免疫牵引。"
		push_lines += "扇形触及井心即引爆。井心两格内即使在扇形外也会受伤，重叠处只结算井爆。仅扇形内推离，撞墙额外损失 15 体力。"
		chrono_mode_details(notes, "引力尖峰", !G.blast_mode, pull_lines)
		chrono_mode_details(notes, "排斥冲击", G.blast_mode, push_lines)
		notes += "两种模式均消耗范围内的自有引力井。仅作用范围与井心 2 格重叠处的生物受强化伤害。钝伤穿甲 0，建筑受 60 钝伤。"
	else if(istype(src, /datum/action/cooldown/spell/chrono/attune))
		var/datum/action/cooldown/spell/chrono/attune/A = src
		var/list/link = list("指定同伴 · 永久 · 最多 2 人 · 每人占用 20% 悖论上限", "免疫你的时空技艺伤害和控制 · 不触发你的地雷")
		var/list/release = list("对自己施放 · 解除全部同调 · 返还上限 · 无消耗")
		lines += (A.releasing ? release : link)
		lines += "[cast_range] 格 · Shift+G 切换 · 共用冷却"
		chrono_mode_details(notes, "同调", !A.releasing, link)
		chrono_mode_details(notes, "解除", A.releasing, release)
		notes += "各施法者独立授权。远离不会解除，任一方死亡时解除对应关系。"
		notes += "普通武器、其他法相和未同调者的技能仍可命中。实体屏障仍会挡路。"
	else if(istype(src, /datum/action/cooldown/spell/chrono/repel) || istype(src, /datum/action/cooldown/spell/chrono/warden/mine))
		var/is_mage_mine = istype(src, /datum/action/cooldown/spell/chrono/repel)
		var/list/common = list("五枚 X 形地雷 · 1 秒武装 · 持续 [is_mage_mine ? 20 : 48] 秒", "爆炸 3×3 · <b>[is_mage_mine ? 50 : 40] 钝伤</b> · 定身 0.5 秒 · 建筑同伤")
		lines += common
		if(is_mage_mine)
			var/datum/action/cooldown/spell/chrono/repel/M = src
			var/list/repel = list("从爆心向外推离 2 格")
			var/list/attract = list("向爆心牵引 2 格")
			lines += (M.mine_mode == 2 ? attract : repel)
			lines += "[cast_range] 格 · Shift+G 切换 · 共用冷却"
			chrono_mode_details(notes, "排斥", M.mine_mode == 1, repel)
			chrono_mode_details(notes, "聚合", M.mine_mode == 2, attract)
			var/path_effect = C.material_path ? "爆炸留下 3×3 晶尘 · 12 秒 · 自身智力 +2" : "井内位移 3 格 · 引力井延长 2 秒（限一次）"
			lines += path_effect
			notes += "<b>共有效果</b>"
			notes += common
			notes += path_effect
		else
			lines += "自己或残影脚下 · 排斥 4 格"
			lines += "爆炸刷新最近残影 · 每组最多两次"
		notes += "耐久 50，踩中触发，0.6 秒后爆炸，穿甲 0。施法者与同调者不会触发，也不受爆炸影响。"
		notes += "同组 0.5 秒内最多命中两次。成功位移后免疫位移 2 秒。"
	else if(passive)
		var/datum/action/cooldown/spell/chrono/warden/passive/A = src
		var/enabled = A.mode ? C.passive_mode == A.mode : C.has_crosscut(H)
		title += enabled ? " · 开启" : " · 关闭"
		lines += desc
		lines += "Shift+G 切换 · 残影冷却 [C.echo_attack_cooldown() / 10] 秒"
		if(A.mode)
			for(var/datum/action/cooldown/spell/chrono/warden/passive/stance in H.actions)
				if(stance.mode)
					chrono_mode_details(notes, stance.name, C.passive_mode == stance.mode, list(stance.desc, stance.fluff_desc))
			notes += "螺旋斩击与螺旋射击互斥。编织战线期间伤害提高 20%。"
		else
			notes += "开启时每次近战命中可触发协同，关闭后不再触发交错斩击。"
	else
		lines += splittext(desc, "\n")
		if(allow_cross_z)
			lines += "可透过开口瞄准相邻楼层"
		if(istype(src, /datum/action/cooldown/spell/chrono/warden/weave) && C.hound_path)
			lines += "猎犬攻速 +100% · 伤害 +20%"
	if(fluff_desc && !passive)
		notes += fluff_desc
	chrono_inspect(user, src, title, lines, notes, strain, passive)

/datum/action/cooldown/spell/chrono/stabilize/proc/anomaly_tiers()
	return list("仅清空悖论", "30 凿伤 · 穿甲 1 · 体力 −10 · 时滞 2 秒", "65 凿伤 · 穿甲 1 · 体力 −20", "95 凿伤 · 穿甲 1 · 体力 −25 · 时滞 3 秒", "120 凿伤 · 穿甲 2 · 体力 −35 · 时滞 3 秒 · 失衡 0.5 秒", "160 凿伤 · 穿甲 3 · 体力 −45 · 时滞 3 秒 · 失衡 1 秒")
