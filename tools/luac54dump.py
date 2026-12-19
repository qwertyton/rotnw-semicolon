"""Extended Lua 5.4 chunk parser for comparing prototypes and opcode fields."""

from __future__ import annotations

from dataclasses import dataclass, field
import struct


class Reader:
    def __init__(self, data: bytes):
        self.data = data
        self.pos = 0

    def byte(self) -> int:
        b = self.data[self.pos]
        self.pos += 1
        return b

    def take(self, n: int) -> bytes:
        b = self.data[self.pos:self.pos + n]
        if len(b) != n:
            raise ValueError("unexpected EOF")
        self.pos += n
        return b

    def varint(self) -> int:
        value = 0
        while True:
            b = self.byte()
            value = (value << 7) | (b & 0x7F)
            if b & 0x80:
                return value

    read_int = varint
    read_size = varint

    def string(self):
        size = self.varint()
        if size == 0:
            return None
        return self.take(size - 1)

    def integer(self, size: int = 8) -> int:
        data = self.take(size)
        return int.from_bytes(data, "little", signed=True)

    def number(self, size: int = 8) -> float:
        data = self.take(size)
        if size == 8:
            return struct.unpack("<d", data)[0]
        if size == 4:
            return struct.unpack("<f", data)[0]
        raise ValueError("unsupported number size")


@dataclass
class Proto:
    source: str | None
    linedefined: int
    lastlinedefined: int
    numparams: int
    is_vararg: int
    maxstacksize: int
    code: list[int] = field(default_factory=list)
    code_offset: int = 0
    constants: list[tuple[int, object]] = field(default_factory=list)
    upvalues: list[tuple[int, int, int]] = field(default_factory=list)
    protos: list["Proto"] = field(default_factory=list)
    instruction_size: int = 4
    start_offset: int = 0
    end_offset: int = 0
    proto_ranges: list[tuple[int, int]] = field(default_factory=list)

    def strings(self):
        return [v for tag, v in self.constants if tag == 4]

    def opcodes_game(self):
        return [w & 0x7F for w in self.code]


@dataclass
class Chunk:
    main: Proto
    data: bytes


def _read_function(reader: Reader, chunk_sizes):
    instruction_size, integer_size, number_size = chunk_sizes
    start_offset = reader.pos
    source = reader.string()
    source = source.decode("utf-8", "replace") if source is not None else None
    linedefined = reader.read_int()
    lastlinedefined = reader.read_int()
    numparams = reader.byte()
    is_vararg = reader.byte()
    maxstacksize = reader.byte()

    code_count = reader.read_int()
    code_offset = reader.pos
    code = list(struct.unpack_from(f"<{code_count}I", reader.data, reader.pos))
    reader.pos += instruction_size * code_count

    constants = []
    for _ in range(reader.read_int()):
        tag = reader.byte()
        kind = tag & 0x0F
        if kind == 0:  # nil
            constants.append((0, None))
        elif kind == 1:  # boolean (false/true variants)
            constants.append((1, tag == 0x11))
        elif kind == 3:  # number
            is_float = tag == 0x13
            if is_float:
                constants.append((3, reader.number(number_size)))
            else:
                constants.append((3, reader.integer(integer_size)))
        elif kind == 4:  # string
            constants.append((4, reader.string()))
        else:
            raise ValueError(f"bad constant tag 0x{tag:02x} at {reader.pos}")

    upvalues = []
    for _ in range(reader.read_int()):
        upvalues.append((reader.byte(), reader.byte(), reader.byte()))

    protos = []
    proto_ranges = []
    for _ in range(reader.read_int()):
        child_start = reader.pos
        protos.append(_read_function(reader, chunk_sizes))
        proto_ranges.append((child_start, reader.pos))

    # debug info
    lineinfo_count = reader.read_int()
    reader.take(lineinfo_count)
    abs_count = reader.read_int()
    for _ in range(abs_count):
        reader.read_int()
        reader.read_int()
    locvar_count = reader.read_int()
    for _ in range(locvar_count):
        reader.string()
        reader.read_int()
        reader.read_int()
    upname_count = reader.read_int()
    for _ in range(upname_count):
        reader.string()

    return Proto(
        source=source,
        linedefined=linedefined,
        lastlinedefined=lastlinedefined,
        numparams=numparams,
        is_vararg=is_vararg,
        maxstacksize=maxstacksize,
        code=code,
        code_offset=code_offset,
        constants=constants,
        upvalues=upvalues,
        protos=protos,
        instruction_size=instruction_size,
        start_offset=start_offset,
        end_offset=reader.pos,
        proto_ranges=proto_ranges,
    )


def parse(data: bytes) -> Chunk:
    reader = Reader(data)
    signature = reader.take(4)
    if signature != b"\x1bLua":
        raise ValueError("bad Lua signature")
    version = reader.byte()
    if version != 0x54:
        raise ValueError(f"not Lua 5.4: 0x{version:02x}")
    reader.byte()  # format
    reader.take(6)  # LUAC_DATA
    instruction_size = reader.byte()
    integer_size = reader.byte()
    number_size = reader.byte()
    reader.take(integer_size)
    reader.take(number_size)
    reader.byte()  # main upvalue count
    main = _read_function(reader, (instruction_size, integer_size, number_size))
    if reader.pos != len(data):
        raise ValueError(f"trailing bytes: consumed {reader.pos} of {len(data)}")
    return Chunk(main=main, data=data)


def walk(proto: Proto):
    yield proto
    for nested in proto.protos:
        yield from walk(nested)


def stock_to_game_opcode(opcode: int) -> int:
    """RTNW's ToLua# VM rotates stock opcodes 0..81 by one; EXTRAARG stays."""
    if opcode == 82:
        return 82
    return (opcode + 1) % 82


def stock_to_game_bytecode(data: bytes) -> bytes:
    """Rewrite a stock Lua 5.4.4 chunk into the opcode numbering RTNW uses."""
    chunk = parse(data)
    out = bytearray(data)
    for proto in walk(chunk.main):
        end = proto.code_offset + proto.instruction_size * len(proto.code)
        for offset in range(proto.code_offset, end, proto.instruction_size):
            byte = out[offset]
            opcode = byte & 0x7F
            out[offset] = (stock_to_game_opcode(opcode) & 0x7F) | (byte & 0x80)
    return bytes(out)
