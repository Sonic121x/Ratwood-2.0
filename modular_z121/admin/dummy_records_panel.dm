/client/var/datum/browser/noclose/z121_dummy_records/z121_records_panel

/client/proc/z121_dummy_records()
	set name = "AI战斗记录"
	set category = "MOD"
	set desc = "查看本局 AI 代打、点化 NPC、进阶和大师人偶各最近 100 场战斗，复制匿名复盘与决策时间线。"
	if(!mob || !check_rights_for(src, R_ADMIN))
		return
	QDEL_NULL(z121_records_panel)
	z121_records_panel = new(src)
	z121_records_panel.open(FALSE)

/datum/browser/noclose/z121_dummy_records
	var/client/reader

/datum/browser/noclose/z121_dummy_records/New(client/viewer)
	..(viewer.mob, "dummy_records[REF(src)]", null, 1130, 740)
	reader = viewer
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(user_deleted))
	set_content(z121_pinyin_script(reader) + replacetextEx(panel_template(), "__RECORDS_REF__", REF(src)))

/datum/browser/noclose/z121_dummy_records/user_deleted(datum/source)
	..()
	qdel(src)

/datum/browser/noclose/z121_dummy_records/Destroy()
	if(reader?.z121_records_panel == src)
		reader.z121_records_panel = null
	if(reader)
		reader << browse(null, "window=[window_id]")
	reader = null
	return ..()

/datum/browser/noclose/z121_dummy_records/Topic(href, list/href_list)
	if(!reader || reader.z121_records_panel != src || usr != reader.mob || usr?.client != reader)
		return
	if(href_list["close"] || user != usr || !check_rights_for(reader, R_ADMIN))
		qdel(src)
		return
	var/action = href_list["view"]
	if(action == "list")
		onclose(user, window_id, src)
		send_index()
		return
	if(!(action in list("summary", "report", "events", "text", "json")))
		return
	// 每次复制或切换视图都重新查找场次编号，列表淘汰后不可串到另一场。
	for(var/list/record as anything in GLOB.z121_dummy_records)
		if("[record["id"]]" == href_list["match"])
			var/payload = record["payload"]
			if(payload && (action == "text" || action == "json"))
				send_payload(action, payload)
				return
			// 只解码打开的一场。旧索引仍能直接读取原来的汇总字段。
			var/list/data = payload ? json_decode(payload) : record["data"]
			if(action == "summary")
				data = summary(data)
			else if(action == "report")
				data = data.Copy()
				data -= "时间线"
			else if(action == "events")
				data = list("时间线" = data["时间线"], "事件省略数" = data["事件省略数"])
			send_payload(action, json_encode(data))
			return
	send_index("expired")

// 筛选只需少量不可变的文本和数字。列表刷新不解析数百场的决策明细。
/proc/z121_combat_record_index(list/data)
	var/list/usage = data["实际使用武器"]
	var/list/weapons = list()
	for(var/id in usage)
		weapons |= usage[id]["名称"]
	return list(
		"source" = data["来源"] || "大师人偶", "weapons" = weapons,
		"weaponLabel" = length(weapons) ? jointext(weapons, "、") : (usage ? "未使用" : "未记录"),
		"count" = "[data["多人交战"]?["敌人总数"] || "未记录"]",
		"opponent" = data["模板"] || "未记录", "tier" = data["角色实力"], "config" = data["配置"] || "未记录",
		"mode" = data["模式"] || "未记录", "result" = data["AI结果"] || "未记录",
		"duration" = data["时长"] || "未记录", "ended" = data["结束时间"] || "未记录",
	)

/datum/browser/noclose/z121_dummy_records/proc/send_index(action = "list")
	var/list/rows = list()
	for(var/i = length(GLOB.z121_dummy_records), i > 0, i--)
		var/list/record = GLOB.z121_dummy_records[i]
		var/list/index = record["index"]
		var/list/row = index ? index.Copy() : z121_combat_record_index(record["data"])
		row["id"] = record["id"]
		row["account"] = record["account"]
		row["character"] = record["character"]
		row["age"] = isnull(record["ended_at"]) ? null : (world.time - record["ended_at"]) / (1 SECONDS)
		rows += list(row)
	send_payload(action, json_encode(rows))

// 摘要只投影已有汇总，不能从截断的事件表反推整场。区分未记录与有出手但零命中。
/datum/browser/noclose/z121_dummy_records/proc/summary_fields(list/stats, list/fields)
	var/list/parts = list()
	for(var/field in fields)
		if(!isnull(stats?[field]))
			parts += "[field] [stats[field]]"
	return length(parts) ? jointext(parts, "，") : "未记录"

/datum/browser/noclose/z121_dummy_records/proc/summary(list/data)
	var/list/totals = data["全场统计"]
	var/list/strikes = totals?["普攻"]
	var/list/specials = totals?["战技"]
	var/list/defense = totals?["防守"]
	var/list/tactics = totals?["战术"]
	var/list/counters = totals?["反击"]
	var/list/movement = totals?["走位"]
	var/list/tempo = movement?["交战节奏"]
	var/list/pace = movement?["战斗策略"]
	var/list/footwork = pace?["近战避击"]
	var/list/result = list(
		"本场" = summary_fields(data, list("难度", "模式", "AI结果", "时长")),
		"结束" = data["结束原因（挑战者视角）"] ? "挑战者视角 · [data["结束原因（挑战者视角）"]]" : (data["结束原因"] || "未记录"),
		"开场持物" = summary_fields(data["AI起始持物"], list("左手", "右手", "当前手")),
	)
	var/list/weapons = data["实际使用武器"]
	for(var/id in weapons)
		var/list/item = weapons[id]
		result["[id] [item["名称"]]"] = summary_fields(item, list("普攻", "普攻命中", "普攻实伤", "进攻战技", "成功招架"))
	result["普攻"] = summary_fields(strikes, list("出手", "命中", "确认实伤", "被招架", "被闪避"))
	var/list/pursuit = data["持续进攻"]
	var/list/finishers = pursuit?["终结统计"]
	if(length(finishers))
		result["失能终结"] = summary_fields(finishers, list("失能追击出手", "锐器斩颈", "重击颅骨", "实际断头", "颈部重创后死亡未断头", "仅损耗护甲", "命中未见损耗", "终结换装完成", "普通死亡后新增出手"))
		result["终结结果"] = summary_fields(pursuit, list("确认死亡", "确认由AI击杀", "失能至死亡平均秒"))
	var/list/intents = strikes?["招式"]
	for(var/label in intents)
		result["招式·[label]"] = summary_fields(intents[label], list("出手", "命中", "确认实伤", "被招架", "确认磨甲"))
	if(specials?["进攻施放"])
		result["战技"] = summary_fields(specials, list("进攻施放", "命中目标", "确认实伤", "确认控制"))
	if(defense?["挑战者普攻出手"])
		result["防守"] = summary_fields(defense, list("挑战者普攻出手", "被命中", "招架成功", "闪避成功", "招架资格不足", "招架判定未通过"))
	if(defense?["盾护发动"])
		result["盾护"] = summary_fields(defense, list("盾护发动", "盾护生效", "盾护拦截", "盾护反制"))
	var/list/counterplay = totals?["主动反制"]
	if(counterplay)
		result["诱招"] = summary_fields(counterplay, list("诱招机会", "诱招发动", "诱招猜中", "诱招控制"))
		result["佯攻"] = summary_fields(counterplay, list("佯攻机会", "佯攻发动", "制造破绽", "佯攻后招出手", "破绽内命中"))
		result["举架"] = summary_fields(counterplay, list("预判举架机会", "近战举架", "架反成功", "自然到期", "被破架", "举架未确认"))
		if(length(counterplay["举架放弃"]))
			result["放弃举架"] = summary_fields(counterplay["举架放弃"], counterplay["举架放弃"])
	else if(tactics)
		result["诱招与佯攻"] = summary_fields(tactics, list("主动诱招", "猜中", "佯攻发动", "制造破绽", "破绽中命中"))
	for(var/decision in list("未诱招原因", "未佯攻原因"))
		if(length(tactics?[decision]))
			result[decision] = summary_fields(tactics[decision], tactics[decision])
	var/list/binds = totals?["武器交缠"]
	if(binds)
		result["武器交缠"] = summary_fields(binds, list("有效选区证据", "可用机会", "预判", "预判成功", "自然触发", "成功", "实际恢复耐力"))
		result["第三击交缠"] = summary_fields(binds, list("第三击提前预选", "提前预选成功"))
		for(var/reason_key in list("提前预选放弃原因", "未准备原因", "未进入防御原因"))
			if(length(binds[reason_key]))
				result["交缠·[reason_key]"] = summary_fields(binds[reason_key], binds[reason_key])
	if(tactics?["损耗护甲"] || tactics?["集中破甲"])
		result["破甲"] = summary_fields(tactics, list("集中破甲", "损耗护甲", "击坏护甲", "破甲后实伤"))
	if(counters?["识别机会"])
		result["反击"] = summary_fields(counters, list("识别机会", "可行", "出手", "命中", "普攻确认实伤"))
	result["距离"] = summary_fields(movement, list("贴身秒数", "贴身次数"))
	result["节奏"] = summary_fields(tempo, list("一格交战占比（%）", "回气秒数", "平均就绪至出手秒数"))
	var/list/rest_decisions = movement?["回气决策"]
	result["回气距离"] = summary_fields(rest_decisions, list("可判定秒数", "近战暴露秒数", "近战暴露率（%）", "主动重返射程"))
	var/list/causes = rest_decisions?["决策原因"]
	for(var/action in causes)
		result["回气决策·[action]"] = summary_fields(causes[action], causes[action])
	var/list/escapes = movement?["连续避击"] || totals?["代打决策"]?["连续避击"]
	if(escapes)
		result["连续避击"] = summary_fields(escapes, list("启动次数", "实际步数", "成功断线", "中途失效", "首步未完成", "部分位移", "无路可走"))
		if(escapes["启动次数"])
			result["路线启动"] = summary_fields(escapes, list("启动1步路线", "启动2步路线", "启动3步路线", "启动4步及以上路线", "剩余步数改道"))
			result["实际脱困"] = summary_fields(escapes, list("一步脱困", "两步脱困", "三步脱困", "四步及以上脱困"))
		if(escapes["绕行步数"] || escapes["脱险后加退"] || escapes["按目击续走"])
			result["回气走位"] = summary_fields(escapes, list("绕行步数", "按目击续走", "脱险后加退"))
		if(escapes["回看盲区"] || escapes["避免重复回看"])
			result["回看退路"] = summary_fields(escapes, list("回看盲区", "发现背后出口", "回看后移动", "回看后放弃", "回看后失联", "避免重复回看"))
	if(tempo?["回气可移动时留步秒数"])
		result["回气留步"] = "[tempo["回气可移动时留步秒数"]] 秒"
		var/list/holds = tempo["留步原因及秒数"]
		result["留步原因（秒）"] = summary_fields(holds, holds)
	for(var/phase in list("正常交锋", "交锋回气"))
		result["近战避击·[phase]"] = summary_fields(footwork?[phase], list("可行动轮次", "有安全出口", "实际避击步", "确认挥空", "移后仍中", "移后防住", "结果不明", "再次获得防守步", "再次获得换角"))
	if(movement?["正常交锋"])
		result["交锋走位"] = summary_fields(movement["正常交锋"], list("双方射程交锋秒数", "可移动但原地互攻秒数", "原地交锋次数", "完成两步换角", "冷却脱距", "冷却回切", "举架中走位"))
		result["诱空反击"] = summary_fields(pace?["预判攻防"], list("一步诱空", "两步诱空", "诱步期间确认挥空", "挥空后回切"))
		result["实招规避"] = summary_fields(movement["撤离续战"], list("脱距", "断线", "撤后仍被命中"))
		var/list/rest = pace?["交锋回气"] || pace?["回气脱困"]
		if(!isnull(rest?["一步断线"]))
			result["交锋回气"] = summary_fields(rest, list("一步断线", "步行跟进", "侧移", "紧急避险", "异常连续后退", "受阻等待秒数"))
			result["省耐"] = summary_fields(rest, list("主动节省", "保住自然回耐"))
			if(tempo?["回气快攻"]?["出手"])
				result["回气快攻"] = summary_fields(tempo["回气快攻"], list("出手", "命中", "确认实伤"))
			if(rest["特殊反击"]?["出手"])
				result["其中低于储备的反击"] = summary_fields(rest["特殊反击"], list("出手", "命中", "确认实伤"))
		else if(rest)
			result["回气脱困"] = summary_fields(rest, list("主动脱离", "稳定脱离", "安全后再次被追击", "最大落点距离"))
		result["移动格数"] = summary_fields(movement["分阶段移动格数"], list("正常交锋", "交锋回气", "脱离回气", "紧急规避", "失联搜索"))
	var/list/art = pace?["战技取舍"]
	for(var/field in list("施放依据", "巨剑环扫各波", "护位依据"))
		if(length(art?[field]))
			result[field] = summary_fields(art[field], art[field])
	var/list/layers = tactics?["磨甲反馈"]?["实际损耗装备"]
	if(length(layers))
		result["实际损耗装备"] = summary_fields(layers, layers)
	var/list/runners = movement?["冲刺避让"]
	if(runners?["冲刺威胁"] || runners?["跑步接触"])
		result["冲刺避让"] = summary_fields(runners, list("冲刺威胁", "侧路补步", "实际侧移", "对方跑过原位", "无路举架", "跑步接触"))
	var/list/pickups = totals?["异常与恢复"]?["武器找回"]
	if(pickups?["双手脱手后捡回首件"])
		result["双手恢复"] = summary_fields(pickups, list("双手脱手后捡回首件", "补齐双手", "平均补齐耗时秒"))
	result["耐力"] = summary_fields(data["人偶体力"] || data["AI体力"], list("回气次数", "力竭次数", "最低观测耐力"))
	var/list/critical = totals?["防守留步"]
	if(critical)
		result["防守留步"] = summary_fields(critical, critical)
	if(data["来源"] == "AI代打")
		var/list/pilot = totals?["代打决策"]
		if(data["多人交战"]?["开始原因"])
			result["代打接战"] = data["多人交战"]["开始原因"]
		if(pilot?["等待身体恢复"])
			result["结束后等待身体恢复"] = pilot["等待身体恢复"]
		var/list/episodes = pilot?["最近力竭（开战后秒数）"]
		if(islist(episodes))
			var/sequence = 0
			for(var/list/episode in episodes)
				sequence++
				result["近期力竭 [sequence]（开战后秒数）"] = summary_fields(episode, list("耗尽", "支付前余额", "最后扣费", "首次回耐"))
		result["代打选招"] = summary_fields(pilot?["战术依据"], pilot?["战术依据"])
		result["代打战果"] = summary_fields(pilot, list("普攻确认重创伤口", "余量告急", "最近告急时余额"))
		result["防守复核"] = summary_fields(footwork?["来招"], list("进入防御", "定身未判定", "防御受限", "护甲吸收", "确认实伤", "无客户端命中复核", "结果未知"))
		result["无心智交缠"] = summary_fields(totals?["武器交缠"], list("大部位证据", "大部位预判"))
	var/list/endurance = totals?["耐力管理"]
	if(endurance)
		result["剩余耐力"] = summary_fields(endurance, list("平均剩余耐力", "最低剩余（%）", "平均剩余（%）", "低于半耐秒数", "重复力竭"))
		result["实际消耗（点）"] = summary_fields(endurance["实际消耗"], endurance["实际消耗"])
		result["实际恢复（点）"] = summary_fields(endurance["实际恢复"], endurance["实际恢复"])
	var/list/fires = totals?["避险"]?["接触火源"]
	if(length(fires))
		result["接触火源"] = summary_fields(fires, fires)
	if(totals?["行动停顿"])
		result["行动停顿"] = summary_fields(totals["行动停顿"], list("停顿次数", "最长停顿秒数", "重新选招", "恢复出手"))
	if(totals?["移动资格"])
		result["移动资格"] = summary_fields(totals["移动资格"], list("移动受限次数", "受限秒数", "恢复移动次数", "重算恢复次数"))
	var/list/delays = tempo?["就绪停留秒数"]
	var/main_delay
	for(var/reason in delays)
		if(delays[reason] > 0 && (!main_delay || delays[reason] > delays[main_delay]))
			main_delay = reason
	if(main_delay)
		result["就绪后主要停顿"] = "[main_delay]，累计 [delays[main_delay]] 秒"
	if(islist(data["安全对练断肢心情"]))
		result["安全对练断肢心情"] = summary_fields(data["安全对练断肢心情"], list("涉及部位数", "结果"))
	var/list/mirror = data["镜像核对"]
	if(!mirror)
		return result
	if(islist(mirror["差异说明"]) && length(mirror["差异说明"]))
		result["镜像开场差异"] = jointext(mirror["差异说明"], "、")
	var/list/hands = mirror["武器与握法"]
	for(var/hand in hands)
		var/list/gear = hands[hand]
		var/line = summary_fields(gear, list("原装备", "训练替身", "实际握法"))
		if(length(gear["缺失意图"]))
			line += "，缺少 [jointext(gear["缺失意图"], "、")]"
		result["镜像·[hand]"] = line
	var/list/equipment = mirror["全身装备"]
	for(var/slot in equipment)
		var/list/details = equipment[slot]
		if(!islist(details))
			result["装备·[slot]"] = equipment[slot]
		else if(details["差异"] && details["差异"] != "无")
			result["装备·[slot]"] = details["差异"]
	if(length(mirror["未复制"]))
		result["未复制装备"] = jointext(mirror["未复制"], "、")
	result["增益"] = summary_fields(mirror, list("复制成功", "部分模拟", "跳过"))
	var/list/buffs = list()
	for(var/effect in mirror["挑战者状态"])
		if(!islist(effect))
			buffs = list("原记录缺失，无法还原")
			break
		buffs += "[effect["名称"]]（[effect["结果"]]）"
	if(length(buffs))
		result["增益明细"] = jointext(buffs, "、")
	var/list/attributes = mirror["开场属性"]
	var/list/differences = list()
	for(var/stat in attributes)
		var/list/row = attributes[stat]
		if(row["差值"])
			differences += "[stat] [row["挑战者"]] → [row["人偶"]]"
	result["属性差异（挑战者 → 人偶）"] = length(differences) ? jointext(differences, "、") : (length(attributes) ? "无" : "未记录")
	return result

// 浏览器仅在收到完整数据后展示或复制。按字符分段，避免截断中文或过长的单条输出。
/datum/browser/noclose/z121_dummy_records/proc/send_payload(action, payload)
	var/size = length_char(payload)
	for(var/start = 1, start <= size, start += 2048)
		var/part = copytext_char(payload, start, start + 2048)
		reader << output(list2params(list(action, "[start]", "[size]", part)), "[window_id].browser:receiveRecords")

// 动态文本只经 textContent、value 写入。导出的两种格式均只使用匿名报告，名单单独传送。
/datum/browser/noclose/z121_dummy_records/proc/panel_template()
	return @{"
<style>
	body { background:#171d23; color:#e0e7ee; font:14px 'Microsoft YaHei',sans-serif }
	h2 { margin:10px 0; font-size:20px; color:#f4cf91 }
	input,select,button,textarea { font:inherit; border:1px solid #49596b; padding:6px; background:#24313e; color:#eef4fb }
	select {max-width:178px}
	#filters {line-height:40px}
	td {word-break:break-all}
	button { cursor:pointer; background:#304865 }
	button:hover { background:#476384 }
	table { width:100%; border-collapse:collapse; margin-top:8px }
	td,th { padding:7px; border-bottom:1px solid #34414c; text-align:left }
	th { color:#acc5df }
	tr:hover { background:#202e3a }
	#status { color:#e6c594; margin:6px 0 }
	#report { box-sizing:border-box; width:100%; height:71vh; background:#111820; padding:12px; line-height:1.6 }
</style>
<div id='status'></div>
<div id='index'>
	<h2 id='title'>AI战斗记录</h2>
	<div id='filters'>
	<input id='search' type='text' placeholder='账号或角色名' oninput='filterRows()'>
	<select id='source' onchange='filterRows()'><option value=''>全部来源</option></select>
	<select id='weapons' onchange='filterRows()'><option value=''>全部使用过的武器</option></select>
	<select id='opponent' onchange='filterRows()'><option value=''>全部流派／模板</option></select>
	<select id='tier' onchange='filterRows()'><option value=''>全部角色实力</option></select>
	<select id='count' onchange='filterRows()'><option value=''>全部敌人数</option></select>
	<select id='config' onchange='filterRows()'><option value=''>全部配置</option></select>
	<select id='mode' onchange='filterRows()'><option value=''>全部模式</option></select>
	<select id='result' onchange='filterRows()'><option value=''>全部结果</option></select>
	<select id='age' onchange='filterRows()'><option value=''>本局全部时间</option><option value='300'>最近 5 分钟</option><option value='900'>最近 15 分钟</option><option value='1800'>最近 30 分钟</option><option value='3600'>最近 1 小时</option></select>
	<button onclick='requestView("list")'>刷新</button>
	</div>
	<table><thead><tr><th>编号</th><th>结束时间</th><th>来源</th><th>角色（账号）</th><th>实际使用武器</th><th>敌人数</th><th>流派／模板</th><th>角色实力</th><th>模式</th><th>AI 结果</th><th>时长</th><th></th></tr></thead>
	<tbody id='rows'></tbody></table>
</div>
<div id='details' style='display:none'>
	<h2 id='heading'></h2>
	<button onclick='requestView("list")'>返回列表</button>
	<button onclick='requestView("summary")'>关键摘要</button>
	<button onclick='requestView("report")'>详细复盘</button>
	<button onclick='requestView("events")'>决策时间线</button>
	<button onclick='requestView("text")'>复制匿名全文</button>
	<button onclick='requestView("json")'>复制匿名 JSON</button>
	<span id='view'></span>
</div>
<textarea id='report' readonly style='display:none' spellcheck='false'></textarea>
<script>
	var rows = [], selected, buffer = '', busy = false, refreshedAt = 0;
	var fields = ['source','opponent','tier','count','config','mode','result'];
	function el(id) { return document.getElementById(id); }
	function requestView(view) {
		if (busy) return;
		busy = true;
		el('status').textContent = '正在读取记录…';
		window.location.href = 'byond://?src=__RECORDS_REF__;view=' + view + (selected ? ';match=' + selected.id : '');
	}
	function filterRows() {
		var query = el('search').value.trim().toLowerCase(), table = el('rows');
		table.textContent = '';
		rows.forEach(function (row) {
			if (((row.character || '') + ' ' + (row.account || '')).toLowerCase().indexOf(query) < 0 &&
				!(window.z121Pinyin && window.z121Pinyin(row.character, query))) return;
			if (fields.some(function (k) { return el(k).value && el(k).value !== row[k]; })) return;
			if (el('weapons').value && row.weapons.indexOf(el('weapons').value) < 0) return;
			if (el('age').value && (row.age === null || row.age + (Date.now() - refreshedAt) / 1000 > Number(el('age').value))) return;
			var tr = table.insertRow(-1), button = document.createElement('button');
			var preset = row.opponent + (row.config === '已调整' ? '（已调整）' : '');
			['#' + row.id, row.ended, row.source, (row.character || '未知') + ' (' + (row.account || '无') + ')', row.weaponLabel, row.count, preset, row.tier || '—', row.mode, row.result, row.duration].forEach(function (s) {
				tr.insertCell(-1).textContent = s;
			});
			button.textContent = '查看';
			button.onclick = function () { if (!busy) { selected = row; requestView('summary'); } };
			tr.insertCell(-1).appendChild(button);
		});
		el('status').textContent = !rows.length ? '本局还没有已结束的 AI 战斗。' : '已显示 ' + table.rows.length + ' 场。人偶显示挑战者，点化 NPC 显示点化管理员账号。';
	}
	function showIndex(data, expired) {
		rows = data;
		refreshedAt = Date.now();
		selected = null;
		el('title').textContent = 'AI战斗记录　' + rows.length + ' 场 · 每个来源保留最近 100 场';
		fields.concat(['weapons']).forEach(function (k) {
			var select = el(k), saved = select.value, values = [];
			select.options.length = 1;
			rows.forEach(function (row) {
				(k === 'weapons' ? row.weapons : [row[k]]).forEach(function (value) {
					if (!value || values.indexOf(value) >= 0) return;
					values.push(value);
					select.add(new Option(k === 'count' && value !== '未记录' ? value + ' 名敌人' : value, value));
				});
			});
			select.value = values.indexOf(saved) < 0 ? '' : saved;
		});
		el('report').value = '';
		el('report').style.display = el('details').style.display = 'none';
		el('index').style.display = '';
		filterRows();
		if (expired) el('status').textContent = '该场记录已过期，列表已刷新。';
	}
	function describe(value, indent) {
		if (value === null) return '未知';
		if (typeof value !== 'object') return String(value);
		var keys = Object.keys(value);
		if (!keys.length) return '无';
		if (keys.length === 1 && keys[0] === '/list' && value['/list'] === null) return '原记录缺失，无法还原';
		return keys.map(function (key) {
			var field = value[key], label = Array.isArray(value) ? (Number(key) + 1) + '. ' : key + '　';
			if (field && typeof field === 'object' && Object.keys(field).length)
				return indent + label + '\n' + describe(field, indent + '  ');
			return indent + label + describe(field, '');
		}).join('\n');
	}
	function describeEvent(event) {
		var mins = Math.floor(event['秒'] / 60), secs = (event['秒'] % 60).toFixed(1);
		var time = (mins < 10 ? '0' : '') + mins + ':' + (Number(secs) < 10 ? '0' : '') + secs;
		var heading = '[' + time + '] ' + event['事件'];
		delete event['秒'];
		delete event['事件'];
		return heading + '\n' + describe(event, '  ');
	}
	function showReport(action, data, raw) {
		var box = el('report'), status = el('status'), events = data['时间线'], omitted = data['事件省略数'];
		el('index').style.display = 'none';
		box.style.display = el('details').style.display = '';
		var tier = selected.tier && selected.tier !== '不适用' ? ' · ' + selected.tier : '';
		el('heading').textContent = '#' + selected.id + '　' + selected.source + ' · ' + selected.opponent + tier + ' · ' + selected.mode + '　' + selected.weaponLabel;
		el('view').textContent = {summary:'关键摘要',report:'详细复盘',events:'决策时间线',text:'匿名全文',json:'匿名 JSON'}[action];
		var parts = [];
		if (action === 'summary') parts.push(describe(data, ''));
		if (action === 'report' || action === 'text') {
			var dummy = data['人偶开场'], challenger = data['挑战者开场'];
			delete data['时间线'];
			delete data['人偶开场'];
			delete data['挑战者开场'];
			parts.push('【AI战斗记录】\n' + describe(data, ''));
			var movement = (data['全场统计'] || {})['走位'], pace = movement && movement['战斗策略'];
			if (!pace || !pace['近战避击']) parts.push('近战避击　未记录');
			if (dummy) parts.push('【人偶开场】\n' + describe(dummy, ''));
			if (challenger) parts.push('【挑战者开场】\n' + describe(challenger, ''));
		}
		if (action === 'events' || action === 'text') {
			parts.push('【决策时间线】　' + (Array.isArray(events) ? events.length + ' 条' : '原记录缺失，无法还原'));
			if (Array.isArray(events)) events.forEach(function (event, i) {
				if (i === 32 && omitted) parts.push('…… 中间省略 ' + omitted + ' 条事件 ……');
				parts.push(describeEvent(event));
			});
		}
		box.value = action === 'json' ? raw : parts.join('\n\n');
		box.scrollTop = 0;
		status.textContent = '两种复制格式均含完整复盘和保留的时间线，已移除账号与角色名。';
		if (action === 'text' || action === 'json') {
			box.focus();
			box.select();
			status.textContent = '已全选匿名报告，请按 Ctrl+C 复制。';
			try { if (document.execCommand('copy')) status.textContent = '匿名报告已复制。'; } catch (e) {}
		}
	}
	function receiveRecords(action, start, size, part) {
		if (Number(start) === 1) buffer = '';
		buffer += part;
		if (Number(start) + 2048 <= Number(size)) return;
		busy = false;
		try {
			var data = JSON.parse(buffer);
			if (action === 'list' || action === 'expired') showIndex(data, action === 'expired');
			else showReport(action, data, buffer);
		} catch (e) {
			el('status').textContent = '记录接收不完整，请重新打开窗口。';
		}
		buffer = '';
		window.scrollTo(0, 0);
	}
	window.onload = function () { requestView('list'); };
</script>
"}
