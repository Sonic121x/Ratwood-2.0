// 默认生成的备料和手工步骤只随烹饪配方出现。其他章节由对应的条目类型选择。
/datum/encyclopedia_kind/proc/z121_chapter_entries(obj/item/recipe_book/book)
	if(/datum/food_recipe in book.types)
		return generated_entries()

/datum/encyclopedia_kind/proc/z121_search_terms(datum/entry)
	return null

/proc/z121_guide_section(heading, body)
	if(!length(body))
		return ""
	return "<h3>[html_encode(heading)]</h3>[body]"

// 仅存放与阅读者无关的公开资料。页面正文通过原有文字指南接口按需发送。
/datum/book_entry/z121_guide
	var/body
	var/terms

/datum/book_entry/z121_guide/inner_book_html(mob/user)
	return body

/datum/z121_guide_index
	var/list/entries = list()
	var/list/by_book = list()

/datum/z121_guide_index/New()
	. = ..()
	add_alchemy()
	add_artificer()
	add_characters()

/datum/z121_guide_index/proc/add_guide(book_type, id, title, category, html, terms)
	var/key = "z121:[id]"
	var/datum/book_entry/z121_guide/guide = new
	guide.name = capitalize(title)
	guide.category = category
	guide.body = html
	guide.terms = terms ? LOWER_TEXT(terms) : null
	entries[key] = guide
	if(!by_book[book_type])
		by_book[book_type] = list()
	by_book[book_type][key] = guide

/datum/encyclopedia_kind/book_entry/z121
	generated = TRUE
	var/datum/z121_guide_index/index

/datum/encyclopedia_kind/book_entry/z121/New()
	. = ..()
	index = new

/datum/encyclopedia_kind/book_entry/z121/generated_entries()
	return index.entries

/datum/encyclopedia_kind/book_entry/z121/z121_chapter_entries(obj/item/recipe_book/book)
	return index.by_book[book.type]

/datum/encyclopedia_kind/book_entry/z121/generated_name(datum/book_entry/z121_guide/entry)
	return entry.name

/datum/encyclopedia_kind/book_entry/z121/generated_categories(datum/book_entry/z121_guide/entry)
	return list(entry.category)

/datum/encyclopedia_kind/book_entry/z121/z121_search_terms(datum/book_entry/z121_guide/entry)
	return entry.terms
