#!/usr/bin/env python3
"""Fetches ONE file from Godot's export templates archive (task 10.1) without downloading all of it (~1.3 GB).

    python3 tools/fetch_template.py <version> <member> <out_file>
    python3 tools/fetch_template.py 4.7.2 windows_release_x86_64.exe ~/.local/share/godot/export_templates/4.7.2.stable/windows_release_x86_64.exe

The .tpz is a zip: read its central directory with HTTP range requests (curl, so the proxy settings apply), then
only the member's bytes. Standard library + curl only.
"""
import struct
import subprocess
import sys
import zlib

URL = "https://github.com/godotengine/godot-builds/releases/download/{v}-stable/Godot_v{v}-stable_export_templates.tpz"


def fetch(url: str, start: int, end: int) -> bytes:
    return subprocess.run(["curl", "-sSL", "--fail", "-r", f"{start}-{end}", url], check=True,
                          capture_output=True).stdout


def length(url: str) -> int:
    head = subprocess.run(["curl", "-sSIL", "--fail", url], check=True, capture_output=True, text=True).stdout
    sizes = [int(line.split(":", 1)[1]) for line in head.splitlines() if line.lower().startswith("content-length:")]
    return sizes[-1]


def main() -> None:
    version, member, out = sys.argv[1], sys.argv[2], sys.argv[3]
    url = URL.format(v=version)
    total = length(url)
    tail = fetch(url, max(0, total - 65536), total - 1)
    eocd = tail.rfind(b"PK\x05\x06")
    if eocd < 0:
        sys.exit("no zip directory found")
    _, _, _, _, count, cd_size, cd_offset, _ = struct.unpack("<IHHHHIIH", tail[eocd:eocd + 22])
    directory = fetch(url, cd_offset, cd_offset + cd_size - 1)
    pos = 0
    for _ in range(count):
        (_, _, _, _, method, _, _, crc, comp_size, size, name_len, extra_len, comment_len, _, _, _,
         local_offset) = struct.unpack("<IHHHHHHIIIHHHHHII", directory[pos:pos + 46])
        name = directory[pos + 46:pos + 46 + name_len].decode()
        pos += 46 + name_len + extra_len + comment_len
        if name.split("/")[-1] != member:
            continue
        header = fetch(url, local_offset, local_offset + 29)
        local_name, local_extra = struct.unpack("<HH", header[26:30])
        start = local_offset + 30 + local_name + local_extra
        data = fetch(url, start, start + comp_size - 1)
        if method == 8:
            data = zlib.decompressobj(-15).decompress(data)
        if len(data) != size or zlib.crc32(data) != crc:
            sys.exit(f"{member}: the download is damaged (size or CRC doesn't match); try again")
        with open(out, "wb") as f:
            f.write(data)
        print(f"Fetched {name} ({size / 1e6:.1f} MB) -> {out}")
        return
    sys.exit(f"{member} is not in the templates archive")


if __name__ == "__main__":
    main()
