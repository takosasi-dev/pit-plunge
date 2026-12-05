"""同梱する字体 Noto Sans JP を、画面に出す文字だけに絞る(core/strings.gd ほか core/・ui/・save/ の .gd の文字列リテラルの全文字と ASCII)。
区画の検査の理由(chunk_store.gd・shaft.gd)も画面に出る(§10)ので、strings.gd の外の文字列も入れる。
原本は google/fonts の固定コミットから取り、sha256 を照らす。tools/font_src/ に置き、git には入れない(.gdignore で Godot にも取り込ませない)。
strings.gd を変えたら回し直す(tests/test_font.gd が「strings.gd の全部の字が字体にある」を見る)。
写し元: knock-chain の tools/subset_font.py(コミット e399a71。その元は dash-cut、コミット 0463461)。読むファイルを core/・ui/・save/ に広げた。

    pip install fonttools
    python tools/subset_font.py
"""

import hashlib
import re
import sys
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
URL = "https://raw.githubusercontent.com/google/fonts/295d98a7a0c17c68f1341eaeea354e7960ea70d3/ofl/notosansjp/NotoSansJP%5Bwght%5D.ttf"
SHA256 = "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f"
SRC = ROOT / "tools" / "font_src" / "NotoSansJP.ttf"
OUT = ROOT / "assets" / "fonts" / "NotoSansJP-Subset.ttf"
ASCII = "".join(chr(c) for c in range(0x20, 0x7F))


SOURCES = ["core", "ui", "save"]  # tests/test_font.gd も同じフォルダの文字列リテラルを見る


def strings_chars() -> set[str]:
    out: set[str] = set()
    for folder in SOURCES:
        for f in sorted((ROOT / folder).glob("*.gd")):
            text = f.read_text(encoding="utf-8")
            out |= set("".join(re.findall(r'"((?:[^"\\\n]|\\.)*)"', text)))
    return out


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    chars = set(ASCII) | {c for c in strings_chars() if c.isprintable()}
    if not SRC.exists():
        SRC.parent.mkdir(parents=True, exist_ok=True)
        print(f"取得: {URL}")
        urllib.request.urlretrieve(URL, SRC)
    (SRC.parent / ".gdignore").touch()
    digest = hashlib.sha256(SRC.read_bytes()).hexdigest()
    if digest != SHA256:
        sys.exit(f"{SRC} の sha256 が違う: {digest}(消して取り直す)")
    font = TTFont(SRC)
    options = subset.Options()
    options.layout_features = ["*"]
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=[ord(c) for c in chars])
    subsetter.subset(font)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUT)
    missing = sorted(c for c in chars if ord(c) not in font.getBestCmap())
    print(f"{OUT.name}: {SRC.stat().st_size:,} -> {OUT.stat().st_size:,} バイト、{len(chars)} 文字")
    if missing:
        print(f"  原本に無い文字: {''.join(missing)}")


if __name__ == "__main__":
    main()
