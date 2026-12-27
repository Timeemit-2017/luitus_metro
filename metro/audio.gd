extends Node

var clips = {}
const ENABLED = false

func _ready():
	if not ENABLED:return
	var rng = RandomNumberGenerator.new()
	rng.seed = 31
	for cue in ["arrival","item","hit","dash","danger","close","rails","win","lose","hum"]:
		var pcm = PackedByteArray()
		var length = {"hum":2.0,"rails":1.8,"win":1.7,"lose":1.7,"arrival":1.0,"close":0.74}.get(cue,0.32)
		var noise = 0.0
		for i in int(length*22050):
			var t = i/22050.0
			var a = 1.0-t/length
			var s = 0.0
			noise = lerpf(noise,rng.randf_range(-1,1),0.16)
			match cue:
				"hum":s = 0.032*sin(TAU*55*t)+0.016*sin(TAU*83*t)+0.021*noise
				"rails":s = (noise+0.16*sin(TAU*(68+21*t)*t))*sin(PI*a)
				"hit":s = (noise*2+0.51*sin(490*t))*a*a
				"dash":s = noise*a
				"danger":s = sin(TAU*(242-184*t)*t)*0.4*a
				"close":s = sin(TAU*931*t)*0.16 if fmod(t,0.25)<0.114 else 0.0
				_:
					var notes = {"win":[440,554,659,880],"lose":[330,294,220,147],"item":[640,960],"arrival":[784,659]}[cue]
					var step = length/notes.size()
					var f = notes[mini(int(t/step),notes.size()-1)]
					var u = fmod(t,step)
					s = (sin(TAU*f*u)+0.28*sin(TAU*f*2*u))*0.29*exp(-4*u/step)*minf(u*100,1)
			pcm.append(int(clampf(s,-1.0,1.0)*126)&255)
		var wav = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		wav.mix_rate = 22050
		wav.data = pcm
		if cue=="hum":
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = pcm.size()
		clips[cue] = wav
	if not OS.get_cmdline_user_args().has("--test"):play("hum")

func play(cue):
	if not ENABLED:return
	if OS.get_cmdline_user_args().has("--test"):return
	var p = AudioStreamPlayer.new()
	p.stream = clips[cue]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _exit_tree():
	for node in get_children():
		node.stop()
		node.stream = null
