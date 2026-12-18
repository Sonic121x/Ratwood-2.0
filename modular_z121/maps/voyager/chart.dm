// Based on the navigation chart in Monkestation/Vanderlin e10440c, ship_helm.dm.
/obj/structure/ship_wheel
	var/last_chart

/obj/structure/ship_wheel/interact(mob/user)
	if(!isliving(user) || !user.client || !isturf(user.loc) || !user.Adjacent(src) || user.incapacitated())
		return
	if(QDELETED(ship) || QDELETED(boat_point))
		to_chat(user, span_warning("舵轮尚未连上主船，暂时无法操舵。"))
		return
	if(at_helm(user))
		update_charts()
		return
	user.set_machine(src)
	var/datum/browser/chart = new(user, "voyager_chart", "航海图", 1070, 790, src)
	helmsmen[user] = chart
	user << browse_rsc('modular_z121/maps/voyager/map.jpg', "voyager_map.jpg")
	user << browse_rsc(icon('modular_z121/maps/voyager/overmap.dmi', "ship", SOUTH), "voyager_ship.png")
	user << browse_rsc(icon('modular_z121/maps/voyager/overmap.dmi', "event", SOUTH), "voyager_island.png")
	chart.add_head_content(chart_header())
	chart.set_content("<div id='helm'>[render_chart()]</div>")
	chart.open()
	START_PROCESSING(SSobj, src)

/obj/structure/ship_wheel/on_unset_machine(mob/user)
	var/datum/browser/chart = helmsmen[user]
	helmsmen -= user
	if(chart)
		if(chart.user?.client)
			chart.close()
		qdel(chart)
	if(!length(helmsmen))
		last_chart = null
		obj_flags &= ~IN_USE
	return ..()

/obj/structure/ship_wheel/proc/update_charts()
	if(!length(helmsmen))
		return
	for(var/mob/user as anything in helmsmen.Copy())
		if(!at_helm(user))
			if(user?.machine == src)
				user.unset_machine()
			else
				on_unset_machine(user)
	if(!length(helmsmen))
		return
	var/content = render_chart()
	if(content == last_chart)
		return
	last_chart = content
	for(var/mob/user as anything in helmsmen)
		send_byjax(user, "voyager_chart.browser", "helm", content)

/obj/structure/ship_wheel/proc/chart_header()
	return {"
	<style>
		#helm { width:1006px; margin:auto; font:14px/1.55 'Microsoft YaHei',sans-serif; color:#e8dabc; }
		#helm .panel { float:right; width:336px; }
		#helm .section { padding:9px 12px; background:#25221e; border:1px solid #725c3c; margin-bottom:8px; }
		#helm .gold { font-weight:bold; color:#f3c983; }
		#helm .warning { color:#f6a287; }
		#helm .right { float:right; }
		#helm .commands { width:100%; text-align:center; border-spacing:4px; }
		#helm .commands td { width:33%; padding:0; }
		#helm .btn { display:block; padding:3px 6px; font-weight:bold; color:#f3d69f; text-align:center;
			background:#433628; border:1px solid #806746; text-decoration:none; }
		#helm .red { background:#602e23; color:#ffddc1; }
		#helm .speed { width:100%; height:6px; background:#161411; margin:4px 0 9px; }
		#helm .speed div { height:6px; background:#d7a755; }
		#helm .btn:hover, #helm .course:hover { background:#6c532c; border-color:#e9be75; color:#fff3c1; }
		#islands { overflow-y:auto; height:302px; margin-top:5px; }
		#helm .entry { padding:6px; font-size:13px; border-top:1px solid #60513b; }
		#helm .entry .btn { float:right; margin-left:4px; }
		#helm .sea { width:644px; height:644px; position:relative; background:#be9e68 url('voyager_map.jpg') center center;
			background-size:cover; border:2px solid #9f814f; color:#372315; }
		#helm .grid { position:absolute; background:#543c1a; opacity:.24; }
		#helm .pin { position:absolute; margin:-15px 0 0 -15px; height:30px; width:30px; padding:0;
			border:0; background:none; text-align:center; text-decoration:none; }
		#helm .pin img { width:30px; height:30px; border:0; }
		#helm .pin b { position:absolute; top:18px; left:18px; color:#fff0c1; background:#493418;
			font-size:12px; padding:0 5px; border:1px solid #e9be75; border-radius:10px; }
		#helm .active b { background:#8c2e1e; }
		#helm .ship { z-index:2; pointer-events:none; }
		#helm .legend { width:648px; text-align:center; padding:8px 0; }
	</style>
	<script>
		function replaceContent(id, content) {
			var previous = document.getElementById('islands').scrollTop;
			document.getElementById(id).innerHTML = content;
			document.getElementById('islands').scrollTop = previous;
		}
	</script>"}

/obj/structure/ship_wheel/proc/chart_link(command, value)
	return "byond://?src=[REF(src)];revision=[nav_revision];command=[command];value=[url_encode("[value]")]"

/obj/structure/ship_wheel/proc/helm_controls()
	if(changing_berth)
		return "正在收放小艇，请稍候。"
	if(berth)
		var/ashore = length(players_ashore(berth.island))
		return {"
			<b class='gold'>停靠在[html_encode(berth.island.island_name)]</b>
			<div class='[ashore ? "warning" : ""]'>岛上及地下尚有 [ashore] 人。离港后将收回小艇。</div>
			<a class='btn red' href='[chart_link("depart")]'>离港</a>"}
	var/list/controls = list()
	if(target_island && sailing_speed)
		// 斜航时两轴分别前进。最长轴抵达目标的时间是估算上限。
		var/remaining = max(abs(target_island.nav_x - nav_x), abs(target_island.nav_y - nav_y))
		var/seconds = CEILING(remaining / (sailing_speed * max_speed / 100), 1) * SSobj.wait / (1 SECONDS)
		controls += "<div class='gold'>正驶向[html_encode(target_island.island_name)]，约 [seconds] 秒后抵达</div>"
		controls += "<a class='btn red' href='[chart_link("stop")]'>取消自动航行并停船</a>"
	else
		controls += "<b class='gold'>[sailing_direction ? "手动操舵" : "停船待命"]</b>　选择方位即可启航。"
	controls += "<table class='commands'><tr>"
	var/column = 0
	for(var/heading in list(NORTHWEST, NORTH, NORTHEAST, WEST, 0, EAST, SOUTHWEST, SOUTH, SOUTHEAST))
		if(column == 3)
			controls += "</tr><tr>"
			column = 0
		column++
		if(heading)
			controls += "<td><a class='btn' href='[chart_link("turn", heading)]'>[get_direction_display(heading)]</a></td>"
		else
			controls += "<td><a class='btn red' href='[chart_link("stop")]'>停船</a></td>"
	controls += {"
		</tr></table>
		<span class='right'>[sailing_speed]%</span>航速
		<div class='speed'><div style='width:[sailing_speed]%'></div></div>
		<a class='btn right' style='width:43%' href='[chart_link("speed", "10")]'>加速 10%</a>
		<a class='btn' style='width:43%' href='[chart_link("speed", "-10")]'>减速 10%</a>"}
	return controls.Join()

/obj/structure/ship_wheel/proc/island_details(datum/voyager_island/island)
	var/static/list/difficulties = list("无人", "宁静", "寻常", "已被占领", "炼狱")
	var/list/ores = list()
	for(var/ore_type in island.ore_types_upper)
		ores |= voyager_ore_name(ore_type)
	for(var/ore_type in island.ore_types_lower)
		ores |= voyager_ore_name(ore_type)
	var/info = "难度　[difficulties[island.difficulty + 1]]"
	if(island.matthios_fragment)
		info += "　马西奥斯碎片"
	if(length(ores))
		info += "　矿藏　[ores.Join("、")]"
	return html_encode(info)

/obj/structure/ship_wheel/proc/render_chart()
	var/extent = max(850, abs(nav_x) + 90, abs(nav_y) + 90)
	for(var/datum/voyager_island/island as anything in GLOB.voyager_islands)
		extent = max(extent, abs(island.nav_x) + 110, abs(island.nav_y) + 110)
	var/list/pins = list()
	var/list/entries = list()
	for(var/line in -5 to 5)
		var/percent = round(50 + line * 250 / extent * 50, 0.01)
		if(percent > 0 && percent < 100)
			pins += "<div class='grid' style='left:[percent]%;height:100%;width:1px;top:0'></div>"
			pins += "<div class='grid' style='top:[percent]%;width:100%;height:1px;left:0'></div>"
	var/index = 0
	for(var/datum/voyager_island/island as anything in GLOB.voyager_islands)
		index++
		var/island_label = html_encode(island.island_name)
		var/details = island_details(island)
		var/coords = "（[island.nav_x]，[island.nav_y]）"
		var/remaining = round(distance_to(island))
		var/heading = course_to(island)
		var/bearing = heading ? get_direction_display(heading) : "本船位置"
		var/ashore = length(players_ashore(island))
		var/left = round(50 + island.nav_x * 50 / extent, 0.01)
		var/top = round(50 - island.nav_y * 50 / extent, 0.01)
		var/current = island == berth?.island
		var/selected = island == target_island
		var/restriction = return_warning(island)
		var/course = !changing_berth && !berth && !selected && !restriction ? chart_link("navigate", island.island_id) : null
		var/button = ""
		if(course)
			button = "<a class='btn' href='[course]'>驶往</a>"
		else if(current || selected)
			button = "<b class='right warning'>[current ? "已靠岸" : "航行中"]</b>"
		var/tooltip = "[island_label][coords]　[bearing]　距离 [remaining]　岛上 [ashore] 人　[details]"
		pins += {"
			<a class='pin [current || selected ? "active" : ""] [course ? "course" : ""]' [course ? "href='[course]'" : ""]
				style='left:[left]%;top:[top]%' title='[tooltip]'><img src='voyager_island.png'><b>[index]</b></a>"}
		entries += {"
			<div class='entry'>[button]<b class='gold'>[index]　[island_label]</b>
			<div>[coords]　[bearing]　距离 [remaining]　岛上 [ashore] 人</div>
			<div>[details]</div>
			[restriction ? "<div class='warning'>返航前[restriction]。</div>" : ""]</div>"}
	pins += "<img class='pin ship' src='voyager_ship.png' style='left:[round(50 + nav_x * 50 / extent, 0.01)]%;top:[round(50 - nav_y * 50 / extent, 0.01)]%'>"
	return {"
		<div class='panel'>
			<div class='section'>
				<span class='right'>航向　[sailing_direction ? get_direction_display(sailing_direction) : "未定"]</span>
				船位　[nav_x]，[nav_y]
				<div>[helm_controls()]</div>
			</div>
			<div class='section'><b class='gold'>岛屿一览　[length(entries)] 座</b>
				<div id='islands'>[length(entries) ? entries.Join() : "正在勘测岛屿……"]</div>
			</div>
		</div>
		<div class='sea'>[pins.Join()]</div>
		<div class='legend'>上北下南　每格 250 海图单位　点击岛屿即可设定航线，距离 [dock_range] 以内自动靠岸。</div>
		<div style='clear:both'></div>"}
