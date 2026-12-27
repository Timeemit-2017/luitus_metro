extends RefCounted
## Only Market.RELICS can be dealt by a counter. The remaining designs are
## readable in the guide without entering the draw pool or the player's bag.
const Market=preload("res://market.gd")
const GROUPS={"A":"战斗加强","B":"生存助力","C":"商业规划","I":"信息获取","X":"特殊道具"}
const PREVIEWS={
	"A5":{"name":"发车铜哨","icon":preload("res://ui/collectibles/a5_whistle.png"),
		"tip":"列车进站前 30 秒至关门期间，首次有效震荡返还 1 点技力。每站每阶段一次。"},
	"B1":{"name":"互助站红袖章","icon":preload("res://ui/collectibles/b1_armband.png"),
		"tip":"清区、清站或使用随身急救包时，溢出至少 1 点治疗可转为 1 点护盾。最多一层，跨站保留。"},
	"B3":{"name":"巡线安全钩","icon":preload("res://ui/collectibles/b3_carabiner.png"),
		"tip":"每条隧道首次被列车撞到，伤害从 2 降至 1，落在同侧最近的安全步道。"},
	"B4":{"name":"磨白的吊环","icon":preload("res://ui/collectibles/b4_strap.png"),
		"tip":"乘车至少一站后下车，15 秒内第一次冲刺免体力，力竭时也能使用。"},
	"C2":{"name":"电芯回收匣","icon":preload("res://ui/collectibles/c2_cell_case.png"),
		"tip":"每站一次，可在柜台用 4 枚强击电芯抵扣 2 金币。单笔至少实付 1 金币。"},
	"C3":{"name":"换乘小票","icon":preload("res://ui/collectibles/c3_transfer_ticket.png"),
		"tip":"单笔实付满 3 金币，获得一张仅在其他站可用的 2 金币抵扣票。最多持有一张。"},
	"C4":{"name":"巡线里程簿","icon":preload("res://ui/collectibles/c4_logbook.png"),
		"tip":"徒步穿过隧道，途中领过至少一间未搜检修室的补给，从另一端登上月台可获 3 金币。每个区间一次。"},
	"I1":{"name":"站长的旧怀表","icon":preload("res://ui/collectibles/i1_pocket_watch.png"),
		"tip":"在行车图标记本站一班车。距关门时间扣除步行回黄线的时间和 3 秒后，余量首次降到 10 秒时提醒。"},
	"I2":{"name":"值班室监视器","icon":preload("res://ui/collectibles/i2_monitor.png"),
		"tip":"行车图按类别显示本站各区余敌数量，单列尚未现身的伏兵，并显示未清区域的芯片种类。"},
	"I3":{"name":"断线的单边耳麦","icon":preload("res://ui/collectibles/i3_headset.png"),
		"tip":"在月台或车上听到相邻站的求助和交换条件。处理过的求助自动静音。"},
	"I4":{"name":"复写货单","icon":preload("res://ui/collectibles/i4_waybill.png"),
		"tip":"行车图显示相邻站各柜台的装备、藏品、标价和售罄状态。持有折扣时显示最低实付价。"},
	"I5":{"name":"检修手电","icon":preload("res://ui/collectibles/i5_flashlight.png"),
		"tip":"在月台黄线查看该方向未搜检修室的数量、最近一扇门的距离和方位。在隧道里指向前方下一扇未搜门。"},
	"X1":{"name":"空白调拨签","icon":preload("res://ui/collectibles/x1_transfer_tag.png"),
		"tip":"在行车图中为本站一个未清的有敌区指定 Q、F 或 R 芯片。发放时消耗调拨签，换阶段取消标记并保留签。"},
	"X2":{"name":"司机室药箱封条","icon":preload("res://ui/collectibles/x2_medical_seal.png"),
		"tip":"在安全车厢的整理台放弃本车尚未使用的免费治疗，改取 1 个随身急救包。满血也能带走。"},
	"X3":{"name":"泛黄的《流特斯日报》","short":"流特斯日报","icon":preload("res://ui/collectibles/x3_newspaper.png"),
		"tip":"首次交谈时出示报纸。守台人给应答频率和 1 个急救包，搬运工给 1 个急救包和 3 金币。只能选一人。"},
	"X4":{"name":"一小管悬冰","icon":preload("res://ui/collectibles/x4_ice_vial.png"),
		"tip":"在行车图预选 Q 或 F。技力耗尽且生命至少为 2 时，下一次有效施放消耗 1 点生命代替技力。"},
	"X5":{"name":"检修室双联钥匙","icon":preload("res://ui/collectibles/x5_keys.png"),
		"tip":"打开一个未搜过的检修补给箱时，从原有的三份补给中选两份不同的物资。"}
}
const HINTS={
	"A1":"等能量体的红线锁定，再按 F 拦截来弹。攒下的电芯可以留给双路转接头。",
	"A2":"引导弹打中满血引弧核后还差 1 点。带上电芯，就能省下第二枪。",
	"A3":"等一群敌人靠拢，先敲断最早抬手的那只。长柄能让你站得更远。",
	"A4":"先按 F 放缓滞场，等敌人走进来再按 Q。两次施放共需 2 点技力。",
	"A5":"看准列车进站的时刻再放震荡。即使换乘站有两班车同时到站，也只返还一次技力。",
	"B1":"林玉芝在满血时清区，也可以把战地救护的治疗转成护盾。",
	"B2":"26 点体力正好够冲刺一次。清区前可以先用疾跑拉开距离。",
	"B3":"从隧道另一端折返也不会重置保护。过轨前仍要留意来车。",
	"B4":"下车后冲到敌人身侧，用维修锤打断预警。原地上下车不会获得免费冲刺。",
	"B5":"给自己留一个随身急救包。车厢整理台的免费治疗无法代替它。",
	"C1":"多线换乘站的月台分别计数。买下计件单后，可以沿楼梯依次清理。",
	"C2":"若只剩 4 枚电芯，双路转接头补一次伤害就会让你错过这笔折扣。",
	"C3":"在本站买完补给，留着小票去下一站买装备。用复写货单可以提前比较柜台。",
	"C4":"刚错过列车时，先用检修手电确认前方还有未搜过的房间，再决定是否步行。",
	"C5":"同一站同一阶段只加价一次。可换一站继续收集满级技能的重复芯片。",
	"I1":"离开月台探索前先标记要搭的车。绕路、交火都会吃掉赶车的余量。",
	"I2":"想靠司机的尖嘴钳收集电芯，可以先找有能量体的区域。",
	"I3":"听到搬运工需要急救包时，可以先留一包，换乘后再与他交易。",
	"I4":"看清货物后再决定是否出闸。查看货单不会替你预订或购买商品。",
	"I5":"同一站的不同线路通往不同区间。先核对方向，再沿步道寻找检修门。",
	"X1":"可以把芯片留给还没满级的修复，也可以拨给满级技能，配合旧芯片收购单换钱。",
	"X2":"直接治疗和打包带走只能选一项。带走的急救包能配合快拆扣抵挡致命伤。",
	"X3":"交给守台人能拿到广播所需的频率。若已解决广播问题，可留给搬运工换金币。",
	"X4":"技力足够、技能冷却中或没有有效目标都不会用掉它。代价直接扣生命，护盾不能抵挡。",
	"X5":"一次拿走两份，箱子随即清空。可以同时拿药包和电芯，放弃这次的装备。"
}

static func all_entries() -> Dictionary:
	var catalog=PREVIEWS.duplicate()
	catalog.merge(Market.RELICS,true)
	catalog.sort()
	return catalog
