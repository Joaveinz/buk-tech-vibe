class_name Snapshot
extends RefCounted
## Everyone's position and direction in 10 bytes per player. It is sent many times a second to
## every player, so its size grows with the square of the crowd.

const BYTES := 10
const SCALE := 8.0   ## steps per pixel; covers worlds up to 8191 px


## entries: [[peer, pos, dir], ...]
static func pack(entries: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(entries.size() * BYTES)
	var at := 0
	for e in entries:
		out.encode_s32(at, e[0])
		out.encode_u16(at + 4, clampi(roundi(e[1].x * SCALE), 0, 65535))
		out.encode_u16(at + 6, clampi(roundi(e[1].y * SCALE), 0, 65535))
		out.encode_s8(at + 8, roundi(e[2].x * 127.0))
		out.encode_s8(at + 9, roundi(e[2].y * 127.0))
		at += BYTES
	return out


static func unpack(data: PackedByteArray) -> Array:
	var out: Array = []
	for at in range(0, data.size() - BYTES + 1, BYTES):
		out.append([data.decode_s32(at),
			Vector2(data.decode_u16(at + 4), data.decode_u16(at + 6)) / SCALE,
			Vector2(data.decode_s8(at + 8), data.decode_s8(at + 9)) / 127.0])
	return out
