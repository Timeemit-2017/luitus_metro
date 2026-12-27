extends RefCounted
## The first three ids are also the base opponents used by the weapon preview.
enum { ILLUSION, ENTITY, ENERGY }
const TYPES = ["幻觉", "异常实体", "能量体"]
const BASE = ["rush", "scrap", "arc"]
const TIERS = ["Ⅰ 入门", "Ⅱ 标准", "Ⅲ 危险", "Ⅳ 高危"]
const WINGS = ["monitor", "prism", "window", "nursery", "bell", "winch"]
const ANNEXES = ["pump", "copy", "", "drill", "rime", "tide"]
const CURTAIN_Z = 6.0 # ColdChain / CurtainTrack, buffer room on the +Z side
const RETURN_TIME = 0.50
const LUNGE_RADIUS = 0.85
const LUNGE_SPEED = 18.0
const SHOT_RANGE = 16.0
const SHOT_SPEED = 9.0
const ICE_RADIUS = 2.6

# Entries are shared, read-only definitions. Runtime counters belong to the unit.
const BOOK = {
	"rush": {
		"name":"赶车影", "kind":ILLUSION, "tier":1, "site":"月台、站厅、车厢及出口区域",
		"hp":10, "attack":10, "physical":0, "magic":0, "armor":0,
		"speed":3.5, "reach":4.6, "windup":0.52, "recovery":1.18,
		"skill":"抢门", "tell":"前摇开始时锁定你的位置，随后沿红线扑击。命中造成 10 点伤害，并停止扑击。",
		"counter":"横移到距红线超过 0.85 米的位置。挥击或引导弹命中 1 次即可击倒它。"},
	"scrap": {
		"name":"聚灯兽", "kind":ENTITY, "tier":1, "site":"月台、站厅、车厢及出口区域",
		"hp":20, "attack":10, "physical":0, "magic":75, "armor":0,
		"speed":2.1, "reach":1.65, "windup":0.38, "recovery":0.84, "radius":1.6, "limit":2.35,
		"skill":"砸灯", "tell":"前摇后砸向锁定点。若你在半径 1.6 米的红圈内且距它不超过 2.35 米，受到 10 点伤害。",
		"counter":"后退避开红圈。聚灯兽有 75% 法术抗性，优先用普通子弹造成物理伤害。"},
	"arc": {
		"name":"引弧核", "kind":ENERGY, "tier":2, "site":"月台、站厅及出口区域",
		"hp":40, "attack":20, "physical":50, "magic":0, "armor":0,
		"speed":1.4, "reach":12.0, "windup":0.86, "recovery":1.52,
		"skill":"引弧", "tell":"前摇开始时锁定方向，随后沿红线发射 1 枚射程 16 米的敌弹，命中造成 20 点伤害。",
		"counter":"绕到立柱后或用缓滞场消除敌弹。单独装配引导弹，直击可造成 30 点法术伤害。"},
	"return": {
		"name":"返程影", "kind":ILLUSION, "tier":3, "site":"增援、停电期间的月台、站厅及出口区域",
		"hp":20, "attack":10, "physical":0, "magic":0, "armor":0,
		"speed":3.9, "reach":5.6, "windup":0.56, "recovery":1.60,
		"skill":"折返", "tell":"前摇后沿红线扑击。若已离开起点，再经 0.5 秒前摇扑回起点。每次命中造成 10 点伤害。",
		"counter":"横移避开首次扑击，等回扑结束后再穿过原路线。也可在回扑前摇期间击中它，打断回扑。"},
	"gate": {
		"name":"闸翼兽", "kind":ENTITY, "tier":3, "site":"增援、停电期间或由成壳核聚合",
		"hp":40, "attack":20, "physical":0, "magic":60, "armor":10,
		"speed":1.9, "reach":2.1, "windup":0.74, "recovery":1.35, "radius":1.9, "limit":2.8,
		"skill":"合闸", "tell":"前摇期间失去 10 点固定减伤。闸翼合拢时，若你在红圈内且距它不超过 2.8 米，受到 20 点伤害。",
		"counter":"闸翼兽的物理抗性为 0%。移出半径 1.9 米的红圈，趁前摇用普通子弹打断合闸。"},
	"shell": {
		"name":"成壳核", "kind":ENERGY, "tier":4, "site":"停电期间的月台与站厅",
		"hp":40, "attack":20, "physical":50, "magic":0, "armor":0,
		"speed":1.6, "reach":11.0, "windup":0.95, "recovery":1.75,
		"skill":"集铁", "tell":"前摇后沿红线发射 1 枚敌弹，命中造成 20 点伤害。射出第 2 枚时聚合为闸翼兽，保留剩余生命。",
		"counter":"用引导弹打断射击前摇。消除敌弹无法阻止聚合，聚合后改用普通子弹造成物理伤害。"},
	"monitor": {
		"name":"监屏影", "kind":ILLUSION, "tier":2, "site":"望海台  /  A 口 · 旧监控室",
		"hp":20, "attack":10, "physical":0, "magic":0, "armor":0,
		"speed":3.2, "reach":8.0, "windup":0.78, "recovery":1.4,
		"skill":"全屏追焦", "tell":"通电时发动距离为 8 米，断电时缩至 4.6 米。前摇后沿红线扑击，命中造成 10 点伤害。",
		"counter":"通电时留出横移空间。红线出现后向侧面躲避，或在前摇期间击中监屏影，打断扑击。"},
	"pump": {
		"name":"逆压阀", "kind":ENTITY, "tier":2, "site":"望海台  /  B 口 · 排水泵站",
		"hp":30, "attack":10, "physical":0, "magic":50, "armor":0,
		"speed":2.2, "reach":1.9, "windup":0.6, "recovery":1.25, "radius":1.6, "limit":2.35,
		"skill":"泄压", "tell":"前摇后砸向半径 1.6 米的红圈。命中造成 10 点伤害，并将你向外击退最多 2.4 米。",
		"counter":"退到距逆压阀超过 2.35 米的位置，或横向冲刺离开红圈。背靠泵体可缩短击退距离。"},
	"prism": {
		"name":"分光核", "kind":ENERGY, "tier":3, "site":"研究中心  /  A 口 · 海洋实验室",
		"hp":40, "attack":20, "physical":50, "magic":0, "armor":0,
		"speed":1.3, "reach":11.0, "windup":1.05, "recovery":1.9,
		"skill":"三棱镜", "tell":"前摇后沿红线同时发射 3 枚敌弹，相邻弹道夹角为 18°。命中造成 20 点伤害。",
		"counter":"拉开距离后站在相邻红线之间。距离太近时，施放缓滞场拦截 3 枚敌弹。"},
	"copy": {
		"name":"复写员", "kind":ILLUSION, "tier":3, "site":"研究中心  /  B 口 · 地下资料库",
		"hp":20, "attack":10, "physical":0, "magic":0, "armor":0,
		"speed":3.4, "reach":5.0, "windup":0.63, "recovery":1.9,
		"skill":"复写", "tell":"前摇后扑向锁定点，起扑时在该处留印。印记延迟 1.45 秒生效，半径 1.6 米。每次命中造成 10 点伤害。",
		"counter":"横移避开扑击，等复写印消失后再返回。起扑后打断扑击仍会留下印记，击倒复写员可清除印记。"},
	"window": {
		"name":"橱窗影", "kind":ILLUSION, "tier":2, "site":"星湖里  /  A 口 · 地下商场",
		"hp":10, "attack":10, "physical":0, "magic":0, "armor":0,
		"speed":1.2, "reach":4.2, "windup":0.56, "recovery":1.35,
		"skill":"偷步", "tell":"你背对它时，它的基础移速从 1.2 米/秒升至 4.8 米/秒。前摇后沿红线扑击，命中造成 10 点伤害。",
		"counter":"持枪时瞄准它，持锤时朝它移动，都能阻止它加速。红线出现后再横移躲避。"},
	"nursery": {
		"name":"育苗架", "kind":ENTITY, "tier":3, "site":"白石公园  /  A 口 · 公园温室",
		"hp":30, "attack":10, "physical":0, "magic":50, "armor":0,
		"speed":1.8, "reach":1.8, "windup":0.65, "recovery":2.1, "radius":1.6, "limit":2.35,
		"skill":"喷灌", "tell":"前摇后砸击红圈并在脚下留下绿圈。砸击命中造成 10 点伤害。1.8 秒后，圈内无遮挡的其他怪物各恢复 10 点生命。",
		"counter":"砸击落空也会触发喷灌。击倒育苗架可清除绿圈，也可把受伤的怪物引出半径 4 米的绿圈。"},
	"drill": {
		"name":"落锤", "kind":ENTITY, "tier":3, "site":"白石公园  /  B 口 · 勘探竖井",
		"hp":40, "attack":20, "physical":0, "magic":50, "armor":0,
		"speed":1.7, "reach":7.0, "windup":1.10, "recovery":1.8, "radius":2.2,
		"skill":"钻落", "tell":"前摇开始时锁定你的位置。钻头落下时，若你在落点半径 2.2 米内，受到 20 点伤害。",
		"counter":"看到红圈就向圈外冲刺。让落锤处于缓滞场内可延长前摇，但缓滞场无法拦截钻头。"},
	"bell": {
		"name":"分诊铃", "kind":ENERGY, "tier":3, "site":"市立医院  /  A 口 · 急诊药房",
		"hp":30, "attack":20, "physical":50, "magic":0, "armor":0,
		"speed":1.5, "reach":10.0, "windup":0.96, "recovery":1.8,
		"skill":"叫号", "tell":"前摇后沿红线发射 1 枚敌弹。命中造成 20 点伤害并扣除 1 点技力，技力最低降至 0 点。",
		"counter":"用缓滞场消除敌弹。单独装配引导弹，直击可造成 30 点法术伤害，足以击倒分诊铃。"},
	"rime": {
		"name":"霜柜", "kind":ENTITY, "tier":3, "site":"市立医院  /  B 口 · 地下冷库",
		"hp":40, "attack":10, "physical":0, "magic":50, "armor":10,
		"speed":1.8, "reach":2.1, "windup":0.8, "recovery":1.6, "radius":1.9, "limit":2.8,
		"skill":"排霜", "tell":"前摇后砸击红圈，命中造成 10 点伤害。落点在隔冷帘内时，周围 2.6 米内结霜 4 秒，步行和疾跑减速 40%。",
		"counter":"前摇期间固定减伤失效，可趁机打断砸击。冰面不会延伸到帘外，冲刺不受冰面减速影响。"},
	"winch": {
		"name":"吊索团", "kind":ENTITY, "tier":3, "site":"旧港口  /  A 口 · 港区货场",
		"hp":40, "attack":10, "physical":0, "magic":50, "armor":10,
		"speed":2.0, "reach":5.5, "windup":0.85, "recovery":1.55, "radius":1.35,
		"skill":"收缆", "tell":"前摇后向锁定点抛钩，攻击半径为 1.35 米。命中造成 10 点伤害，并将你向回拉最多 2.5 米。",
		"counter":"横移出红圈或绕到货箱后。前摇期间固定减伤失效，可用普通子弹打断收缆。"},
	"tide": {
		"name":"潮汐核", "kind":ENERGY, "tier":4, "site":"旧港口  /  B 口 · 海水渔场",
		"hp":40, "attack":20, "physical":50, "magic":0, "armor":0,
		"speed":1.6, "reach":12.0, "windup":0.88, "recovery":1.35,
		"skill":"分潮", "tell":"前摇后交替发射双弹和单弹。首轮向左右各偏 16°，下轮沿中线发射。命中造成 20 点伤害。",
		"counter":"拉开距离，双线时留在两条红线中间，单线时横移。近身时用缓滞场消除敌弹。"},
}

static func reach(m:Dictionary, powered:bool) -> float:
	if m.species=="monitor" and not powered: return 4.6
	return m.spec.reach

static func speed(m:Dictionary, facing:Vector3, to_player:Vector3) -> float:
	if m.species=="window" and facing.dot(to_player)>0: return 4.8
	return m.spec.speed

static func shot_angles(m:Dictionary) -> Array:
	if m.species=="prism": return [-18,0,18]
	if m.species=="tide" and m.casts%2==0: return [-16,16]
	return [0]

static func armor(target:Dictionary) -> int:
	if target.get("windup",0.0)>0: return 0
	return target.get("spec",{}).get("armor",0)
