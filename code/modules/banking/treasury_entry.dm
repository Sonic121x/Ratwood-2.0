/datum/treasury_entry
	var/world_time
	var/kind
	var/from_name
	var/to_name
	var/from_account_id
	var/to_account_id // 自定义修改：保存交易双方的编号，姓名仅作当时的显示快照
	var/amount
	var/currency
	var/reason

/datum/treasury_entry/New(entry_kind, datum/fund/from_fund, datum/fund/to_fund, entry_amount, entry_reason, from_label)
	. = ..()
	world_time = world.time
	kind = entry_kind
	amount = entry_amount
	reason = entry_reason
	from_account_id = from_fund?.account_id
	to_account_id = to_fund?.account_id // 自定义修改：无对应账户的一方保留为空
	from_name = from_fund ? from_fund.get_transaction_name() : (from_label || "void")
	to_name = to_fund ? to_fund.get_transaction_name() : "void" // 自定义修改：固定交易时的户名，兼容职业直接授予头衔
	set_fund_display_names(from_fund, to_fund, from_label)
	currency = from_fund ? from_fund.currency : to_fund?.currency

/datum/treasury_entry/proc/format()
	var/suffix = reason ? "（[get_reason_display()]）" : ""
	switch(kind)
		if("mint")
			return "向[to_fund_label || to_name]入账+[amount][suffix]"
		if("burn")
			return "从[from_fund_label || from_name]扣款-[amount][suffix]"
		if("transfer")
			return "从[from_fund_label || from_name]向[to_fund_label || to_name]转账[amount][suffix]"
	return "[kind == "micro" ? "零星汇款" : kind] [amount][suffix]"
