# /// script
# dependencies = ["polib"]
# ///
# エラー・警告・メッセージの日本語訳（gettext）を更新する．Rtools の msgmerge・msgfmt の代わり．
#
# 使い方（パッケージのフォルダで）:
#   1. Rscript -e 'tools::xgettext2pot(".", "po/R-anovaflow.pot", name = "anovaflow", version = "<版>", bugs = "https://github.com/YukiInoueNakata/anovaflow/issues")'
#   2. uv run data-raw/po_update.py
#      po/R-ja.po を pot に合わせ（新しい文を足し，消えた文は外す．訳は残す），
#      inst/po/ja/LC_MESSAGES/R-anovaflow.mo を書く．
#   3. 訳の無い文があれば一覧を出して終了コード 1．po/R-ja.po の msgstr を書いて 2 をやり直す．
#
# 書式の %s・%d の数が原文と訳で違えば止める（R の sprintf が誤る）．語順を変えるときは %1$s のように番号で書く
# （番号で書くなら全部を番号で書き，原文のすべての引数を使う）．
import pathlib
import re
import sys

import polib

ROOT = pathlib.Path(__file__).resolve().parent.parent
POT = ROOT / "po" / "R-anovaflow.pot"
PO = ROOT / "po" / "R-ja.po"
MO = ROOT / "inst" / "po" / "ja" / "LC_MESSAGES" / "R-anovaflow.mo"

SPEC = re.compile(r"%(?:(\d+)\$)?[-#0 +]*\d*(?:\.\d+)?([sdifeEgGxX%])")


def specs(s):
    out = []
    for m in SPEC.finditer(s):
        if m.group(2) == "%":
            continue
        out.append((m.group(1), m.group(2)))
    return out


def check_format(msgid, msgstr):
    a = specs(msgid)
    b = specs(msgstr)
    if not b and not a:
        return None
    if any(pos for pos, _ in b):
        if not all(pos for pos, _ in b):
            return "番号つきと番号なしの %s が混ざっている"
        idx = {int(pos): t for pos, t in b}
        if sorted(idx) != list(range(1, len(a) + 1)):
            return f"番号が 1..{len(a)} をちょうど使っていない"
        for i, (_, t) in enumerate(a, start=1):
            if idx[i] != t:
                return f"{i} 番目の型が違う（原文 {t}，訳 {idx[i]}）"
        return None
    if [t for _, t in a] != [t for _, t in b]:
        return f"%s・%d の並びが違う（原文 {[t for _, t in a]}，訳 {[t for _, t in b]}）"
    return None


def main():
    pot = polib.pofile(str(POT), encoding="utf-8")
    old = polib.pofile(str(PO), encoding="utf-8") if PO.exists() else None
    po = polib.POFile(encoding="utf-8")
    po.metadata = {
        "Project-Id-Version": pot.metadata.get("Project-Id-Version", "anovaflow"),
        "Report-Msgid-Bugs-To": pot.metadata.get("Report-Msgid-Bugs-To", ""),
        "Language": "ja",
        "MIME-Version": "1.0",
        "Content-Type": "text/plain; charset=UTF-8",
        "Content-Transfer-Encoding": "8bit",
        "Plural-Forms": "nplurals=1; plural=0;",
    }
    keep = {e.msgid: e.msgstr for e in old} if old else {}
    for e in pot:
        po.append(polib.POEntry(msgid=e.msgid, msgstr=keep.get(e.msgid, "")))
    dropped = [k for k in keep if k not in {e.msgid for e in pot}]
    po.save(str(PO))
    missing = [e.msgid for e in po if not e.msgstr]
    bad = []
    for e in po:
        if e.msgstr:
            why = check_format(e.msgid, e.msgstr)
            if why:
                bad.append((e.msgid, why))
    if dropped:
        print(f"消えた文 {len(dropped)} 件を po から外した:")
        for k in dropped:
            print("  -", k)
    if bad:
        print(f"書式が合わない訳 {len(bad)} 件（.mo は書かない）:")
        for k, why in bad:
            print("  -", k, "→", why)
        sys.exit(1)
    MO.parent.mkdir(parents=True, exist_ok=True)
    done = polib.POFile(encoding="utf-8")
    done.metadata = po.metadata
    for e in po:
        if e.msgstr:
            done.append(e)
    done.save_as_mofile(str(MO))
    print(f"文 {len(po)} 件．訳あり {len(po) - len(missing)} 件 → {MO.relative_to(ROOT)}")
    if missing:
        print(f"訳の無い文 {len(missing)} 件:")
        for k in missing:
            print("  -", k)
        sys.exit(1)


if __name__ == "__main__":
    main()
