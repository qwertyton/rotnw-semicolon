"""Minimal reader/writer for the Odin asset bundle container used by RTNW.

The bundle has a variable-size prefix, followed by an Odin header and one or
more LZ4-compressed LZ4HC blocks. The inner stream is a Unity 2022.3
SerializedFile. Only the one-node TextAsset bundles used by BetterRTNW are
supported here.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import struct

import lz4.block


MAGIC = b"Odin"
HEADER_SIZE = 32


def _align(value: int, alignment: int = 16) -> int:
    return (value + alignment - 1) // alignment * alignment


def _dump_size(value: int) -> bytes:
    """Encode a Lua 5.4 dumpSize value (high bit marks the final byte)."""
    if value < 0:
        raise ValueError("negative size")
    chunks = []
    while True:
        chunks.append(value & 0x7F)
        value >>= 7
        if value == 0:
            break
    chunks.reverse()
    chunks[-1] |= 0x80
    return bytes(chunks)


def _read_size(data: bytes, offset: int) -> tuple[int, int]:
    value = 0
    while True:
        if offset >= len(data):
            raise ValueError("truncated size")
        byte = data[offset]
        offset += 1
        value = (value << 7) | (byte & 0x7F)
        if byte & 0x80:
            return value, offset


@dataclass
class OdinBundle:
    prefix: bytes
    version: int
    flags: int
    blocks_info_hash: bytes
    block_infos: list[tuple[int, int, int]]
    nodes: list[tuple[int, int, int, str]]
    data: bytes
    odin_offset: int

    @property
    def name(self) -> str:
        return self.nodes[0][3]


def read_bundle(path: str | Path) -> OdinBundle:
    raw = Path(path).read_bytes()
    odin = raw.find(MAGIC)
    if odin < 0:
        raise ValueError("Odin magic not found")
    prefix = raw[:odin]
    version = raw[odin + 8]
    size = int.from_bytes(raw[odin + 9:odin + 17], "big")
    if size != len(raw) - odin:
        raise ValueError(f"bundle size mismatch: {size} != {len(raw) - odin}")
    compressed_info_size = int.from_bytes(raw[odin + 17:odin + 21], "big")
    uncompressed_info_size = int.from_bytes(raw[odin + 21:odin + 25], "big")
    flags = int.from_bytes(raw[odin + 25:odin + 29], "big")
    info_start = odin + HEADER_SIZE
    info = lz4.block.decompress(
        raw[info_start:info_start + compressed_info_size],
        uncompressed_size=uncompressed_info_size,
    )
    if len(info) != uncompressed_info_size:
        raise ValueError("blocks-info decompression size mismatch")

    pos = 16
    block_count = struct.unpack_from(">I", info, pos)[0]
    pos += 4
    block_infos = []
    for _ in range(block_count):
        uncompressed, compressed, block_flags = struct.unpack_from(">IIH", info, pos)
        pos += 10
        block_infos.append((uncompressed, compressed, block_flags))

    node_count = struct.unpack_from(">I", info, pos)[0]
    pos += 4
    nodes = []
    for _ in range(node_count):
        offset, size_node, node_flags = struct.unpack_from(">QQI", info, pos)
        pos += 20
        end = info.index(0, pos)
        name = info[pos:end].decode("utf-8")
        pos = end + 1
        nodes.append((offset, size_node, node_flags, name))
    if pos != len(info):
        raise ValueError("trailing blocks-info data")

    data_start = odin + _align(HEADER_SIZE + compressed_info_size)
    pos = data_start
    chunks = []
    for uncompressed, compressed, block_flags in block_infos:
        chunk = raw[pos:pos + compressed]
        pos += compressed
        compression = block_flags & 0x3F
        if compression == 0:
            decoded = chunk
        elif compression in (2, 3):
            decoded = lz4.block.decompress(chunk, uncompressed_size=uncompressed)
        else:
            raise ValueError(f"unsupported block compression {compression}")
        if len(decoded) != uncompressed:
            raise ValueError("block decompression size mismatch")
        chunks.append(decoded)
    data = b"".join(chunks)
    if pos > len(raw):
        raise ValueError("truncated block data")

    for offset, size_node, _, _ in nodes:
        if offset + size_node > len(data):
            raise ValueError("node outside stream")
    return OdinBundle(
        prefix=prefix,
        version=version,
        flags=flags,
        blocks_info_hash=info[:16],
        block_infos=block_infos,
        nodes=nodes,
        data=data,
        odin_offset=odin,
    )


def _compress_block(data: bytes) -> bytes:
    return lz4.block.compress(
        data, mode="high_compression", compression=12, store_size=False
    )


def write_bundle(bundle: OdinBundle, data: bytes, out_path: str | Path) -> Path:
    if len(bundle.nodes) != 1:
        raise ValueError("only single-node Odin bundles are supported")
    node_offset, _, node_flags, node_name = bundle.nodes[0]
    if node_offset != 0 or len(data) < 0:
        raise ValueError("only a single node starting at offset 0 is supported")
    if not bundle.block_infos:
        raise ValueError("bundles without blocks are not supported")

    block_size = bundle.block_infos[0][0]
    block_flags = bundle.block_infos[0][2]
    if block_size <= 0:
        raise ValueError("invalid block size")
    compression = block_flags & 0x3F
    if compression not in (2, 3):
        raise ValueError(f"unsupported block compression {compression}")

    chunks = []
    for start in range(0, len(data), block_size):
        chunks.append(_compress_block(data[start:start + block_size]))
    block_infos = []
    for start in range(0, len(data), block_size):
        size_uncompressed = min(block_size, len(data) - start)
        block_infos.append((size_uncompressed, len(chunks[len(block_infos)]), block_flags))

    info = bytearray()
    info += bundle.blocks_info_hash[:16].ljust(16, b"\0")
    info += struct.pack(">I", len(block_infos))
    for uncompressed, compressed, flags in block_infos:
        info += struct.pack(">IIH", uncompressed, compressed, flags)
    info += struct.pack(">I", 1)
    info += struct.pack(">QQI", 0, len(data), node_flags)
    info += node_name.encode("utf-8") + b"\0"

    compressed_info = _compress_block(bytes(info))
    prefix = bundle.prefix
    body = bytearray()
    body += MAGIC + b"\0" * 4
    body += bytes([bundle.version])
    body += (0).to_bytes(8, "big")  # bundle size, filled after layout
    body += len(compressed_info).to_bytes(4, "big")
    body += len(info).to_bytes(4, "big")
    body += bundle.flags.to_bytes(4, "big")
    body += b"\0" * (HEADER_SIZE - len(body))

    data_start = _align(HEADER_SIZE + len(compressed_info))
    body += compressed_info
    body += b"\0" * (data_start - len(body))
    body += b"".join(chunks)
    body[9:17] = len(body).to_bytes(8, "big")

    result = prefix + bytes(body)
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(result)
    return out
