extends SceneTree
const Rail=preload("res://rail.gd")
const Rooms=preload("res://rooms.gd")
const Tunnel=preload("res://tunnel.gd")
var count=0
func _initialize():
	call_deferred("check")
func check():
	var variants={}
	var hubs=0
	var maps={}
	var tube=Tunnel.new()
	var sample=Rooms.new()
	for seed_id in 512:
		var net=Rail.new()
		net.generate(seed_id)
		var other=Rail.new()
		other.generate(seed_id)
		assert(net.routes==other.routes and net.roles==other.roles and net.dealer==other.dealer)
		variants[net.layout]=true
		assert(net.roles.count(Rail.Role.BATTLE)==2 and net.roles[0]!=Rail.Role.BATTLE)
		assert(net.roles[net.rescue]==Rail.Role.RESCUE and net.rescue!=0)
		assert(0 in net.routes[0] and net.roles.count(Rail.Role.MARKET)==1)
		var seen=[0]
		var edges=[]
		for i in 6:
			for path in net.routes:
				assert(path.size()==4)
				if seen.any(func(s):return s in path):
					for s in path:
						assert(path.count(s)==1)
						if s not in seen:seen.append(s)
		assert(seen.size()==6)
		var time=seed_id*8.437
		var trains={}
		for a in net.positions(time):
			assert(not trains.has(a.id))
			trains[a.id]=a
		assert(trains.size()==net.routes.size()*4)
		for station in 6:
			var lines=net.lines_at(station)
			assert(lines.size()>=1 and lines.size()<=3)
			if lines.size()==3:hubs+=1
			var windows=[]
			for a in net.trains(station,time):
				var b=net.service(a.next,a.line,a.track,a.arrival+Rail.STEP)
				assert(a.id==b.id and b.previous==station and b.arrival==a.arrival+Rail.STEP)
				assert(a.previous==net.service(station,a.line,1-a.track,time).next)
				if a.arrival not in windows:windows.append(a.arrival)
				if a.next>station:edges.append(station*10+a.next)
				tube.network=net
				tube.begin(station,a.line,a.track)
				assert((tube.right if a.track==0 else tube.left)==a.next)
				if station==net.rescue and a.line==net.rescue_line and a.track==0:
					assert(tube.has_shelter())
					tube.begin(a.next,a.line,1)
					assert(tube.has_shelter())
			assert(windows.size()==2 and absf(windows[0]-windows[1])==Rail.STEP)
			if seed_id<32:
				sample.network=net
				var from=Rail.PLATFORMS[lines.back()]
				sample.build(station,Rooms.HALL,from,0,seed_id)
				var ids=sample.spots.map(func(s):return s.id)
				assert(sample.connected() and sample.hall.is_paid(sample.spawn),str([seed_id,station,ids,sample.spawn]))
				assert(("shop_alt" in ids and "dealer" in ids)==(net.roles[station]==Rail.Role.MARKET))
				assert(("contact" in ids)==(net.roles[station] in [Rail.Role.RADIO,Rail.Role.TRADE]))
				for line in 3:assert(("line"+str(line) in ids)==(line in lines))
				for s in sample.spots:
					if s.id.begins_with("line"):
						assert(sample.hall.is_paid(s.pos) and sample.hall.is_paid(s.landing))
						if s.id=="line"+str(lines.back()):assert(s.landing.is_equal_approx(sample.spawn))
						for t in sample.spots:
							if t.id!=s.id and t.id.begins_with("line"):assert(s.pos.distance_to(t.pos)>4.9,str([seed_id,station,s,t]))
					elif s.id in ["shop_alt","dealer","contact"]:assert(sample.hall.zone(s.pos)=="非付费区")
				count+=1
		edges.sort()
		maps[str(edges)]=true
	assert(variants.size()==3 and maps.size()>100 and hubs>0)
	print("PASS 512 networks, ",maps.size()," different track graphs, ",hubs," triple hubs, ",count," concourses")
	quit()
