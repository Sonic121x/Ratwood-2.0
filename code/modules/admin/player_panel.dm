/datum/admins/proc/player_panel_new()//The new one
	if(!check_rights())
		return
	log_admin("[key_name(usr)] checked the player panel.")
	var/dat = "<html><head><meta http-equiv='Content-Type' content='text/html; charset=UTF-8'><meta http-equiv='X-UA-Compatible' content='IE=edge'>" // 自定义修改：玩家列表只保留一个编码声明和一个页面头。

	//javascript, the part that does most of the work~
	dat += {"

		<title>玩家面板</title>
		[z121_pinyin_script(usr.client)]<!-- 自定义修改：加载玩家名称拼音搜索资源 -->
			<script type='text/javascript'>

				var locked_tabs = new Array();

				function updateSearch(){


					var filter_text = document.getElementById('filter');
					var filter = filter_text.value.toLowerCase();

					if(complete_list != null && complete_list != ""){
						var mtbl = document.getElementById("maintable_data_archive");
						mtbl.innerHTML = complete_list;
					}

					if(filter.value == ""){
						return;
					}else{

						var maintable_data = document.getElementById('maintable_data');
						var ltr = maintable_data.getElementsByTagName("tr");
						for ( var i = 0; i < ltr.length; ++i )
						{
							try{
								var tr = ltr\[i\];
								if(tr.getAttribute("id").indexOf("data") != 0){
									continue;
								}
								var ltd = tr.getElementsByTagName("td");
								var td = ltd\[0\];
								var lsearch = td.getElementsByClassName("filter_data");
								var search = lsearch\[0\];
								var byName = window.z121Pinyin && Array.prototype.some.call(search.children, function(field) {
									return window.z121Pinyin(field.textContent, filter);
								}); // 自定义修改：分别匹配玩家名、真名、职业和曾用名，保留账号原文筛选
								if (search.innerText.toLowerCase().indexOf(filter) == -1 && !byName)
								{
									tr.innerHTML = "";
									i--;
								}
							}catch(err) {   }
						}
					}

					var count = 0;
					var index = -1;
					var debug = document.getElementById("debug");

					locked_tabs = new Array();
				}

				function expand(id,job,name,real_name,old_names,key,ip,antagonist,ref){

					clearAll();

					var span = document.getElementById(id);
					var ckey = key.toLowerCase().replace(/\[^a-z@0-9\]+/g,"");

					body = "<table><tr><td>";

					body += "</td><td align='center'>";

					body += "<font size='2'><b>"+job+" "+name+"</b><br><b>真实姓名："+real_name+"</b><br><b>扮演者："+key+" ("+ip+")</b><br><b>曾用名："+old_names+"</b></font>";

					body += "</td><td align='center'>";

					body += "<a href='?_src_=holder;[HrefToken()];adminplayeropts="+ref+"'>玩家面板</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];showmessageckey="+ckey+"'>备注</a> - "
					body += "<a href='?_src_=vars;[HrefToken()];Vars="+ref+"'>变量</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];traitor="+ref+"'>反派面板</a> - "
					if (job == "Cyborg")
						body += "<a href='?_src_=holder;[HrefToken()];borgpanel="+ref+"'>电子人面板</a> - "
					body += "<a href='?priv_msg="+ckey+"'>私信</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];subtlemessage="+ref+"'>隐秘消息</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];adminplayerobservefollow="+ref+"'>跟随</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];cursemenu="+ckey+"'>诅咒</a> - "
					body += "<a href='?_src_=holder;[HrefToken()];individuallog="+ref+"'>日志</a><br>"

					if(antagonist > 0)
						body += "<font size='2'><a href='?_src_=holder;[HrefToken()];check_antagonist=1'><font color='red'><b>反派</b></font></a></font>";

					body += "</td></tr></table>";


					span.innerHTML = body
				}

				function clearAll(){
					var spans = document.getElementsByTagName('span');
					for(var i = 0; i < spans.length; i++){
						var span = spans\[i\];

						var id = span.getAttribute("id");

						if(!id || !(id.indexOf("item")==0))
							continue;

						var pass = 1;

						for(var j = 0; j < locked_tabs.length; j++){
							if(locked_tabs\[j\]==id){
								pass = 0;
								break;
							}
						}

						if(pass != 1)
							continue;




						span.innerHTML = "";
					}
				}

				function addToLocked(id,link_id,notice_span_id){
					var link = document.getElementById(link_id);
					var decision = link.getAttribute("name");
					if(decision == "1"){
						link.setAttribute("name","2");
					}else{
						link.setAttribute("name","1");
						removeFromLocked(id,link_id,notice_span_id);
						return;
					}

					var pass = 1;
					for(var j = 0; j < locked_tabs.length; j++){
						if(locked_tabs\[j\]==id){
							pass = 0;
							break;
						}
					}
					if(!pass)
						return;
					locked_tabs.push(id);
					var notice_span = document.getElementById(notice_span_id);
					notice_span.innerHTML = "<font color='red'>已锁定</font> ";
				}

				function attempt(ab){
					return ab;
				}

				function removeFromLocked(id,link_id,notice_span_id){
					//document.write("a");
					var index = 0;
					var pass = 0;
					for(var j = 0; j < locked_tabs.length; j++){
						if(locked_tabs\[j\]==id){
							pass = 1;
							index = j;
							break;
						}
					}
					if(!pass)
						return;
					locked_tabs\[index\] = "";
					var notice_span = document.getElementById(notice_span_id);
					notice_span.innerHTML = "";
				}

				function selectTextField(){
					var filter_text = document.getElementById('filter');
					filter_text.focus();
					filter_text.select();
				}

			</script>
		</head>


	"}

	//body tag start + onload and onkeypress (onkeyup) javascript event calls
	dat += "<body onload='selectTextField(); updateSearch();' onkeyup='updateSearch();'>"

	//title + search bar
	dat += {"

		<table width='560' align='center' cellspacing='0' cellpadding='5' id='maintable'>
			<tr id='title_tr'>
				<td align='center'>
					<font size='5'><b>玩家面板</b></font><br>
					鼠标悬停可查看更多信息 - <a href='?_src_=holder;[HrefToken()];check_antagonist=1'>检查反派</a> - 将大厅中的<a href='?_src_=holder;[HrefToken()];kick_all_from_lobby=1;afkonly=0'>所有玩家</a>/<a href='?_src_=holder;[HrefToken()];kick_all_from_lobby=1;afkonly=1'>挂机玩家</a>踢出
					<p>
				</td>
			</tr>
			<tr id='search_tr'>
				<td align='center'>
					<b>搜索：</b> <input type='text' id='filter' value='' style='width:300px;'>
				</td>
			</tr>
	</table>

	"}

	//player table header
	dat += {"
		<span id='maintable_data_archive'>
		<table width='560' align='center' cellspacing='0' cellpadding='5' id='maintable_data'>"}

	var/list/mobs = sortmobs()
	var/i = 1
	for(var/mob/M in mobs)
		if(M.ckey)

			var/color = "#e6e6e6"
			if(i%2 == 0)
				color = "#f2f2f2"
			var/is_antagonist = is_special_character(M)

			var/M_job = ""

			if(isliving(M))

				if(iscarbon(M)) //Carbon stuff
					if(ishuman(M))
						M_job = M.get_role_title() || "无职业"
					else
						M_job = "碳基生物"

				else if(isanimal(M)) //simple animals
					if(iscorgi(M))
						M_job = "柯基犬"
					else
						M_job = "动物"

				else
					M_job = "存活生物"

			else if(isnewplayer(M))
				M_job = "大厅玩家"

			else if(isobserver(M))
				var/mob/dead/observer/O = M
				if(O.started_as_observer)//Did they get BTFO or are they just not trying?
					M_job = "观察者"
				else
					M_job = "幽灵"

			M_job = html_encode(M_job) // Encode so name like Magician's Apprentice don't break player panel
			var/M_name = admin_html_name(M)
			var/M_rname = html_encode(M.real_name)
			var/M_key = html_encode(M.key)
			var/previous_names = ""
			if(M_key)
				var/datum/player_details/P = GLOB.player_details[ckey(M_key)]
				if(P)
					previous_names = P.played_names.Join(",")
			previous_names = html_encode(previous_names)

			//output for each mob
			dat += {"

				<tr id='data[i]' name='[i]' onClick="addToLocked('item[i]','data[i]','notice_span[i]')">
					<td align='center' bgcolor='[color]'>
						<span id='notice_span[i]'></span>
						<a id='link[i]'
						onmouseover='expand("item[i]","[M_job]","[M_name]","[M_rname]","[previous_names]","[M_key]","[M.lastKnownIP]",[is_antagonist],"[REF(M)]")'
						>
						<b id='search[i]'>[M_name] - [M_rname] - [M_key] ([M_job])</b>
						<span hidden class='filter_data'><span>[M_name]</span> <span>[M_rname]</span> [M_key] <span>[M_job]</span> <span>[previous_names]</span></span><!-- 自定义修改：将可查拼音的名称与账号分开 -->
						</a>
						<br><span id='item[i]'></span>
					</td>
				</tr>

			"}

			i++


	//player table ending
	dat += {"
		</table>
		</span>

		<script type='text/javascript'>
			var maintable = document.getElementById("maintable_data_archive");
			var complete_list = maintable.innerHTML;
		</script>
	</body></html>
	"}

	usr << browse(dat, "window=players;size=600x480")
