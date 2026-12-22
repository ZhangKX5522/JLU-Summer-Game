extends RefCounted
## A single campaign slot with a rolling backup. Only store values, never
## scene objects. A new game gets its own album even after a slot is reused.
const SCHEMA=1
const MAGIC=0x4A4C5532
const LIMIT=4*1024*1024
var path:String

func _init():
	var base:="user://AfterClass/main/"
	if "--check" in OS.get_cmdline_user_args():
		base="res://../qa/v32/saves/%d/"%OS.get_process_id()
	path=ProjectSettings.globalize_path(base)

func read_file(name:String)->Dictionary:
	var file:=FileAccess.open(path+name,FileAccess.READ)
	if not file or file.get_length()<16 or file.get_length()>LIMIT:return {}
	if file.get_32()!=MAGIC or file.get_32()!=SCHEMA:return {}
	var size:=file.get_32()
	var fingerprint:=file.get_32()
	if size!=file.get_length()-16:return {}
	var bytes:=file.get_buffer(size)
	if hash(bytes)!=fingerprint:return {}
	var data=bytes_to_var(bytes)
	if not data is Dictionary or not data.get("album") is String or not data.album.is_valid_int():
		return {}
	return data

func write(data:Dictionary)->bool:
	if DirAccess.make_dir_recursive_absolute(path)!=OK:return false
	var bytes:=var_to_bytes(data)
	if bytes.is_empty() or bytes.size()+16>LIMIT:return false
	var file:=FileAccess.open(path+"next.tmp",FileAccess.WRITE)
	if not file:return false
	file.store_32(MAGIC)
	file.store_32(SCHEMA)
	file.store_32(bytes.size())
	file.store_32(hash(bytes))
	file.store_buffer(bytes)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok or read_file("next.tmp").is_empty():return false
	# A damaged main file must never replace the recovery copy.
	if not read_file("save.bin").is_empty():
		if DirAccess.rename_absolute(path+"save.bin",path+"last.bin")!=OK:return false
	return DirAccess.rename_absolute(path+"next.tmp",path+"save.bin")==OK
