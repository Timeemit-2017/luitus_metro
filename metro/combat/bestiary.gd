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
		"hp":1, "attack":1, "physical":0, "magic":0, "armor":0,
		"speed":3.5, "reach":4.6, "windup":0.52, "recovery":1.18,
		"skill":"抢门", "tell":"它只记得车门合拢前，你站过的那个位置。",
		"counter":"横移让出整条扑击路线。免费攻击就能击散它。"},
	"scrap": {
		"name":"聚灯兽", "kind":ENTITY, "tier":1, "site":"月台、站厅、车厢及出口区域",
		"hp":2, "attack":1, "physical":0, "magic":75, "armor":0,
		"speed":2.1, "reach":1.65, "windup":0.38, "recovery":0.84, "radius":1.6, "limit":2.35,
		"skill":"砸灯", "tell":"信号灯与折断的支架聚成拳头，朝红圈砸下。",
		"counter":"退开再挥锤。普通子弹可以一击拆掉支架。"},
	"arc": {
		"name":"引弧核", "kind":ENERGY, "tier":2, "site":"月台、站厅及出口区域",
		"hp":4, "attack":2, "physical":50, "magic":0, "armor":0,
		"speed":1.4, "reach":12.0, "windup":0.86, "recovery":1.52,
		"skill":"引弧", "tell":"金属碎片还没合拢，电弧已沿锁定线射出。",
		"counter":"绕柱或开 F 消弹。两发引导弹或一发信息弹即可击散。"},
	"return": {
		"name":"返程影", "kind":ILLUSION, "tier":3, "site":"增援、停电期间的月台、站厅及出口区域",
		"hp":2, "attack":1, "physical":0, "magic":0, "armor":0,
		"speed":3.9, "reach":5.6, "windup":0.56, "recovery":1.60,
		"skill":"折返", "tell":"扑出后停顿半秒，循原路再次扑回起点。",
		"counter":"等第二条线消失再切回中路，也可以在停顿时打断。"},
	"gate": {
		"name":"闸翼兽", "kind":ENTITY, "tier":3, "site":"增援、停电期间或由成壳核聚合",
		"hp":4, "attack":2, "physical":0, "magic":60, "armor":1,
		"speed":1.9, "reach":2.1, "windup":0.74, "recovery":1.35, "radius":1.9, "limit":2.8,
		"skill":"合闸", "tell":"两块闸翼张开，露出连接处，随后向红圈合拢。",
		"counter":"翼板张开时开火，普通子弹伤害从 2 提到 3。"},
	"shell": {
		"name":"成壳核", "kind":ENERGY, "tier":4, "site":"停电期间的月台与站厅",
		"hp":4, "attack":2, "physical":50, "magic":0, "armor":0,
		"speed":1.6, "reach":11.0, "windup":0.95, "recovery":1.75,
		"skill":"集铁", "tell":"射出第二弹时，聚拢闸翼变成闸翼兽，保留剩余生命。",
		"counter":"消弹不能阻止聚合。趁蓄势用引导弹打断，成壳后改用物理。"},
	"monitor": {
		"name":"监屏影", "kind":ILLUSION, "tier":2, "site":"望海台  /  A 口 · 旧监控室",
		"hp":2, "attack":1, "physical":0, "magic":0, "armor":0,
		"speed":3.2, "reach":8.0, "windup":0.78, "recovery":1.4,
		"skill":"全屏追焦", "tell":"十二块监屏通电时，画面里的影子能从 8 米处扑来。",
		"counter":"断电时起扑距离缩至 4.6 米。来电后等锁线再横移。"},
	"pump": {
		"name":"逆压阀", "kind":ENTITY, "tier":2, "site":"望海台  /  B 口 · 排水泵站",
		"hp":3, "attack":1, "physical":0, "magic":50, "armor":0,
		"speed":2.2, "reach":1.9, "windup":0.6, "recovery":1.25, "radius":1.6, "limit":2.35,
		"skill":"泄压", "tell":"阀盖砸中时水压骤升，把人向外推开 2.4 米。",
		"counter":"背靠泵体能缩短位移。不要背向另一名敌人。"},
	"prism": {
		"name":"分光核", "kind":ENERGY, "tier":3, "site":"研究中心  /  A 口 · 海洋实验室",
		"hp":4, "attack":2, "physical":50, "magic":0, "armor":0,
		"speed":1.3, "reach":11.0, "windup":1.05, "recovery":1.9,
		"skill":"三棱镜", "tell":"样品棱镜把一束弧光分成三束，相邻射线夹角 18°。",
		"counter":"远处从线间穿过。近身时用 F 拦下三颗弹。"},
	"copy": {
		"name":"复写员", "kind":ILLUSION, "tier":3, "site":"研究中心  /  B 口 · 地下资料库",
		"hp":2, "attack":1, "physical":0, "magic":0, "armor":0,
		"speed":3.4, "reach":5.0, "windup":0.63, "recovery":1.9,
		"skill":"复写", "tell":"起扑时把落点复写一份，1.45 秒后在原地再攻击一次。",
		"counter":"留意半径 1.6 米的复写印。击散它能立即消除印记。"},
	"window": {
		"name":"橱窗影", "kind":ILLUSION, "tier":2, "site":"星湖里  /  A 口 · 地下商场",
		"hp":1, "attack":1, "physical":0, "magic":0, "armor":0,
		"speed":1.2, "reach":4.2, "windup":0.56, "recovery":1.35,
		"skill":"偷步", "tell":"橱窗里的倒影趁你背对时加速，移速从 1.2 升至 4.8。",
		"counter":"持枪把准星转向它。持锤朝它迈一步就能让它慢下来。"},
	"nursery": {
		"name":"育苗架", "kind":ENTITY, "tier":3, "site":"白石公园  /  A 口 · 公园温室",
		"hp":3, "attack":1, "physical":0, "magic":50, "armor":0,
		"speed":1.8, "reach":1.8, "windup":0.65, "recovery":2.1, "radius":1.6, "limit":2.35,
		"skill":"喷灌", "tell":"出拳后喷灌。1.8 秒后为 4 米内无遮挡的其他怪物回血 1。",
		"counter":"先拆架子，或把受伤的怪物引出绿圈。"},
	"drill": {
		"name":"落锤", "kind":ENTITY, "tier":3, "site":"白石公园  /  B 口 · 勘探竖井",
		"hp":4, "attack":2, "physical":0, "magic":50, "armor":0,
		"speed":1.7, "reach":7.0, "windup":1.10, "recovery":1.8, "radius":2.2,
		"skill":"钻落", "tell":"卷扬机将钻头吊到旧落点上方，砸击半径 2.2 米。",
		"counter":"红圈一亮就走。缓滞场能延长前摇，挡不住钻头。"},
	"bell": {
		"name":"分诊铃", "kind":ENERGY, "tier":3, "site":"市立医院  /  A 口 · 急诊药房",
		"hp":3, "attack":2, "physical":50, "magic":0, "armor":0,
		"speed":1.5, "reach":10.0, "windup":0.96, "recovery":1.8,
		"skill":"叫号", "tell":"叫号声聚成单弹。命中还会扣除 1 点技力，最低为零。",
		"counter":"先把技力用在 F 上，或用一发免费的引导弹击散它。"},
	"rime": {
		"name":"霜柜", "kind":ENTITY, "tier":3, "site":"市立医院  /  B 口 · 地下冷库",
		"hp":4, "attack":1, "physical":0, "magic":50, "armor":1,
		"speed":1.8, "reach":2.1, "windup":0.8, "recovery":1.6, "radius":1.9, "limit":2.8,
		"skill":"排霜", "tell":"柜门砸在帘内会结霜 4 秒，冰面上走跑速度降至 60%。",
		"counter":"把落点引到帘外缓冲间，或冲刺穿过冰面。开门时卸甲。"},
	"winch": {
		"name":"吊索团", "kind":ENTITY, "tier":3, "site":"旧港口  /  A 口 · 港区货场",
		"hp":4, "attack":1, "physical":0, "magic":50, "armor":1,
		"speed":2.0, "reach":5.5, "windup":0.85, "recovery":1.55, "radius":1.35,
		"skill":"收缆", "tell":"吊钩砸向旧落点，勾中的人被拉向卷筒，最多移动 2.5 米。",
		"counter":"横穿装卸通道避钩。货箱能隔开吊钩与人。"},
	"tide": {
		"name":"潮汐核", "kind":ENERGY, "tier":4, "site":"旧港口  /  B 口 · 海水渔场",
		"hp":4, "attack":2, "physical":50, "magic":0, "armor":0,
		"speed":1.6, "reach":12.0, "windup":0.88, "recovery":1.35,
		"skill":"分潮", "tell":"首轮沿两侧各偏 16° 放电，下轮只打中路，之后交替。",
		"counter":"远处双线走中间，单线往侧面躲。近处两弹会合，及时开 F。"},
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
