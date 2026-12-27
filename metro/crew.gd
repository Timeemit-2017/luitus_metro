extends RefCounted
## Stable indices shared by local selection and per-actor combat snapshots.
enum Member { XU, LIN, YUZHI }
const SPRINT_COST = 16.0
const CLEAR_HEAL = 10
const ROLES = [
	{"name":"徐晋晨","role":"返乡学生","skill":"长跑健将","color":Color("ffb651"),
	"description":"疾跑消耗的体力减半。","detail":"每秒消耗 8 点体力，冲刺消耗不变。"},
	{"name":"林司机","role":"地铁司机","skill":"制动回收","color":Color("7adcfb"),
	"description":"每击倒 2 名敌人，恢复 1 点技力。","detail":"所有武器和技能均可触发，满额不储存。"},
	{"name":"林玉芝","role":"互助站志愿者","skill":"战地救护","color":Color("83e3bd"),
	"description":"清空一个站内区域，恢复最多 %d 点生命。"%CLEAR_HEAL,"detail":"击倒该区最后一名敌人时生效。"}
]
const WEAPONS = ["hammer","gun"]
const WEAPON_NAMES = ["维修锤","力场枪"]

static func sprint_rate(member:int) -> float:
	return SPRINT_COST*0.5 if member==Member.XU else SPRINT_COST
