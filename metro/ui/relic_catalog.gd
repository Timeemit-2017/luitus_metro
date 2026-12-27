extends RefCounted
## Only Market.RELICS can be dealt by a counter. The remaining designs are
## readable in the guide without entering the draw pool or the player's bag.
const Market=preload("res://market.gd")
const GROUPS={"A":"战斗加强","B":"生存助力","C":"商业规划","I":"信息获取","X":"特殊道具"}
const PREVIEWS={
	"A5":{"name":"发车铜哨","icon":preload("res://ui/collectibles/a5_whistle.png"),
		"tip":"列车进站前 30 秒至关门期间，首次成功施放震荡后返还 1 点技力。每站每个夜班阶段限一次。"},
	"B1":{"name":"互助站红袖章","icon":preload("res://ui/collectibles/b1_armband.png"),
		"tip":"清区、清站或使用随身急救包时，若治疗溢出至少 10 点，获得 10 点护盾。最多 1 层，跨站保留。"},
	"B3":{"name":"巡线安全钩","icon":preload("res://ui/collectibles/b3_carabiner.png"),
		"tip":"在每条隧道中首次被列车撞击时，伤害从 20 点降至 10 点，并落在同侧最近的安全步道上。"},
	"B4":{"name":"磨白的吊环","icon":preload("res://ui/collectibles/b4_strap.png"),
		"tip":"乘车至少一站并下车后，15 秒内的首次冲刺不消耗体力。力竭时也可触发。"},
	"C2":{"name":"电芯回收匣","icon":preload("res://ui/collectibles/c2_cell_case.png"),
		"tip":"在柜台用 4 枚强击电芯抵扣 2 金币，每笔至少实付 1 金币。每站限一次。"},
	"C3":{"name":"换乘小票","icon":preload("res://ui/collectibles/c3_transfer_ticket.png"),
		"tip":"单笔实付满 3 金币时，获得 1 张仅在其他站可用的 2 金币抵扣票。最多持有 1 张。"},
	"C4":{"name":"巡线里程簿","icon":preload("res://ui/collectibles/c4_logbook.png"),
		"tip":"徒步穿过隧道，途中领取至少 1 间未搜检修室的补给，从另一端登上月台时获得 3 金币。每区间限一次。"},
	"I1":{"name":"站长的旧怀表","icon":preload("res://ui/collectibles/i1_pocket_watch.png"),
		"tip":"在行车图标记本站一班列车。距关门时间扣除步行至黄线的时间和 3 秒后，余量首次降至 10 秒时提醒。"},
	"I2":{"name":"值班室监视器","icon":preload("res://ui/collectibles/i2_monitor.png"),
		"tip":"行车图按类别显示本站各区剩余敌人数，单列未现身的伏兵，并显示未清区域的技能芯片种类。"},
	"I3":{"name":"断线的单边耳麦","icon":preload("res://ui/collectibles/i3_headset.png"),
		"tip":"在月台或车厢内听取相邻站的求助和交易内容。已处理的求助自动静音。"},
	"I4":{"name":"复写货单","icon":preload("res://ui/collectibles/i4_waybill.png"),
		"tip":"行车图显示相邻站各柜台的装备、藏品、标价和售罄状态。持有折扣时显示最低实付价。"},
	"I5":{"name":"检修手电","icon":preload("res://ui/collectibles/i5_flashlight.png"),
		"tip":"在月台黄线查看前方未搜检修室的数量，以及最近一扇门的距离和方位。进入隧道后指向前方下一扇未搜门。"},
	"X1":{"name":"空白调拨签","icon":preload("res://ui/collectibles/x1_transfer_tag.png"),
		"tip":"在行车图为本站一个有敌人的区域指定 Q、F 或 R 技能芯片。发放时消耗调拨签，切换夜班阶段时取消标记并保留签。"},
	"X2":{"name":"司机室药箱封条","icon":preload("res://ui/collectibles/x2_medical_seal.png"),
		"tip":"在安全车厢的整理台放弃本车尚未使用的免费治疗，改取 1 个随身急救包。生命已满时也可领取。"},
	"X3":{"name":"泛黄的《流特斯日报》","short":"流特斯日报","icon":preload("res://ui/collectibles/x3_newspaper.png"),
		"tip":"首次交谈时出示报纸。守台人交付应答频率和 1 个随身急救包，搬运工交付 1 个随身急救包和 3 金币。限选一人。"},
	"X4":{"name":"一小管悬冰","icon":preload("res://ui/collectibles/x4_ice_vial.png"),
		"tip":"在行车图预选 Q 或 F。技力为 0 且生命至少为 20 点时，下次成功施放所选技能会消耗 10 点生命代替技力。"},
	"X5":{"name":"检修室双联钥匙","icon":preload("res://ui/collectibles/x5_keys.png"),
		"tip":"打开未搜过的检修室补给箱时，从原有的 3 份补给中选择 2 份不同的物资。"}
}
const HINTS={
	"A1":"若首枚敌弹来自已提供过电芯的敌人，本次缓滞场无法再提供强击电芯。",
	"A2":"引导弹直击满血引弧核可造成 30 点法术伤害，余下 10 点由电芯补足。溅射不触发。",
	"A3":"同时打断多个敌人时，以被打断的敌人中距你最近的一个为中心。",
	"A4":"先按 F 放置缓滞场，再按 Q 施放震荡。两次施放共消耗 2 点技力。",
	"A5":"即使两班车同时进站，也只返还 1 点技力。",
	"B1":"林玉芝在满血时清区，也可将战地救护的溢出治疗转为护盾。",
	"B2":"26 点体力正好够冲刺一次。清区前可先疾跑拉开距离。",
	"B3":"从另一端折返不会重置保护次数。可在行车图查看列车位置。",
	"B4":"下车后可冲刺接近敌人，用维修锤打断前摇。原地上下车无法触发。",
	"B5":"列车撞击也能触发。需持有随身急救包，车厢整理台的免费治疗无法替代。",
	"C1":"换乘站的各个月台分别计数。切换夜班阶段后，重复清理同一区域不增加进度。",
	"C2":"只剩 4 枚强击电芯时，触发双路转接头会使电芯数量不足以抵扣。",
	"C3":"可在本站购买补给，下一站再用小票购买装备。用复写货单可提前比较柜台。",
	"C4":"先用检修手电确认前方还有未搜过的检修室，再决定是否步行。",
	"C5":"同站同阶段再次获得重复技能芯片时，只能换取 1 金币。",
	"I1":"离开月台前先标记列车。绕路和交战都会缩短剩余时间。",
	"I2":"持有司机的尖嘴钳时，可优先前往有能量体的区域收集强击电芯。",
	"I3":"听到搬运工的求助后，可保留 1 个随身急救包，到站后与他交易。",
	"I4":"查看货单不会预订或购买商品，仍需前往对应柜台。",
	"I5":"同一站的不同线路通往不同区间。先核对方向，再沿步道寻找检修室。",
	"X1":"指定应急修复可提高治疗量。指定满级技能则可配合旧芯片收购单换取金币。",
	"X2":"直接恢复最多 20 点生命和打包带走只能选一项。随身急救包可配合快拆扣抵挡致命伤害。",
	"X3":"守台人提供广播所需的频率。已有频率时，可把报纸留给搬运工。",
	"X4":"技力足够、技能冷却中或震荡没有目标时均不消耗。扣除生命会跳过护盾，也不会触发快拆扣。",
	"X5":"可以同时领取随身急救包和强击电芯。选择后补给箱清空，折返也无法再次领取。"
}

static func all_entries() -> Dictionary:
	var catalog=PREVIEWS.duplicate()
	catalog.merge(Market.RELICS,true)
	catalog.sort()
	return catalog
