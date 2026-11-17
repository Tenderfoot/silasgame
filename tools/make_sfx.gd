extends SceneTree
## Makes the game's sound effects from scratch (simple synthesis) and saves them as WAVs in
## assets/sounds. Run it from the project folder, then import:
##
##   godot --headless --path . --script res://tools/make_sfx.gd
##   godot --headless --path . --import
##
## Each sound is one function below. To replace one with a recorded or generated file, just
## drop a WAV with the same name into assets/sounds (and don't run this again, or it's overwritten).

const RATE := 44100
const OUT_DIR := "res://assets/sounds"
const PEAK := 0.8


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	seed(7)
	_save("jump", _jump())
	_save("double_jump", _double_jump())
	_save("land", _land())
	_save("fall", _fall())
	_save("pop", _pop())
	_save("engine", _engine(), true)
	_save("poof", _poof())
	_save("drift_ding", _drift_ding())
	_save("boost", _boost())
	_save("ball", _ball())
	_save("rainbow", _rainbow())
	_save("gate", _gate())
	_save("bounce", _bounce())
	_save("beep", _beep(880.0, 0.2))
	_save("go", _beep(1760.0, 0.6))
	_save("win", _win())
	_save("finish", _finish())
	quit()


# --- the sounds -------------------------------------------------------------------------------

## A light "hup": a quick rising tone with a puff of air.
func _jump() -> PackedFloat32Array:
	var n := _len(0.2)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / 0.2
		var f := lerpf(280.0, 720.0, sqrt(k))
		phase += TAU * f / RATE
		var tone := sin(phase) + 0.25 * sin(phase * 2.0)
		out[i] = tone * _env(t, 0.005, 0.2) * 0.8
	_add(out, _lowpass(_noise(n), 0.15), 0.25, _decay_env(n, 0.08))
	return out


## A higher, twirly "whee" for the double jump.
func _double_jump() -> PackedFloat32Array:
	var n := _len(0.35)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / 0.35
		var f := lerpf(500.0, 1400.0, k * k * 0.6 + k * 0.4) * (1.0 + 0.03 * sin(TAU * 18.0 * t))
		phase += TAU * f / RATE
		out[i] = (_tri(phase) * 0.8 + sin(phase * 2.0) * 0.2) * _env(t, 0.01, 0.35)
	return out


## A soft thump. The game turns it up for bigger falls.
func _land() -> PackedFloat32Array:
	var n := _len(0.18)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(140.0, 50.0, minf(t / 0.12, 1.0))
		phase += TAU * f / RATE
		out[i] = sin(phase) * exp(-t * 25.0)
	_add(out, _lowpass(_noise(n), 0.08), 0.6, _decay_env(n, 0.04))
	return out


## "Whoops": a slide whistle sliding down.
func _fall() -> PackedFloat32Array:
	var n := _len(0.75)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / 0.75
		var f := lerpf(1500.0, 280.0, k) * (1.0 + 0.025 * sin(TAU * 7.0 * t))
		phase += TAU * f / RATE
		out[i] = (sin(phase) * 0.85 + sin(phase * 2.0) * 0.1) * _env(t, 0.03, 0.75)
	_add(out, _lowpass(_noise(n), 0.3), 0.04, _flat(n))
	return out


## A cheerful "pop" when Pip (or the kart) reappears.
func _pop() -> PackedFloat32Array:
	var n := _len(0.14)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(450.0, 1100.0, minf(t / 0.05, 1.0))
		phase += TAU * f / RATE
		out[i] = sin(phase) * exp(-t * 30.0)
	_add(out, _noise(n), 0.3, _decay_env(n, 0.006))
	return out


## The Junker's engine: a seamless 0.5 s putt-putt loop. The kart raises its pitch with speed.
## Every frequency is a whole multiple of 2 Hz, so the loop has no click.
func _engine() -> PackedFloat32Array:
	var n := _len(0.5)
	var out := _buf(n)
	var base := 58.0
	var putt := 22.0
	for i in n:
		var t := float(i) / RATE
		var saw := 0.0
		for h in range(1, 14):
			saw += sin(TAU * base * h * t) / h * (1.0 if h % 2 == 1 else 0.6)
		var cycle := fposmod(t * putt, 1.0)
		var thump := exp(-cycle * 6.0)
		out[i] = saw * (0.35 + 0.65 * thump) + sin(TAU * 29.0 * t) * 0.35 * thump
	# A little rattle: a short noise grain repeated, so it loops too.
	var grain := _lowpass(_noise(_len(0.5 / 11.0)), 0.25)
	for i in n:
		out[i] += grain[i % grain.size()] * 0.25
	return out


## "Poof": a soft burst of air with a little sparkle, when the kart appears.
func _poof() -> PackedFloat32Array:
	var n := _len(0.45)
	var out := _buf(n)
	var air := _noise(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var cut := lerpf(0.5, 0.04, minf(t / 0.3, 1.0))
		low += (air[i] - low) * cut
		out[i] = low * _env(t, 0.01, 0.4)
	for note: float in [1568.0, 2093.0]:
		_add(out, _bell(n, note, 6.0), 0.12, _flat(n), _len(0.08 if note < 2000.0 else 0.14))
	return out


## A bright bell "ding" as the drift sparks level up. The second level plays it higher.
func _drift_ding() -> PackedFloat32Array:
	var n := _len(0.5)
	var out := _bell(n, 1318.5, 7.0)
	return out


## The rocket's "fwoosh" for a mini-turbo.
func _boost() -> PackedFloat32Array:
	var n := _len(0.7)
	var out := _buf(n)
	var air := _noise(n)
	var low := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / 0.7
		var cut := 0.03 + 0.35 * sin(PI * minf(k * 1.4, 1.0))
		low += (air[i] - low) * cut
		var f := lerpf(140.0, 420.0, minf(k * 2.0, 1.0))
		phase += TAU * f / RATE
		out[i] = (low * 0.9 + sin(phase) * 0.35) * _env(t, 0.03, 0.7)
	return out


## "Bling": two quick bright notes. The game raises the pitch for balls grabbed in a row.
func _ball() -> PackedFloat32Array:
	var n := _len(0.3)
	var out := _buf(n)
	_add(out, _chime(n, 1318.5, 14.0), 0.7, _flat(n))
	_add(out, _chime(n, 1975.5, 10.0), 0.8, _flat(n), _len(0.06))
	return out


## A big sparkly chime for a rainbow ball: a rising arpeggio with shimmer.
func _rainbow() -> PackedFloat32Array:
	var n := _len(1.3)
	var out := _buf(n)
	var notes := [1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
	for j in notes.size():
		_add(out, _bell(n, notes[j], 3.5), 0.45, _flat(n), _len(0.07 * j))
	# Shimmer: quick random high pings.
	for j in 10:
		_add(out, _bell(n, randf_range(3000.0, 5000.0), 18.0), 0.08, _flat(n), _len(randf_range(0.1, 0.9)))
	return out


## A gate opening: a stone rumble, then a little brass fanfare.
func _gate() -> PackedFloat32Array:
	var n := _len(2.4)
	var out := _buf(n)
	var rumble := _lowpass(_lowpass(_noise(n), 0.02), 0.05)
	for i in n:
		var t := float(i) / RATE
		var shake := 0.7 + 0.3 * sin(TAU * 9.0 * t)
		out[i] = (rumble[i] * 6.0 + sin(TAU * 46.0 * t) * 0.3) * shake * _env(t, 0.1, 1.6)
	var fanfare := [[523.3, 0.35, 0.14], [659.3, 0.5, 0.14], [784.0, 0.65, 0.14], [1046.5, 0.8, 1.2]]
	for note: Array in fanfare:
		_add(out, _brass(n, note[0], note[2]), 0.5, _flat(n), _len(note[1]))
	return out


## "Boing": a spring sound for bouncy clouds, the bed and the slinky.
func _bounce() -> PackedFloat32Array:
	var n := _len(0.5)
	var out := _buf(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(160.0, 480.0, minf(t / 0.12, 1.0)) * (1.0 + 0.12 * sin(TAU * 16.0 * t) * exp(-t * 4.0))
		phase += TAU * f / RATE
		out[i] = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * _env(t, 0.004, 0.5)
	return out


## A countdown beep (and the long, higher "GO" beep).
func _beep(freq: float, length: float) -> PackedFloat32Array:
	var n := _len(length)
	var out := _buf(n)
	for i in n:
		var t := float(i) / RATE
		var tone := sin(TAU * freq * t) + 0.3 * signf(sin(TAU * freq * t)) * 0.5
		var tail := 1.0 if t < length - 0.05 else (length - t) / 0.05
		out[i] = tone * minf(t / 0.005, 1.0) * tail
	return out


## Winning fanfare: a bright brass run up to a long chord, with a drum roll and cymbal.
func _win() -> PackedFloat32Array:
	var n := _len(2.6)
	var out := _buf(n)
	var run := [[392.0, 0.0, 0.12], [523.3, 0.13, 0.12], [659.3, 0.26, 0.12], [784.0, 0.39, 0.25],
		[659.3, 0.66, 0.12], [784.0, 0.79, 1.6]]
	for note: Array in run:
		_add(out, _brass(n, note[0], note[2]), 0.45, _flat(n), _len(note[1]))
	for chord: float in [523.3, 659.3, 1046.5]:
		_add(out, _brass(n, chord, 1.6), 0.25, _flat(n), _len(0.79))
	for j in 8:
		_add(out, _drum(n), 0.35, _flat(n), _len(j * 0.08))
	_add(out, _cymbal(n), 0.3, _flat(n), _len(0.79))
	return out


## A happy jingle for finishing in any place: bouncy marimba notes. Never a sad sound.
func _finish() -> PackedFloat32Array:
	var n := _len(1.6)
	var out := _buf(n)
	var notes := [[523.3, 0.0], [659.3, 0.14], [784.0, 0.28], [659.3, 0.42], [784.0, 0.56], [1046.5, 0.7]]
	for note: Array in notes:
		_add(out, _marimba(n, note[0]), 0.6, _flat(n), _len(note[1]))
	_add(out, _marimba(n, 659.3), 0.35, _flat(n), _len(0.7))
	return out


# --- building blocks --------------------------------------------------------------------------

func _len(seconds: float) -> int:
	return roundi(seconds * RATE)


func _buf(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	return b


func _noise(n: int) -> PackedFloat32Array:
	var b := _buf(n)
	for i in n:
		b[i] = randf_range(-1.0, 1.0)
	return b


## One-pole lowpass: smaller `amount` means darker.
func _lowpass(input: PackedFloat32Array, amount: float) -> PackedFloat32Array:
	var b := _buf(input.size())
	var y := 0.0
	for i in input.size():
		y += (input[i] - y) * amount
		b[i] = y
	return b


func _tri(phase: float) -> float:
	return 2.0 / PI * asin(sin(phase))


## Quick attack, then a smooth fade to silence at `length`.
func _env(t: float, attack: float, length: float) -> float:
	if t < attack:
		return t / attack
	var k := clampf((t - attack) / maxf(length - attack, 0.001), 0.0, 1.0)
	return pow(1.0 - k, 1.6)


func _decay_env(n: int, time_constant: float) -> PackedFloat32Array:
	var b := _buf(n)
	for i in n:
		b[i] = exp(-float(i) / RATE / time_constant)
	return b


func _flat(n: int) -> PackedFloat32Array:
	var b := _buf(n)
	b.fill(1.0)
	return b


## Mix `src` (times `gain` and `shape`) into `dst`, starting `offset` samples in.
func _add(dst: PackedFloat32Array, src: PackedFloat32Array, gain: float, shape: PackedFloat32Array, offset := 0) -> void:
	for i in src.size():
		var j := i + offset
		if j >= dst.size():
			break
		dst[j] += src[i] * gain * shape[i]


## A bell: a few slightly out-of-tune partials that ring and fade.
func _bell(n: int, freq: float, decay: float) -> PackedFloat32Array:
	var b := _buf(n)
	var partials := [[1.0, 1.0], [2.0, 0.45], [3.01, 0.2], [4.17, 0.15], [5.43, 0.08]]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for p: Array in partials:
			v += sin(TAU * freq * p[0] * t) * p[1] * exp(-t * decay * (0.6 + p[0] * 0.4))
		b[i] = v * minf(t / 0.002, 1.0)
	return b


## A softer, shorter chime (mostly the fundamental).
func _chime(n: int, freq: float, decay: float) -> PackedFloat32Array:
	var b := _buf(n)
	for i in n:
		var t := float(i) / RATE
		b[i] = (sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 2.0 * t) * exp(-t * 20.0)) \
			* exp(-t * decay) * minf(t / 0.002, 1.0)
	return b


## A brassy note: a bright sawtooth that swells in, held for `length` seconds.
func _brass(n: int, freq: float, length: float) -> PackedFloat32Array:
	var b := _buf(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		if t > length + 0.25:
			break
		var saw := 0.0
		for h in range(1, 10):
			saw += sin(TAU * freq * h * t * (1.0 + 0.004 * sin(TAU * 5.0 * t))) / h
		var amp := minf(t / 0.03, 1.0) * (1.0 if t < length else maxf(1.0 - (t - length) / 0.25, 0.0))
		y += (saw - y) * (0.15 + 0.25 * minf(t / 0.05, 1.0))
		b[i] = y * amp * 0.6
	return b


## A wooden marimba note: a quick, mellow knock.
func _marimba(n: int, freq: float) -> PackedFloat32Array:
	var b := _buf(n)
	for i in n:
		var t := float(i) / RATE
		b[i] = (sin(TAU * freq * t) * exp(-t * 6.0) + sin(TAU * freq * 4.0 * t) * 0.25 * exp(-t * 30.0)) \
			* minf(t / 0.002, 1.0)
	return b


## A snare-ish hit for the drum roll.
func _drum(n: int) -> PackedFloat32Array:
	var b := _buf(n)
	for i in mini(n, _len(0.15)):
		var t := float(i) / RATE
		b[i] = (randf_range(-1.0, 1.0) * 0.7 + sin(TAU * 190.0 * t) * 0.5) * exp(-t * 30.0)
	return b


## A soft cymbal splash.
func _cymbal(n: int) -> PackedFloat32Array:
	var b := _buf(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := randf_range(-1.0, 1.0)
		b[i] = (w - prev) * exp(-t * 2.5)  # high-passed noise
		prev = w
	return b


# --- saving -----------------------------------------------------------------------------------

func _save(name: String, samples: PackedFloat32Array, loops := false) -> void:
	var peak := 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	var scale := PEAK / maxf(peak, 0.0001)
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, clampi(roundi(samples[i] * scale * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loops:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	var path := OUT_DIR.path_join(name + ".wav")
	var err := wav.save_to_wav(path)
	print("%s: %.2f s%s%s" % [path, float(samples.size()) / RATE, " (loops)" if loops else "", "" if err == OK else " FAILED %d" % err])
