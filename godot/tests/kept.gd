extends SceneTree
## What the valley keeps on disk: used again, thrown away when the sheet changes, and no harm done by a spoilt file.
## Works on a copy of the sheet, so the real game's file is left alone.

const Land := preload("res://scripts/land.gd")
const SHEET := "user://trial-%d.json"
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _made() -> Array:         # [was it worked out anew, a sum of the ground]
	var l := Land.new()
	var out := [l._fresh, hash(l.high), hash(l.mend), l.layout.pools[3][3]]
	l._keep()
	l.free()
	return out

func _initialize() -> void:
	var sheet := SHEET % OS.get_process_id()
	var text := FileAccess.get_file_as_string("res://layout.json")
	_write(sheet, text)
	Land.sheet = sheet
	var first := _made()
	var kept := "user://valley-%s.bin" % sheet.get_file().get_basename()
	check("the first start works it out and keeps it", first[0] and FileAccess.file_exists(kept))
	var again := _made()
	check("the next start takes it as it was", not again[0] and again.slice(1) == first.slice(1))
	var bytes := FileAccess.get_file_as_bytes(kept)
	var f := FileAccess.open(kept, FileAccess.WRITE)
	f.store_buffer(bytes.slice(0, bytes.size() / 2))
	f.close()
	var spoilt := _made()
	check("half a file is thrown away and made again", spoilt[0] and spoilt.slice(1) == first.slice(1) and not _made()[0])
	_write(kept, "nothing of the kind")
	check("and so is a file of something else", _made().slice(1) == first.slice(1))
	_write(sheet, text.replace("\"amp\": 2.5", "\"amp\": 2.6"))
	var other := _made()
	check("another sheet is worked out anew", other[0] and other[1] != first[1])
	DirAccess.remove_absolute(kept)
	DirAccess.remove_absolute(sheet)
	print("failures ", bad)
	quit(bad)
