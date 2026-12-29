extends Node
## Short, cached synthesized cues. Each voice queues its complete buffer once.
const RATE:=22050
const VOICES:=5
const NOTES:={
	"pick":[[0.,.14,360.,820.,.23]],
	"wrap":[[0.,.065,320.,175.,.095],[.07,.06,540.,220.,.07]],
	"coin":[[0.,.19,1010.,1060.,.18],[.065,.24,1510.,1470.,.13]],
	"craft":[[0.,.10,185.,150.,.12],[.095,.13,260.,285.,.11]],
	"win":[[0.,.21,392.,392.,.17],[.13,.22,494.,494.,.16],[.27,.23,587.,587.,.15],[.40,.53,784.,784.,.16],[.40,.50,494.,494.,.07]]
}
var buffers:Dictionary={}
var voices:Array[AudioStreamPlayer]=[]
var enabled:=true

func _ready()->void:
	for cue in NOTES:buffers[cue]=synthesize(NOTES[cue])
	for i in VOICES:
		var voice:=AudioStreamPlayer.new()
		var generator:=AudioStreamGenerator.new()
		generator.mix_rate=RATE
		generator.buffer_length=1.1
		voice.stream=generator
		voices.append(voice)
		add_child(voice)
	set_process(false)

func synthesize(notes:Array)->PackedVector2Array:
	var duration:=0.
	for n in notes:duration=maxf(duration,n[0]+n[1])
	var frames:=PackedVector2Array()
	frames.resize(ceili(duration*RATE)+1)
	for n in notes:
		var length:int=floori(n[1]*RATE)
		var start:int=floori(n[0]*RATE)
		for j in length:
			var t:=float(j)/RATE
			var u:=float(j)/length
			var phase:float=TAU*t*(n[2]+.5*(n[3]-n[2])*u)
			var envelope:=minf(t/.008,1.)*pow(1.-u,2.)
			var value:float=n[4]*envelope*(sin(phase)+.16*sin(phase*2.))
			frames[start+j]+=Vector2.ONE*value
	return frames

func set_enabled(value:bool)->void:
	enabled=value
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),not value)
	if not value:
		for voice in voices:voice.stop()
		set_process(false)

func cue(id:String)->void:
	if not enabled:return
	for voice in voices:
		if voice.playing:continue
		start_voice(voice,id)
		return
	if id=="win":start_voice(voices[0],id)

func start_voice(voice:AudioStreamPlayer,id:String)->void:
	voice.stop()
	voice.play()
	var output:=voice.get_stream_playback() as AudioStreamGeneratorPlayback
	var frames:PackedVector2Array=buffers[id]
	if not output or not output.push_buffer(frames):
		voice.stop()
		return
	voice.set_meta("duration",float(frames.size())/RATE+.045)
	set_process(true)

func _process(_dt:float)->void:
	var busy:=false
	for voice in voices:
		if not voice.playing:continue
		if voice.get_playback_position()>=float(voice.get_meta("duration")):voice.stop()
		else:busy=true
	set_process(busy)
