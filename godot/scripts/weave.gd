extends RefCounted
## Small repeating pieces of cloth and glaze, made once by code: relief of thread, stitch, nap and grain.
## Red and green: how steeply it rises along u and v (0.5 is level, 4 to the whole range); blue: how high it lies.
## They are laid on by people.gdshaderinc and may be used by any other shader.

enum { LINEN, TWILL, KNIT, FELT, LEATHER, CRACKLE }
const SIZE := 128
const THREADS := 16          # across one piece of linen or twill
const TALL := [0.34, 0.36, 0.3, 0.12, 0.10, 0.05]

static var _all: Texture2DArray

static func all() -> Texture2DArray:
	if _all == null:
		var ims: Array[Image] = []
		for k in TALL.size():
			ims.append(_relief(_high(k), TALL[k]))
		_all = Texture2DArray.new()
		_all.create_from_images(ims)
	return _all

static func _round(x: float) -> float:
	return sqrt(maxf(0.0, sin(PI * x)))

static func _high(kind: int) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	h.resize(SIZE * SIZE)
	if kind >= FELT:
		var n := FastNoiseLite.new()
		n.seed = 7 + kind
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH if kind == FELT else FastNoiseLite.TYPE_CELLULAR
		n.frequency = [0.09, 0.075, 0.03][kind - FELT]
		n.fractal_type = FastNoiseLite.FRACTAL_FBM if kind == FELT else FastNoiseLite.FRACTAL_NONE
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		var im := n.get_seamless_image(SIZE, SIZE)
		im.convert(Image.FORMAT_L8)
		var data := im.get_data()
		for i in h.size():
			var a := data[i] / 255.0
			h[i] = a if kind == FELT else smoothstep(0.0, 0.45 if kind == LEATHER else 0.07, a)
		return h
	for y in SIZE:
		for x in SIZE:
			var u := float(x) / SIZE * THREADS
			var v := float(y) / SIZE * THREADS
			var i := floorf(u)
			var j := floorf(v)
			if kind == KNIT:                     # eight stitches wide: two slanting legs to each
				var a := fposmod(u * 0.5, 1.0) - 0.5
				var leg := fposmod(v * 0.5 - absf(a) * 1.3, 1.0)
				h[y * SIZE + x] = _round(leg) * _round(clampf(absf(a) * 2.0, 0.0, 1.0))
				continue
			var up: float
			var over: float
			if kind == LINEN:
				up = cos(PI * (v - 0.5 + i))
				over = -cos(PI * (u - 0.5 + j))
			else:                                # over two, under two, one along at every thread
				up = clampf(cos(TAU * (v - 1.0 + i) / 4.0) * 1.6, -1.0, 1.0)
				over = -clampf(cos(TAU * (u - 1.0 + j) / 4.0) * 1.6, -1.0, 1.0)
			var warp := _round(u - i) * (0.62 + 0.38 * up) * (1.0 + 0.16 * sin(i * 2.4 + 1.0))      # spun by hand
			var weft := _round(v - j) * (0.62 + 0.38 * over) * (1.0 + 0.16 * sin(j * 3.7))
			h[y * SIZE + x] = maxf(warp, weft) * 0.85
	return h

static func _relief(h: PackedFloat32Array, tall: float) -> Image:
	var data := PackedByteArray()
	data.resize(SIZE * SIZE * 4)
	var k := tall * SIZE / THREADS * 0.5
	for y in SIZE:
		for x in SIZE:
			var o := (y * SIZE + x) * 4
			var du := (h[y * SIZE + (x + 1) % SIZE] - h[y * SIZE + (x + SIZE - 1) % SIZE]) * k
			var dv := (h[(y + 1) % SIZE * SIZE + x] - h[(y + SIZE - 1) % SIZE * SIZE + x]) * k
			data[o] = clampi(roundi((0.5 + du * 0.25) * 255.0), 0, 255)
			data[o + 1] = clampi(roundi((0.5 + dv * 0.25) * 255.0), 0, 255)
			data[o + 2] = clampi(roundi(h[y * SIZE + x] * 255.0), 0, 255)
			data[o + 3] = 255
	var im := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)
	im.generate_mipmaps()
	return im
