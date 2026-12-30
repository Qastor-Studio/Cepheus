"""Build offline tables with Python 3.10+. Pass the directory containing
emoji-test.txt and Unihan.zip (Unicode 18.0), and wubi86.dict.yaml (Rime 0.7).
See README for sources. No network access is used during builds.
"""
import plistlib
import re
import sys
import unicodedata
import zipfile
from collections import defaultdict
from pathlib import Path

source = Path(sys.argv[1])
out = Path(__file__).resolve().parents[1] / "Sources/Cepheus/Resources"
pinyin = plistlib.loads((out / "PinyinDictionary.plist").read_bytes())


def write(name, table):
    with (out / (name + ".tsv")).open("w", encoding="utf8") as file:
        for key, values in sorted(table.items()):
            print(key, *dict.fromkeys(values), sep="\t", file=file)


def emoji():
    groups = {}
    group = 0
    for line in (source / "emoji-test.txt").read_text().splitlines():
        if line.startswith("# group:"):
            group += 1
            subgroup = 0
        elif line.startswith("# subgroup:"):
            subgroup += 1
        elif not line.startswith("#") and "; fully-qualified" in line:
            value = "".join(chr(int(c, 16)) for c in line.split(";")[0].split())
            groups.setdefault(str(group), {}).setdefault(str(subgroup), []).append(value)
    (out / "EmojiDictionary.plist").write_bytes(plistlib.dumps(groups, fmt=plistlib.FMT_BINARY))


def wubi():
    rows = defaultdict(list)
    for line in (source / "wubi86.dict.yaml").read_text().splitlines():
        fields = line.split("\t")
        if len(fields) >= 2 and not line.startswith("#") and re.fullmatch("[a-z]+", fields[1]):
            weight = int(fields[2]) if len(fields) > 2 and fields[2].isdigit() else 0
            rows[fields[1]].append((weight, fields[0]))
    write("Wubi86", {k: [s for _, s in sorted(v, key=lambda x: -x[0])] for k, v in rows.items()})


def fly_code(key):
    finals = dict(pair.split(":") for pair in
                  "iu:q ei:w uan:r ue:t ve:t un:y uo:o ie:p ong:s iong:s ing:k uai:k ai:d en:f eng:g "
                  "iang:l uang:l ang:h ian:m an:j ou:z ia:x ua:x iao:n ao:c ui:v in:b".split())
    if key[0] in "aoe":
        code = key if len(key) == 2 else key[0] + finals.get(key, key)
    else:
        initial = key[:2] if key[:2] in ("zh", "ch", "sh") else key[0]
        final = key[len(initial):]
        code = {"zh": "v", "ch": "i", "sh": "u"}.get(initial, initial) + finals.get(final, final)
    return code


def flypy():
    table = defaultdict(list)
    for key, values in pinyin.items():
        code = fly_code(key)
        if len(code) == 2:
            table[code].extend(values)
        if key in ("ju", "qu", "xu", "yu"):
            table[key[0] + "v"].extend(values)
    write("Flypy", table)


def zhuyin(key):
    replacements = {"yi": "i", "yin": "in", "ying": "ing", "you": "iu", "yong": "iong",
                    "wu": "u", "wei": "ui", "wen": "un", "weng": "ueng"}
    key = replacements.get(key, key)
    key = re.sub("^yu", "v", key)
    key = re.sub("^y", "i", key)
    key = re.sub("^w", "u", key)
    key = re.sub("^([jqx])u", r"\1v", key)
    initials = "b p m f d t n l g k h j q x zh ch sh r z c s".split()
    initial = next((i for i in initials if key.startswith(i)), "")
    prefix = dict(zip(initials, "ㄅㄆㄇㄈㄉㄊㄋㄌㄍㄎㄏㄐㄑㄒㄓㄔㄕㄖㄗㄘㄙ")).get(initial, "")
    final = key[len(initial):]
    if final == "i" and initial in initials[14:]:
        return prefix
    finals = "a o e ai ei ao ou an en ang eng er i ia io ie iao iu ian in iang ing u ua uo uai ui uan un uang ueng ong v ve van vn iong".split()
    symbols = "ㄚ ㄛ ㄜ ㄞ ㄟ ㄠ ㄡ ㄢ ㄣ ㄤ ㄥ ㄦ ㄧ ㄧㄚ ㄧㄛ ㄧㄝ ㄧㄠ ㄧㄡ ㄧㄢ ㄧㄣ ㄧㄤ ㄧㄥ ㄨ ㄨㄚ ㄨㄛ ㄨㄞ ㄨㄟ ㄨㄢ ㄨㄣ ㄨㄤ ㄨㄥ ㄨㄥ ㄩ ㄩㄝ ㄩㄢ ㄩㄣ ㄩㄥ".split()
    return prefix + dict(zip(finals, symbols))[final] if final in finals else ""


def traditional():
    data = defaultdict(dict)
    with zipfile.ZipFile(source / "Unihan.zip") as archive:
        for name in ("DictionaryLikeData", "OtherMappings", "Readings", "Variants"):
            for line in archive.read("Unihan_" + name + ".txt").decode().splitlines():
                if not line.startswith("U+"):
                    continue
                point, field, value = line.split("\t")
                if field in ("kCangjie", "kBigFive", "kMandarin", "kHanyuPinyin", "kTraditionalVariant", "kHanyuPinlu"):
                    data[chr(int(point[2:], 16))][field] = value

    tables = {name: defaultdict(list) for name in ["Traditional", "Zhuyin", "Cangjie", "Quick"]}
    rank = {}
    for key, chars in pinyin.items():
        for idx, char in enumerate(chars):
            variants = data[char].get("kTraditionalVariant", "").split()
            alternatives = [chr(int(v[2:], 16)) for v in variants]
            if len(alternatives) > 1 and char in alternatives and "kBigFive" not in data[char]:
                alternatives.remove(char)
            for value in alternatives or [char]:
                rank[value] = min(rank.get(value, 999), idx)
                tables["Traditional"][key].append(value)

    def order(char):
        record = data[char]
        count = sum(map(int, re.findall(r"\((\d+)\)", record.get("kHanyuPinlu", ""))))
        return (-count, rank.get(char, 999), char)

    secondary = defaultdict(list)
    for char in sorted(data, key=order):
        fields = data[char]
        if "kBigFive" not in fields and char not in rank:
            continue
        for code in fields.get("kCangjie", "").lower().split():
            tables["Cangjie"][code].append(char)
            tables["Quick"][code[0] + code[-1:] if len(code) > 1 else code].append(char)
        readings = fields.get("kMandarin", "").split()
        primary = set(readings)
        for item in fields.get("kHanyuPinyin", "").split():
            readings.extend(item.split(":")[-1].split(","))
        for reading in readings:
            raw = unicodedata.normalize("NFD", reading).replace("u\u0308", "v")
            key = "".join(c for c in raw if c.isascii())
            if not key:
                continue
            tables["Traditional"][key].append(char)
            symbols = zhuyin(key)
            if symbols:
                tone = next((t for mark, t in zip("\u0304\u0301\u030c\u0300", "ˉˊˇˋ") if mark in raw), "˙")
                target = tables["Zhuyin"] if reading in primary else secondary
                target[symbols].append(char)
                target[symbols + tone].append(char)
    for code, chars in secondary.items():
        tables["Zhuyin"][code].extend(chars)
    for name, table in tables.items():
        write(name, table)


if __name__ == "__main__":
    emoji()
    wubi()
    flypy()
    traditional()
