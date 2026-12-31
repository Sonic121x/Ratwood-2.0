// 独立食典沿用配方书外观，目录缓存由所有副本共享，阅读状态仍属于各本书。
/obj/item/recipe_book/z121_cookbook
	name = "庖厨食典"
	desc = "一本详述各地饮食、肉类来源与备料技艺的庖厨参考书，既有家常小菜，也有宴席珍馐。"
	icon_state = "book2_0"
	base_icon_state = "book2"
	can_spawn = TRUE
	var/static/datum/z121_cookbook_catalog/catalog
	var/mob/current_reader
	var/list/categories
	var/current_category = "全部"
	var/datum/z121_cookbook_entry/current_recipe
	var/search_query = ""

// 食典使用独立的条目目录，不走通用配方书的百科章节。
/obj/item/recipe_book/z121_cookbook/attack_self(mob/user)
	if(!catalog)
		catalog = new
	if(!categories)
		categories = list("全部") + catalog.sections
	current_reader = user
	user << browse(generate_html(user), "window=recipe;size=1000x810")

/obj/item/recipe_book/z121_cookbook/dropped(mob/user, silent)
	. = ..()
	if(current_reader)
		current_reader << browse(null, "window=recipe")
		current_reader = null

/obj/item/recipe_book/z121_cookbook/proc/generate_html(mob/user)
	user << browse_rsc('html/book.png')
	var/html = {"
		<!DOCTYPE html>
		<html lang="zh-CN"><head>
		<meta charset="UTF-8"><meta http-equiv="X-UA-Compatible" content="IE=edge">
		<title>庖厨食典</title>
		[z121_pinyin_script(user.client)]
		<style>
			body { margin: 25px 40px; color: #3e2723; background: #dfcca5 url('book.png') no-repeat fixed; background-size: 100% 100%; font-family: 'Microsoft YaHei', SimSun, sans-serif; }
			h1 { text-align: center; margin: 0 0 12px; border-bottom: 2px solid #795438; padding-bottom: 10px; }
			.layout { display: flex; height: 650px; }
			.sidebar { width: 32%; padding: 10px 15px 10px 0; border-right: 1px solid #795438; overflow-y: auto; }
			.main { flex: 1; padding: 10px 0 10px 25px; overflow-y: auto; line-height: 1.7; }
			input, select { box-sizing: border-box; width: 100%; margin: 0 0 10px; padding: 8px; color: #3e2723; border: 1px solid #795438; background: #f5ead2; font: inherit; }
			.section h2 { font-size: 17px; margin: 16px 0 6px; }
			.entry { display: block; text-decoration: none; padding: 7px 4px; border-bottom: 1px dotted #a68a62; color: #3e2723; }
			.entry:hover, .selected { background: #d2b48c; }
			.quality { color: #6a4b32; font-size: 12px; }
			.method { margin-bottom: 18px; padding-bottom: 12px; border-bottom: 1px solid #b49871; }
			.method h3 { margin-bottom: 4px; }
			ul, ol { padding-left: 24px; }
			p { margin: 8px 0; }
		</style></head><body><h1>庖厨食典</h1><div class="layout"><div class="sidebar">
		<label for="category">栏目</label><select id="category" onchange="filterEntries()">
	"}
	for(var/category in categories)
		html += "<option value='[html_encode(category)]'[category == current_category ? " selected" : ""]>[html_encode(get_recipe_category_display_name(category))]</option>"
	html += "</select><label for='search'>搜索名称或材料</label><input id='search' type='text' maxlength='100' value='[html_encode(search_query)]' oninput='filterEntries()' onkeyup='filterEntries()' placeholder='输入食物、饮品或材料名称'>"
	for(var/category in catalog.sections)
		var/section_label = get_recipe_category_display_name(category)
		var/section_terms = section_label == category ? "" : " [html_encode(category)] [html_encode(section_label)]"
		html += "<div class='section' data-category='[html_encode(category)]'><h2>[html_encode(section_label)]</h2>"
		for(var/datum/z121_cookbook_entry/entry in catalog.entries_by_section[category])
			// 搜索材料时使用纯文本，避免匹配到标签名称或隐藏的技术路径。
			html += "<a class='entry[entry == current_recipe ? " selected" : ""]' data-search='[entry.search_text][section_terms]' href='byond://?src=\ref[src];action=view_entry&entry=[entry.id]' onclick='return openEntry(this)'>[entry.title]"
			if(entry.quality_text && entry.category != "信义料理")
				html += " <span class='quality'>（[entry.quality_text]）</span>"
			html += "</a>"
		html += "</div>"
	html += "<p id='no-matches' style='display:none'>未找到匹配的条目。</p></div><div class='main'>"
	if(istype(current_recipe, /datum/z121_cookbook_entry) && (current_recipe in catalog.entries))
		var/datum/z121_cookbook_entry/entry = current_recipe
		html += "<h2>[entry.title]</h2><p>栏目：[html_encode(get_recipe_category_display_name(entry.category))]"
		if(entry.quality_text && entry.category != "信义料理")
			html += "　品质：[entry.quality_text]"
		html += "</p>"
		html += entry.body_html
	else
		html += "<h2>从炉火到餐桌</h2><p>烹饪之道，始于择料，成于火候。本书分门记下各地饮食、酒酿与食材来处，供庖厨案头翻阅。</p><p>信义一章兼述备料、调味与下锅的先后。其技艺精妙，须先认真研读《风味美食录》，再依食材的性情细细料理。</p><p>无论家常小菜还是宴席珍馐，都宜选用新鲜食材。炉火燃起后须守候照料，及时起锅，莫让好食材焦糊在锅底。</p>"
	html += {"
		</div></div><script>
		function filterEntries() {
			var category = document.getElementById('category').value;
			var query = document.getElementById('search').value.toLowerCase();
			var sections = document.getElementsByClassName('section');
			var total = 0;
			for (var i = 0; i < sections.length; i++) {
				var section = sections\[i\];
				var matchesCategory = category === '全部' || section.getAttribute('data-category') === category;
				var links = section.getElementsByClassName('entry');
				var count = 0;
				for (var j = 0; j < links.length; j++) {
					var link = links\[j\];
					var visible = matchesCategory && (link.getAttribute('data-search').indexOf(query) !== -1 ||
						(window.z121Pinyin && window.z121Pinyin(link.firstChild.textContent, query)));
					link.style.display = visible ? 'block' : 'none';
					if (visible) count++;
				}
				section.style.display = count ? 'block' : 'none';
				total += count;
			}
			document.getElementById('no-matches').style.display = total ? 'none' : 'block';
		}
		function openEntry(link) {
			window.location.href = link.href + '&category=' + encodeURIComponent(document.getElementById('category').value) + '&query=' + encodeURIComponent(document.getElementById('search').value);
			return false;
		}
		filterEntries();
		</script></body></html>
	"}
	return html

// 不调用父类的通用链接处理器，避免任意类型路径进入本书详情。
/obj/item/recipe_book/z121_cookbook/Topic(href, href_list)
	if(usr != current_reader || !usr?.canUseTopic(src, BE_CLOSE))
		return
	if(href_list["action"] != "view_entry")
		return
	var/index = text2num(href_list["entry"])
	if(!isnum(index) || index != round(index) || index < 1 || index > length(catalog.entries))
		return
	var/category = href_list["category"]
	if(category in categories)
		current_category = category
	search_query = copytext(href_list["query"] || "", 1, 101)
	current_recipe = catalog.entries[index]
	current_reader << browse(generate_html(current_reader), "window=recipe;size=1000x810")

// 新装备子类型在原厨师装备准备完毕后追加书籍，不替换其余随身物品。
/datum/outfit/job/roguetown/cook/basic/z121_cookbook

/datum/outfit/job/roguetown/cook/basic/z121_cookbook/pre_equip(mob/living/carbon/human/H)
	. = ..()
	backpack_contents = backpack_contents ? backpack_contents.Copy() : list()
	backpack_contents[/obj/item/recipe_book/z121_cookbook] = 1

/datum/advclass/cook
	outfit = /datum/outfit/job/roguetown/cook/basic/z121_cookbook

/datum/supply_pack/rogue/luxury/z121_cookbook
	name = "庖厨食典"
	cost = 20
	static_cost = TRUE
	contains = list(/obj/item/recipe_book/z121_cookbook)
