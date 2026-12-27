extends RefCounted

# Mount details to the final, randomized footprint. All rails, vents and straps
# in a room share two MultiMeshes. They never consume the run's random stream.
const DARK="151b23"
const STEEL="65747a"
const PAINT="3a5158"
const BRASS="c38343"
const IVORY="bfc1ae"
var bins=[[],[]]
var anchor=Vector3.ZERO
var turned=false

func box(x,y,z,w,h,d,c,lit=false):
	var local=Vector3(x,y,z)
	var size=Vector3(w,h,d)
	if turned:
		local=Vector3(-z,y,x)
		size=Vector3(d,h,w)
	bins[int(lit)].append([Transform3D(Basis.from_scale(size),anchor+local),Color(c)])

func flush(parent):
	for i in 2:
		var elements=bins[i]
		if elements.is_empty():continue
		var group=MultiMeshInstance3D.new()
		group.name="IndicatorLights" if i else "Fittings"
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_colors=true
		mesh.mesh=BoxMesh.new()
		mesh.instance_count=elements.size()
		for j in elements.size():
			mesh.set_instance_transform(j,elements[j][0])
			mesh.set_instance_color(j,elements[j][1])
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=0.64
		if i==1:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		group.material_override=mat
		group.multimesh=mesh
		group.layers=3
		parent.add_child(group)
		elements.clear()

func populate(parent,plan):
	for b in plan.obstacles:
		anchor=Vector3(b[0],0,b[1])
		turned=b[3]>b[2]
		var w=maxf(b[2],b[3])
		var d=minf(b[2],b[3])
		var h=b[4]
		var item=b[5]
		if item=="中庭":continue
		for side in [-1,1]:
			box(0,0.13,side*d*0.5,w,0.25,0.075,DARK)
			box(0,h,side*(d*0.5-0.05),w,0.084,0.112,STEEL)
			box(side*(w*0.5-0.047),h,0,0.096,0.11,d,PAINT)
		if item=="安检机":
			# Rollers, scanner hood, rubber strips and a status light.
			box(0,h+0.83,0,1.99,1.64,d+0.04,"517585")
			for s in [-1,1]:
				box(s*1.01,h+0.69,0,0.075,1.15,d-0.42,DARK)
				for i in 9:
					box(s*1.06,h+0.72,-0.73+i*0.18,0.056,0.91,0.144,"243039")
				box(s*0.67,h+1.69,0,0.08,0.081,1.92,"f4a040",true)
				for i in 6:box(s*(1.14+i*0.185),h+0.056,0,0.112,0.064,d*0.82,STEEL)
				box(0,h+0.82,s*d*0.51,1.58,0.77,0.09,PAINT)
				for j in 4:box(0,h+0.58+j*0.12,s*d*0.54,1.2,0.053,0.046,DARK)
			box(0,h+1.73,0,0.39,0.12,0.52,"74dfc2",true)
		elif item=="探测门":
			for s in [-1,1]:
				box(0,h*0.47,s*d*0.5,0.11,h*0.78,0.046,"66b8b7",true)
				for k in 3:box(s*w*0.51,2.31+k*0.12,0,0.034,0.065,0.22,"77daca",true)
		elif item in ["值班亭","店铺","配药窗","问讯亭"]:
			for s in [-1,1]:
				box(0,h*0.64,s*d*0.51,w-0.44,h*0.47,0.09,"172b35")
				box(0,h*0.41,s*(d*0.5+0.1),w-0.31,0.1,0.51,STEEL)
				box(0,h*0.88,s*(d*0.5+0.06),w-0.4,0.067,0.043,"ffba71" if item=="店铺" else "70d2d8",true)
				for i in range(-1,2):box(i*w*0.29,h*0.65,s*(d*0.5+0.06),0.061,h*0.47,0.09,STEEL)
				box(w*0.32*s,h*0.51,s*(d*0.5+0.088),0.62,0.35,0.1,"87a4a6")
				for i in 5:box(0,h*0.46+i*0.072,s*(d*0.5+0.09),1.2,0.06,0.045,"537683")
				if item=="店铺":
					for i in int(w/0.4):
						box(-w*0.5+0.21+i*0.4,h+0.02,s*d*0.53,0.38,0.16,0.86,"b04039" if i%2==1 else "edc893")
			for i in range(-2,3):box(0.19*i,h+0.085,0,0.11,0.085,d*0.69,DARK)
		elif item=="站柱":
			for s in [-1,1]:
				box(0,h*0.54,d*0.5*s,w*0.63,h*0.82,0.061,DARK)
				box(s*w*0.5,h*0.54,0,0.067,h*0.82,d*0.63,DARK)
				for y in [0.32,2.66,3.31]:
					box(0,y,0,w+0.1,0.088,d+0.1,"70d5da" if y>3 else BRASS,y>3)
		elif item=="售票机":
			for s in range(-1,2):
				box(s*1.32,1.32,0,1.17,1.63,d+0.09,"273b49")
				for k in [-1,1]:
					box(s*1.32,1.53,k*(d*0.5+0.07),0.84,0.49,0.034,"76d2ce",true)
					box(s*1.32,0.82,k*(d*0.5+0.078),0.67,0.15,0.086,DARK)
					box(s*1.32+0.33,1.04,k*(d*0.5+0.078),0.17,0.05,0.09,"ffac64",true)
				box(s*1.32,h+0.08,0,0.82,0.065,0.23,"76d2ce",true)
		elif item=="隔墙":
			for side in [-1,1]:
				box(0,h*0.77,side*d*0.51,w,0.166,0.06,BRASS)
				box(0,h*0.63,side*d*0.51,w,0.061,0.06,DARK)
			for k in range(0,roundi(w)+1,2):
				var x=k-w*0.5
				box(x,h*0.5,0,0.15,h+0.18,d+0.13,DARK)
				box(x,h+0.112,0,0.25,0.086,d+0.12,STEEL)
				if k%6==0:box(x,h+0.164,0,0.15,0.038,d*0.6,"ce8e51",true)
		elif item=="闸机":
			var sign_side=anchor.x
			if plan.hall:
				var axis=Vector3.BACK if turned else Vector3.RIGHT
				var across=plan.hall.gate.basis.x.dot(anchor-plan.hall.gate.origin)
				sign_side=across*axis.dot(plan.hall.gate.basis.z)
			for side in [-1,1]:
				box(side*w*0.33,h+0.055,0,w*0.21,0.124,d*0.8,DARK)
				box(side*w*0.34,h+0.13,0,w*0.12,0.041,d*0.44,"75cebe" if side*sign_side>0 else "da6135",true)
				box(side*w*0.5,h*0.6,0,0.045,h*0.38,d*0.72,PAINT)
				for i in 5:box(side*w*0.5,h*0.35+i*0.077,0,0.09,0.044,d*0.54,DARK)
		elif item=="集装箱":
			for side in [-1,1]:
				for k in int(w*2.2):
					box(-w*0.5+0.27+0.45*k,h*0.5,side*d*0.505,0.083,h,0.09,PAINT)
				for j in [-1,1]:
					box(w*0.5*side,h*0.5,d*0.237*j,0.094,h-0.13,d*0.45,DARK)
					box((w*0.5+0.081)*side,h*0.5,d*0.22*j,0.062,h,0.11,STEEL)
					box((w*0.5+0.112)*side,h*0.45,d*0.215*j,0.072,0.086,0.63,BRASS)
				for k in 4:box(0,h+0.045,side*d*(0.07+k*0.11),w-0.35,0.095,0.094,PAINT)
			box(w*0.27,h+0.11,0,w*0.16,0.055,d*0.41,IVORY)
		elif item=="机柜" or item=="控制台":
			for s in [-1,1]:
				for i in int(w/1.12):
					var x=-w*0.5+0.63+i*1.12
					box(x,h*0.5,s*d*0.5,1.04,h*0.85,0.11,DARK)
					for j in 6:
						box(x,h*(0.18+j*0.12),s*(d*0.5+0.067),0.88,0.073,0.045,PAINT)
						box(x-0.2,h*(0.18+j*0.12),s*(d*0.5+0.096),0.14,0.057,0.037,"fa7845" if (i+2*j)%7==1 else "54b2bd",true)
					if item=="控制台" and i%2==0:
						box(x,h+0.49,0,1.37,0.95,0.29,DARK)
						box(x,h+0.53,0.16,1.16,0.67,0.08,"569eae",true)
						box(x,h+0.08,0.44,0.84,0.07,0.26,IVORY)
		elif item=="档案架":
			for s in [-1,1]:
				for j in 4:
					var y=h*(0.035+0.241*j)
					box(0,y,s*d*0.5,w,0.063,0.26,"322932")
					for k in int(w/0.29):
						if (k+j*4+int(anchor.x))%15==0:continue
						var x=-w*0.5+0.158+k*0.29
						var cover=["72402c","a46b42","dbbf86","493538","806043"][posmod(3*k+j+int(anchor.x),5)]
						box(x,y+h*0.11,s*(d*0.5+0.043),0.256,h*0.19,0.109,cover)
						box(x,y+h*0.16,s*(d*0.5+0.105),0.151,0.056,0.021,IVORY)
				box(w*0.501*s,h*0.61,0,0.11,h*0.75,d,DARK)
				box((w*0.5+0.07)*s,h*0.85,0,0.086,0.176,d*0.65,"eba05d",true)
			for k in range(1,int(w),2):
				box(-w*0.5+k,h*0.5,0,0.093,h+0.06,d+0.24,PAINT)
		elif item=="冷藏柜":
			for s in [-1,1]:
				var n=maxi(2,int(w/1.29))
				var span=w/n
				for i in n:
					var x=-w*0.5+span*(i+0.5)
					box(x,h*0.5,d*s*0.51,span-0.083,h*0.89,0.14,"9fbad3")
					box(x-0.42,h*0.51,s*(d*0.51+0.08),0.09,0.45,0.097,DARK)
					box(x,h*0.79,s*(d*0.51+0.08),0.44,0.155,0.06,"69dfe6",true)
					for j in 3:box(x,h*0.14+j*0.068,s*(d*0.51+0.08),span*0.66,0.047,0.038,PAINT)
				box(0,h+0.072,s*d*0.39,w,0.05,0.088,"a4effa",true)
			for i in int(w*1.9):box(-w*0.5+0.34+i*0.51,h+0.044,0,0.12,0.09,d*0.56,"495d6d")
		elif item=="阅览桌":
			for s in [-1,1]:
				box(s*w*0.26,h+0.052,d*0.21,0.64,0.066,0.58,IVORY)
				box(s*w*0.36,h+0.12,d*0.21,0.46,0.17,0.69,"805338")
				box(s*w*0.26,h+0.35,-0.29,0.08,0.74,0.09,DARK)
				box(s*w*0.26,h+0.68,-0.29,0.78,0.26,0.32,"348066")
				box(s*w*0.26,h+0.535,-0.29,0.76,0.042,0.28,"fff2aa",true)
		elif item=="种植池":
			box(0,h+0.06,0,w-0.27,0.13,d-0.24,"382522")
			for k in int(w*6):
				var x=fmod(k*0.83,w-0.6)-w*0.5+0.3
				var z=sin(k*2.38)*(d-0.42)*0.4
				box(x,h+0.18,z,0.24,0.24+0.35*absf(cos(k*1.3)),0.265,["55986a","31644e","626c36"][k%3])
		elif item.ends_with("架") or item=="冷库" or item=="分诊台":
			for side in [-1,1]:
				for k in 3:
					var y=h*(0.27+0.31*k)
					box(0,y,d*side*0.5,w,0.085,0.21,STEEL)
					if k<2:
						for j in int(w/0.38):
							if (j+2*k)%5==0:continue
							box(-0.5*w+0.24+j*0.38,y+0.21,(d*0.5+0.04)*side,0.31,0.31,0.105,[IVORY,BRASS,PAINT,"496369"][posmod(j*5+k,4)])
			box(-w*0.33,h+0.077,d*0.18,0.44,0.064,0.17,"87dfd3",true)
		elif item=="床" or item=="座椅":
			box(-w*0.33,h+0.085,0,0.57,0.16,d*0.78,IVORY)
			box(w*0.16,h+0.04,0,w*0.56,0.08,d*0.92,TEAL_FABRIC)
		else:
			for side in [-1,1]:
				box(w*0.34*side,h*0.5,0,0.145,h+0.22,d+0.12,DARK)
				box(w*0.34*side,h+0.121,d*0.28,0.23,0.042,0.29,BRASS)
				box(0,h*0.52,side*d*0.5,w*0.38,0.36,0.063,PAINT)
				box(0,h*0.52,side*(d*0.5+0.042),w*0.22,0.09,0.032,BRASS)
			box(0,h+0.07,-d*0.36,w*0.39,0.03,0.14,IVORY)
	turned=false
	var edge=plan.bounds
	for side in [-1,1]:
		anchor=Vector3(0,0,side*(edge.y+0.59))
		var w=2*(edge.x+0.45)
		box(0,1.32,0,w,0.115,0.1,BRASS)
		box(0,0.43,0,w,0.115,0.16,STEEL)
		for i in range(-int(edge.x)+2,int(edge.x),4):
			box(i,0.86,0,0.22,1.72,0.31,PAINT)
			box(i,1.75,0,0.16,0.09,0.27,"f5a75c",true)
			box(i+1,0.97,-side*0.1,1.05,0.53,0.12,DARK)
			for j in 3:box(i+1,0.83+0.14*j,-side*0.19,0.84,0.052,0.11,STEEL)
	flush(parent)

const TEAL_FABRIC="587876"

func terminal(node):
	anchor=Vector3.ZERO
	for side in [-1,1]:
		box(side*0.76,0.66,0,0.128,1.38,1.43,PAINT)
		box(side*0.76,1.37,0,0.17,0.073,1.39,STEEL)
		box(0,0.79,side*0.67,1.21,0.38,0.09,DARK)
		box(0,0.79,side*0.73,0.65,0.104,0.08,BRASS)
		for i in 3:box(0,0.24+i*0.1,side*0.67,0.83,0.046,0.085,PAINT)
	box(0,1.28,0,1.38,0.079,1.04,DARK)
	box(0,1.33,0,0.53,0.07,0.25,STEEL)
	flush(node)
