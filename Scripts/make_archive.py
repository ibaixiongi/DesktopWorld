"""Publish only the four signed bundle files, without Finder data or local IDs."""

import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def make_archive(app: Path, output: Path) -> None:
    executable = "Contents/MacOS/DesktopWorld"
    expected = {
        executable,
        "Contents/Info.plist",
        "Contents/Resources/City.icns",
        "Contents/_CodeSignature/CodeResources",
    }
    entries = list(app.rglob("*"))
    if app.is_symlink() or any(p.is_symlink() for p in entries):
        raise ValueError("The app contains a symbolic link")
    if {p.relative_to(app).as_posix() for p in entries if p.is_file()} != expected:
        raise ValueError("Unexpected bundle contents")

    markers = ("/Users/", "/private/var/folders/", "/Volumes/", str(Path.cwd()))
    with ZipFile(output, "x") as archive:
        for rel in sorted(expected):
            data = (app / rel).read_bytes()
            if any(marker.encode(enc) in data for marker in markers
                   for enc in ("utf-8", "utf-16le", "utf-16be")):
                raise ValueError("Local build path found in " + rel)
            # A fresh entry retains executable permissions without copying
            # owner IDs, local timestamps, extended attributes or resource forks.
            info = ZipInfo(app.name + "/" + rel)
            info.create_system = 3
            info.external_attr = (0o100755 if rel == executable else 0o100644) << 16
            archive.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)


if __name__ == "__main__":
    make_archive(Path(sys.argv[1]), Path(sys.argv[2]))
