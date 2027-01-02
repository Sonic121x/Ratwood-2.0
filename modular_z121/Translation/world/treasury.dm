// Match the actual fund so a character can share an institution's name.
/datum/fund/proc/get_institution_display_name()
	if(src == SStreasury.discretionary_fund)
		return "王室金库"
	if(src == SStreasury.burgher_pledge_fund)
		return "市民认捐"
	if(src == SStreasury.church_fund)
		return "教会基金"
	if(src == SStreasury.merchant_fund)
		return "商人基金"
	if(src == SStreasury.bathhouse_fund)
		return "浴场基金"
	if(src == SStreasury.innkeeper_fund)
		return "酒馆收入"
	return null

/datum/fund/proc/get_display_name()
	return get_institution_display_name() || name

/datum/loan/proc/get_debtor_display_name()
	return target_fund?.get_institution_display_name() || debtor_name

/datum/treasury_entry
	var/from_fund_label
	var/to_fund_label

/datum/treasury_entry/proc/set_fund_display_names(datum/fund/from_fund, datum/fund/to_fund, from_label)
	from_fund_label = from_fund ? from_fund.get_institution_display_name() : (from_label ? null : "无")
	to_fund_label = to_fund ? to_fund.get_institution_display_name() : "无"

/datum/treasury_entry/proc/matches_ledger_filter(filter, list/needle)
	return findtext(from_name, filter) || findtext(to_name, filter) || findtext(reason, filter) || \
		findtext(from_fund_label, filter) || findtext(to_fund_label, filter) || findtext(get_reason_display(), filter) || \
		z121_pinyin_find(from_name, needle) || z121_pinyin_find(to_name, needle) || \
		z121_pinyin_find(from_fund_label, needle) || z121_pinyin_find(to_fund_label, needle)

/datum/treasury_entry/proc/get_reason_display()
	if(!reason)
		return ""
	var/static/list/labels = list(
		"Rural Tax Collection" = "乡村税收",
		"Initial endowment" = "开户赠款",
		"Savings" = "积蓄",
		"Daily Wage" = "日薪",
		"Ferentian Trading Company" = "费伦提亚贸易公司",
		"Noble Estate" = "贵族庄园",
		"Burgher Pledge clawback" = "收回市民认捐余款",
		"Burgher Pledge replenishment" = "补充市民认捐款",
		"Guild of Arms tribute (Charter of Arms)" = "武备行会贡金（武备行会宪章）",
		"City Assembly poll levy for common defense" = "议事会联防人头税",
		"City Assembly poll-levy bonus (2x magic multiplier)" = "议事会人头税加成（魔法加倍）",
		"Divine Intervention" = "神明干预",
		"Lost in Transit" = "运送途中遗失",
		"Vaultbank fully drilled" = "颌口金库被钻空",
		"Vaultbank drill tick" = "钻取颌口金库款项",
		"Vaultbank knock-loose" = "从颌口金库敲落钱币",
		"Vaultbank knock-loose lump-sum" = "从颌口金库一次敲落大笔钱币",
		"Stockpile Withdraw" = "仓储提货款",
		"bounty scroll fee" = "悬赏卷轴费用",
		"ATM drill - Freefolk" = "自由民钻取神经锁款项",
		"Coveter Crown - Freefolk" = "自由民用贪婪之冠抽款",
		"Ministry Recasting" = "大臣戒指重铸费",
	)
	if(reason in labels)
		return labels[reason]
	if(kind == "mint" && dd_hasprefix_case(reason, "NERVELOCK deposit by "))
		return "[copytext(reason, length("NERVELOCK deposit by ") + 1)]通过神经锁存款"
	if(kind == "burn" && dd_hasprefix_case(reason, "NERVELOCK withdraw by "))
		return "[copytext(reason, length("NERVELOCK withdraw by ") + 1)]通过神经锁取款"
	if(kind == "burn" && dd_hasprefix_case(reason, "NERVELOCK withdrawal by "))
		return "[copytext(reason, length("NERVELOCK withdrawal by ") + 1)]通过神经锁取款"
	if(kind == "transfer" && dd_hasprefix_case(reason, "Bathhouse deposit by "))
		return "[copytext(reason, length("Bathhouse deposit by ") + 1)]向浴场存款"
	if(kind == "burn" && dd_hasprefix_case(reason, "withdrawn by "))
		return "[copytext(reason, length("withdrawn by ") + 1)]从王室金库取款"
	if(kind == "burn" && dd_hasprefix_case(reason, "bounty placement - "))
		return "发布悬赏：[copytext(reason, length("bounty placement - ") + 1)]"
	if(kind == "mint" && dd_hasprefix_case(reason, "exported "))
		return "出口货款：[copytext(reason, length("exported ") + 1)]"
	if(!endswith(reason, ")"))
		return reason
	var/open_paren = findtextEx(reason, " (")
	if(!open_paren)
		return reason
	var/category = copytext(reason, 1, open_paren)
	var/detail = copytext(reason, open_paren + 2, -1)
	if(kind == "mint")
		if(category == "[TAX_CATEGORY_IMPORT_TARIFF] diverted to the Church")
			return "拨归教会的进口税（[detail]）"
		switch(category)
			if("Recovered Spoils")
				if(dd_hasprefix_case(detail, "unbanked bearer, "))
					var/region = copytext(detail, length("unbanked bearer, ") + 1)
					return "追回赃款（[get_threat_region_display_name(region)]，持卷人无账户）"
				return "追回赃款（[get_threat_region_display_name(detail)]）"
			if("Blockade defense reward")
				return "封锁防御报酬（[detail == "unbanked bearer" ? "持卷人无账户" : detail]）"
			if("Blockade writ recall refund")
				return "封锁令状撤回退款（[detail]）"
			if("Ordinance of the Baths tithe")
				return "浴场敕令什一税（[detail]）"
			if("Company Gnomes margin")
				return "公司侏儒加价收入（[detail]）"
			if("Merchant's levy")
				return "商人征缴（[detail]）"
	if(kind == "transfer" && (category == "Poll Tax" || category == "Poll Subsidy"))
		var/class_label = (detail in SStreasury.poll_tax_rates) ? SStreasury.get_poll_tax_category_pretty_name(detail) : detail
		return "[category == "Poll Tax" ? "人头税" : "人头补贴"]（[class_label]）"
	if(kind == "transfer" && category == "Poll Tax advance" && endswith(detail, " days"))
		return "预缴人头税（[copytext(detail, 1, -length(" days"))] 天）"
	if(category in SStreasury.tax_rates)
		if(category == TAX_CATEGORY_RECOVERED_SPOILS)
			detail = get_threat_region_display_name(detail)
		else if(category == TAX_CATEGORY_CONTRACT_LEVY && detail == "Blockade defense")
			detail = "封锁防御"
		else if(category == TAX_CATEGORY_EXPORT_DUTY && dd_hasprefix_case(detail, "levy income, "))
			detail = "征缴收入，[copytext(detail, length("levy income, ") + 1)]"
		else if(category == TAX_CATEGORY_IMPORT_TARIFF && dd_hasprefix_case(detail, "bulk import: "))
			detail = "批量进口：[copytext(detail, length("bulk import: ") + 1)]"
		return "[SStreasury.get_tax_category_pretty_name(category)]（[detail]）"
	return reason

/proc/get_ledger_quest_type_display(quest_type)
	var/static/list/labels = list(
		QUEST_RETRIEVAL = "寻回",
		QUEST_COURIER = "递送",
		QUEST_KILL_EASY = "击杀",
		QUEST_CLEAR_OUT = "清剿",
		QUEST_RAID = "突袭",
		"Hell Raid" = "地狱突袭",
		QUEST_BOUNTY = "悬赏",
		QUEST_RECOVERY = "追回",
		QUEST_BLOCKADE_DEFENSE = "封锁防御",
		QUEST_HOARD_RECOVERY = "寻宝",
		QUEST_TOWNER_SMITH_CARAVAN = "铁匠商队",
		QUEST_TOWNER_MINER_OREVEIN = "矿脉",
		QUEST_NOTORIOUS_BOUNTY = "恶名悬赏",
	)
	return labels[quest_type] || quest_type
