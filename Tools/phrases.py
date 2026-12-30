"""Pass a folder with Jieba dict.txt and Mozc dictionary00.txt ... dictionary09.txt.
Requires pypinyin 0.55.0 and the OpenCC command line tool only for regeneration.
"""
from collections import defaultdict
import re
import subprocess
from pypinyin import lazy_pinyin
from generate import source, write, fly_code


def chinese():
    counts = {}
    for line in (source / "dict.txt").read_text().splitlines():
        word, count, _ = line.split()
        if re.fullmatch("[一-鿿]{2,6}", word):
            counts[word] = int(count)
    common = "你好 你们好 早上好 晚上好 早安 晚安 晚安啦 再见 谢谢 谢谢你 不客气 不用谢 对不起 没关系 我爱你 我们 你们 北京 北京大学 北京天安门 天安门 中国 中国人 中国人民 中华人民 共和国 你好世界 世界 中国台湾 台湾 台北 香港 输入法 拼音输入法 双拼 苹果 手表 苹果手表 智能手表 繁体 繁体中文 简体中文 中文 中文输入法 今天天气 今天 天气 天气预报 怎么样 很好 现在 明天 晚上 回家 马上 马上到 等一下 吃饭 出发 我到了 我在路上 没问题 加油 辛苦了 好的 收到 恭喜 新年快乐 生日快乐 朋友 早上 下午 可以 测试 计算机 人工智能 重庆 银行 音乐 西安 方案 反感 长安 上海 工作 学习 学生 学校".split()
    words = list(dict.fromkeys(common + sorted(counts, key=counts.get, reverse=True)[:45000]))
    converted = subprocess.check_output(["opencc", "-c", "s2tw.json"], text=True,
                                        input="\n".join(words)).splitlines()
    assert len(converted) == len(words)
    py, fly = defaultdict(list), defaultdict(list)
    for word, trad in zip(words, converted):
        keys = lazy_pinyin(word)
        code = "".join(keys)
        if not re.fullmatch("[a-z]{2,24}", code):
            continue
        py[code].append(word if word == trad else word + "|" + trad)
        short = "".join(map(fly_code, keys))
        if len(short) == len(keys) * 2:
            fly[short].append(word)
    write("Phrases", py)
    write("FlyWords", fly)


def japanese():
    entries = {}
    for i in range(10):
        with (source / f"dictionary0{i}.txt").open() as file:
            for line in file:
                reading, _, _, cost, word, *_ = line.rstrip("\n").split("\t")
                if int(cost) <= 5200 and re.fullmatch("[ぁ-んー]{1,10}", reading) and re.fullmatch("[一-鿿々ぁ-ん]{1,7}", word) and word != reading:
                    k = (reading, word)
                    entries[k] = min(entries.get(k, 9999), int(cost))
    table = defaultdict(list)
    for key, word in sorted(entries, key=entries.get)[:30000]:
        table[key].append(word)
    write("Japanese", table)


chinese()
japanese()
