# Gibt eine Logdatei als GitHub-Annotationen aus (in Bloecken), weil Logs ueber die Session nicht lesbar sind.
# Aufruf: annotate.py <titel> <datei> [max_bloecke]
import sys

title, path = sys.argv[1], sys.argv[2]
blocks = int(sys.argv[3]) if len(sys.argv) > 3 else 6
text = open(path, encoding="utf-8", errors="replace").read()
size = 3000
chunks = [text[i:i + size] for i in range(0, len(text), size)] or [""]
for i, c in enumerate(chunks[:blocks]):
    msg = c.replace("%", "%25").replace("\r", "").replace("\n", "%0A")
    print(f"::error title={title} ({i + 1}/{min(len(chunks), blocks)})::{msg}")
