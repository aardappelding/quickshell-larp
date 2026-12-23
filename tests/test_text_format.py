"""Text that can come from outside must not be read as HTML: an <img> tag in it makes Qt
fetch the picture. So every Text that shows a name, title, message or the like is plain text."""
import pathlib
import re
import sys

OUTSIDE = (r"\b(ssid|name|summary|location|body|app|appName|title|subtitle|description|label|sublabel|error|message|notice"
           r"|status|identity|username|placeholder|value|repoLabel|out|wifiText|ethText|pointerNames|supplementaryMessage"
           r"|inputPrompt|wallpaperDir|text)\b")
root = pathlib.Path(sys.argv[1])
bad = []
for file in sorted(root.rglob("*.qml")):
    if "tests" in file.parts:
        continue
    source = file.read_text()
    for m in re.finditer(r"(?<![\w.])(?:Text|component \w+: Text)\s*\{", source):
        depth, i = 1, m.end()
        own = []   # only the Text's own lines, not those of items inside it
        while depth and i < len(source):
            c = source[i]
            depth += (c == "{") - (c == "}")
            if (depth == 1 and c != "}") or (depth == 2 and c == "{"):
                own.append(c)
            i += 1
        own = "".join(own)
        # Up to the next property; a text worked out in a { block } always counts.
        text = re.search(r"(?:^|[\s;])text:\s*((?:.|\n(?!\s*(?:readonly |property |on)?[\w.]+\s*:))*)", own)
        if not text or "textFormat: Text.PlainText" in own:
            continue
        # Leave the quoted parts out; what remains is where the text comes from.
        value = re.split(r";\s*\w[\w.]*:", text.group(1))[0]
        rest = re.sub(r'"(?:\\.|[^"\\])*"', "", value)
        if value.lstrip().startswith("{") or re.search(OUTSIDE, re.sub(r"//.*", "", rest)):
            bad.append(f"{file.relative_to(root)}:{source.count(chr(10), 0, m.start()) + 1}: {' '.join(value.split())[:90]}")
print("\n".join(bad))
print(f"FAIL {len(bad)} texts that are not plain text" if bad else "PASS every outside text is plain text")
sys.exit(bool(bad))
