/// 只在需要补入阿瓦利时复制名单，保留空名单的含义和暗影裔等已有条目。
/proc/z121_avali_mirror_races(list/races)
	if(!length(races) || !(/datum/species/anthromorph in races) || (/datum/species/avali in races))
		return races
	return races + list(/datum/species/avali)

/// 地图会替换职业名单，每次重建后再同步各分配入口直接读取的名单。
/datum/controller/subsystem/job/SetupOccupations(faction = "Station")
	. = ..()
	if(!.)
		return
	for(var/datum/job/job as anything in occupations)
		job.allowed_races = z121_avali_mirror_races(job.allowed_races)
		job.disallowed_races = z121_avali_mirror_races(job.disallowed_races)

/// 在实例创建时同步，临时进阶职业、职业百科和选职界面共用同一份名单。
/datum/advclass/New()
	. = ..()
	allowed_races = z121_avali_mirror_races(allowed_races)
	disallowed_races = z121_avali_mirror_races(disallowed_races)

/// 衣物在种族检查返回后才检查 allowed_race。只补齐这件衣物的穿戴名单。
/datum/species/avali/can_equip(obj/item/I, slot, disable_warning, mob/living/carbon/human/H, bypass_equip_delay_self = FALSE)
	. = ..()
	if(. && istype(I, /obj/item/clothing) && (I.slot_flags & slotdefine2slotbit(slot)))
		var/obj/item/clothing/garment = I
		garment.allowed_race = z121_avali_mirror_races(garment.allowed_race)
