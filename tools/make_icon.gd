extends SceneTree
## Writes the Windows icon (task 10.1): assets/images/brand/icon.ico from icon.svg, with 16, 24, 32, 48, 64, 128 and
## 256 px images (PNG-compressed entries, as Windows Vista and later read them). Re-run after the icon changes:
##   godot --headless --path . -s res://tools/make_icon.gd

const SOURCE := "res://assets/images/brand/icon.svg"
const OUT := "res://assets/images/brand/icon.ico"
const SIZES: Array[int] = [16, 24, 32, 48, 64, 128, 256]


func _initialize() -> void:
	var source := FileAccess.get_file_as_string(SOURCE)
	var natural := Image.new()
	natural.load_svg_from_string(source, 1.0)
	var pngs: Array[PackedByteArray] = []
	for size: int in SIZES:
		var image := Image.new()
		image.load_svg_from_string(source, float(size) / float(maxi(natural.get_width(), natural.get_height())))
		if image.get_size() != Vector2i(size, size):  # a non-square source: centred on a square
			var square := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
			square.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), (Vector2i(size, size) - image.get_size()) / 2)
			image = square
		pngs.append(image.save_png_to_buffer())
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_16(0)  # ICONDIR: reserved, type 1 (icon), count
	file.store_16(1)
	file.store_16(SIZES.size())
	var offset := 6 + 16 * SIZES.size()
	for i in SIZES.size():  # ICONDIRENTRY: w, h (0 = 256), colours, reserved, planes, bits, bytes, offset
		file.store_8(SIZES[i] % 256)
		file.store_8(SIZES[i] % 256)
		file.store_8(0)
		file.store_8(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(pngs[i].size())
		file.store_32(offset)
		offset += pngs[i].size()
	for png: PackedByteArray in pngs:
		file.store_buffer(png)
	file.close()
	print("Wrote %s (%s px)" % [OUT, ", ".join(SIZES.map(func(s: int) -> String: return str(s)))])
	quit()
