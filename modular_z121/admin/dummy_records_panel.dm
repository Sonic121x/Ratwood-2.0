/client/var/datum/browser/noclose/z121_dummy_records/z121_records_panel

/client/proc/z121_dummy_records()
	set name = "AI战斗记录"
	set category = "MOD"
	set desc = "查看本局 AI 代打、点化 NPC 和大师人偶各最近 100 场战斗，复制匿名复盘与决策时间线。"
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
	set_content(replacetextEx(panel_template(), "__RECORDS_REF__", REF(src)))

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
	if(!(action in list("report", "events", "text", "json")))
		return
	// 每次复制或切换视图都重新查找场次编号，列表淘汰后不可串到另一场。
	for(var/list/record as anything in GLOB.z121_dummy_records)
		if("[record["id"]]" == href_list["match"])
			var/list/data = record["data"]
			if(action == "report")
				data = data.Copy()
				data -= "时间线"
			else if(action == "events")
				data = list("时间线" = data["时间线"], "事件省略数" = data["事件省略数"])
			send_data(action, data)
			return
	send_index("expired")

/datum/browser/noclose/z121_dummy_records/proc/send_index(action = "list")
	var/list/rows = list()
	for(var/i = length(GLOB.z121_dummy_records), i > 0, i--)
		var/list/record = GLOB.z121_dummy_records[i]
		var/list/data = record["data"]
		var/list/summary = data["实际使用武器"]
		var/list/weapons = list()
		for(var/id in summary)
			weapons |= summary[id]["名称"]
		var/list/group = data["多人交战"]
		rows += list(list(
			"id" = record["id"], "account" = record["account"], "character" = record["character"],
			"source" = data["来源"] || "大师人偶", "weapons" = weapons,
			"weaponLabel" = length(weapons) ? jointext(weapons, "、") : (summary ? "未使用" : "未记录"),
			"count" = "[group?["敌人总数"] || "未记录"]", "age" = isnull(record["ended_at"]) ? null : (world.time - record["ended_at"]) / (1 SECONDS),
			"opponent" = data["模板"] || "未记录", "tier" = data["角色实力"], "config" = data["配置"] || "未记录",
			"mode" = data["模式"] || "未记录", "result" = data["AI结果"] || "未记录",
			"duration" = data["时长"] || "未记录", "ended" = data["结束时间"] || "未记录",
		))
	send_data(action, rows)

// 浏览器仅在收到完整数据后展示或复制。按字符分段，避免截断中文或过长的单条输出。
/datum/browser/noclose/z121_dummy_records/proc/send_data(action, list/data)
	var/payload = json_encode(data)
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
			if (((row.character || '') + ' ' + (row.account || '')).toLowerCase().indexOf(query) < 0) return;
			if (fields.some(function (k) { return el(k).value && el(k).value !== row[k]; })) return;
			if (el('weapons').value && row.weapons.indexOf(el('weapons').value) < 0) return;
			if (el('age').value && (row.age === null || row.age + (Date.now() - refreshedAt) / 1000 > Number(el('age').value))) return;
			var tr = table.insertRow(-1), button = document.createElement('button');
			var preset = row.opponent + (row.config === '已调整' ? '（已调整）' : '');
			['#' + row.id, row.ended, row.source, (row.character || '未知') + ' (' + (row.account || '无') + ')', row.weaponLabel, row.count, preset, row.tier || '—', row.mode, row.result, row.duration].forEach(function (s) {
				tr.insertCell(-1).textContent = s;
			});
			button.textContent = '查看';
			button.onclick = function () { if (!busy) { selected = row; requestView('report'); } };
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
		var box = el('report'), status = el('status'), events = data['时间线'] || [], omitted = data['事件省略数'];
		el('index').style.display = 'none';
		box.style.display = el('details').style.display = '';
		var tier = selected.tier && selected.tier !== '不适用' ? ' · ' + selected.tier : '';
		el('heading').textContent = '#' + selected.id + '　' + selected.source + ' · ' + selected.opponent + tier + ' · ' + selected.mode + '　' + selected.weaponLabel;
		el('view').textContent = {report:'详细复盘',events:'决策时间线',text:'匿名全文',json:'匿名 JSON'}[action];
		var parts = [];
		if (action === 'report' || action === 'text') {
			var dummy = data['人偶开场'], challenger = data['挑战者开场'];
			delete data['时间线'];
			delete data['人偶开场'];
			delete data['挑战者开场'];
			parts.push('【AI战斗记录】\n' + describe(data, ''));
			if (dummy) parts.push('【人偶开场】\n' + describe(dummy, ''));
			if (challenger) parts.push('【挑战者开场】\n' + describe(challenger, ''));
		}
		if (action === 'events' || action === 'text') {
			parts.push('【决策时间线】　' + events.length + ' 条');
			events.forEach(function (event, i) {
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
