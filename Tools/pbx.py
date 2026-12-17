"""Register new resource files in the checked-in Xcode project, next to an existing sibling.

python3 Tools/pbx.py <sibling> <new file>...   e.g. python3 Tools/pbx.py horn.wav crack.wav rumble.wav
Mirrors the sibling's build file, file reference, group entry and Resources phase entry.
Regenerating with XcodeGen from project.yml gives the same result on macOS.
"""
import hashlib, re, sys
from pathlib import Path

project = Path(__file__).resolve().parent.parent / "Elderwatch.xcodeproj/project.pbxproj"
sibling, names = sys.argv[1], sys.argv[2:]
s = project.read_text()
ref = re.search(r"\t\t(\w{24}) /\* " + re.escape(sibling) + r" \*/ = \{isa = PBXFileReference;[^\n]*\n", s)
build = re.search(r"\t\t(\w{24}) /\* " + re.escape(sibling) + r" in Resources \*/ = \{isa = PBXBuildFile;[^\n]*\n", s)
assert ref and build, f"{sibling} is not a resource in the project"
for name in names:
    if f"/* {name} */" in s:
        continue
    uid = lambda kind: hashlib.md5((kind + name).encode()).hexdigest()[:24].upper()
    r, b = uid("ref"), uid("build")
    for line, old, new in (
        (ref.group(0), ref.group(1), r), (build.group(0), build.group(1), b),
        (f"\t\t\t\t{ref.group(1)} /* {sibling} */,\n", ref.group(1), r),
        (f"\t\t\t\t{build.group(1)} /* {sibling} in Resources */,\n", build.group(1), b),
    ):
        assert s.count(line) == 1, line
        copy = line.replace(old, new).replace(sibling, name)
        if "fileRef" in copy:
            copy = copy.replace(ref.group(1), r)
        s = s.replace(line, line + copy)
project.write_text(s)
print("Registered", ", ".join(names))
