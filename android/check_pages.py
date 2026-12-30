"""Verify every 64-bit SO in the exported APK, in addition to zipalign."""
from pathlib import Path
import struct
import sys
import zipfile

def check_pages(apk: Path) -> None:
    seen = set()
    with zipfile.ZipFile(apk) as archive:
        for lib in archive.namelist():
            if not lib.startswith("lib/") or not lib.endswith(".so"):
                continue
            with archive.open(lib) as f:
                header = f.read(64)
                if header[:6] != b"\x7fELF\x02\x01":
                    raise ValueError(f"{lib} is not a little-endian 64-bit ELF")
                phoff, = struct.unpack_from("<Q", header, 32)
                size, count = struct.unpack_from("<HH", header, 54)
                f.seek(phoff)
                segments = [struct.unpack_from("<IIQQQQQQ", f.read(size)) for _ in range(count)]
                alignments = [ph[7] for ph in segments if ph[0] == 1]
                print(lib, "LOAD", alignments)
                if not alignments or min(alignments) < 16384:
                    raise ValueError(f"Bad LOAD alignment in {lib}")
                seen.add(lib)
    for abi in ("arm64-v8a", "x86_64"):
        if f"lib/{abi}/libgodot_android.so" not in seen:
            raise ValueError(f"Missing native Godot library for {abi}")

if __name__ == "__main__":
    check_pages(Path(sys.argv[1]))
