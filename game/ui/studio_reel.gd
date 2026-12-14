extends RefCounted
## Classic AVI, one Motion JPEG stream. Stream each frame as it is rendered,
## retaining only the index in memory. Never publish a partial recording.
const LIMIT:=0x7e000000
var _out:FileAccess
var _file:=""
var _index:=PackedInt64Array()
var _rate:=24
var _movi:=0
var _size:=Vector2i.ZERO
var _longest:=0
var _frames_at:=0
var _samples_at:=0
var _bytes_at:=0
var _buffer_at:=0

func _tag(s:String):
	_out.store_buffer(s.to_ascii_buffer())

func _patch(pos:int,value:int):
	var end:=_out.get_position()
	_out.seek(pos)
	_out.store_32(value)
	_out.seek(end)

func _start_list(tag:String)->int:
	_tag("LIST")
	var where:=_out.get_position()
	_out.store_32(0)
	_tag(tag)
	return where

func _finish_list(pos:int):
	_patch(pos,_out.get_position()-pos-4)

func open(path:String,size:Vector2i,fps:int)->Error:
	_size=size
	_rate=fps
	_file=path+".part"
	if FileAccess.file_exists(path) or FileAccess.file_exists(_file):return ERR_ALREADY_EXISTS
	_out=FileAccess.open(_file,FileAccess.WRITE)
	if not _out:return FileAccess.get_open_error()
	_tag("RIFF")
	_out.store_32(0)
	_tag("AVI ")
	var header:=_start_list("hdrl")
	_tag("avih")
	_out.store_32(56)
	_out.store_32(roundi(1000000./fps))
	_bytes_at=_out.get_position()
	_out.store_32(0)
	_out.store_32(0)
	_out.store_32(0x10) # AVIF_HASINDEX
	_frames_at=_out.get_position()
	for v in [0,0,1,0,size.x,size.y,0,0,0,0]:_out.store_32(v)
	var stream:=_start_list("strl")
	_tag("strh")
	_out.store_32(56)
	_tag("vids")
	_tag("MJPG")
	for v in [0,0,0,1,fps,0]:_out.store_32(v)
	_samples_at=_out.get_position()
	_out.store_32(0)
	_buffer_at=_out.get_position()
	for v in [0,0xffffffff,0]:_out.store_32(v)
	for v in [0,0,size.x,size.y]:_out.store_16(v)
	_tag("strf")
	for v in [40,40,size.x,size.y]:_out.store_32(v)
	_out.store_16(1)
	_out.store_16(24)
	_tag("MJPG")
	for v in [size.x*size.y*3,0,0,0,0]:_out.store_32(v)
	_finish_list(stream)
	_finish_list(header)
	_movi=_start_list("movi")
	return _out.get_error()

func append(image:Image)->Error:
	if not _out or image==null or image.get_size()!=_size:return ERR_INVALID_PARAMETER
	var data:=image.save_jpg_to_buffer(.93)
	if data.is_empty():return ERR_FILE_CANT_WRITE
	var n:=data.size()
	if _out.get_position()+n+_index.size()*8+32>LIMIT:return ERR_OUT_OF_MEMORY
	_longest=maxi(_longest,n)
	_index.append(_out.get_position()-_movi-4)
	_index.append(n)
	_tag("00dc")
	_out.store_32(n)
	_out.store_buffer(data)
	if n%2:_out.store_8(0)
	return _out.get_error()

func finish()->Error:
	if not _out or _index.is_empty():return ERR_FILE_CANT_WRITE
	_finish_list(_movi)
	_tag("idx1")
	_out.store_32(_index.size()*8)
	for i in range(0,_index.size(),2):
		_tag("00dc")
		_out.store_32(0x10)
		_out.store_32(_index[i])
		_out.store_32(_index[i+1])
	_patch(4,_out.get_position()-8)
	_patch(_frames_at,_index.size()/2)
	_patch(_frames_at+12,_longest)
	_patch(_samples_at,_index.size()/2)
	_patch(_buffer_at,_longest)
	_patch(_bytes_at,_longest*_rate)
	_out.flush()
	var result:=_out.get_error()
	_out.close()
	if result==OK:result=DirAccess.rename_absolute(_file,_file.trim_suffix(".part"))
	if result==OK:_out=null
	return result

func cancel():
	if not _out:return
	if _out.is_open():_out.close()
	if FileAccess.file_exists(_file):DirAccess.remove_absolute(_file)
	_out=null
