extends AudioStreamPlayer

const RATE := 22050
var tones: Dictionary = {}

func play_note(pitch: float, duration: float, gain: float) -> void:
	if DisplayServer.get_name() == "headless": return
	if AudioServer.get_bus_index("SFX") >= 0: bus = &"SFX"
	var signature := Vector3(pitch, duration, gain)
	if not tones.has(signature):
		var samples := PackedByteArray()
		var count := int(RATE * duration)
		samples.resize(count * 2)
		for i in count:
			var time := float(i) / RATE
			var phase := TAU * pitch * time
			var fade := minf(time * 210.0, 1.0) * pow(1.0 - time / duration, 2.0)
			var partials := sin(phase) * 0.62 + sin(phase * 2.63) * 0.25 + sin(phase * 4.08) * 0.13
			samples.encode_s16(i * 2, int(32767.0 * gain * fade * partials))
		var tone := AudioStreamWAV.new()
		tone.format = AudioStreamWAV.FORMAT_16_BITS
		tone.mix_rate = RATE
		tone.data = samples
		tones[signature] = tone
	stream = tones[signature]
	play()
