# Cepheus

A SwiftUI keyboard for watchOS 9 and later. The keyboard and all 16 input methods work offline.

## Usage

Add the Cepheus Swift package to your watch app and link its library product.

```swift
import SwiftUI
import Cepheus

struct NoteField: View {
    @State private var note = ""

    var body: some View {
        CepheusKeyboard("Note", text: $note, isSecure: false, allowEmojis: true) {
            // The binding now contains the submitted text.
        }
    }
}
```

The short form `CepheusKeyboard("Note", text: $note)` starts with English on first use and remembers the last selected layout. Turn the Digital Crown to move the cursor. The bottom-left globe menu initially shows only English. Choose another language in **More Languages** to add it to the three most recently used language groups. The bottom-right key opens Emoji. Simplified Chinese, Traditional Chinese and Japanese each open a list of layouts. The picker also provides system input and settings.

Done submits the draft and Cancel discards it. Enabling Save on Dismiss in `CepheusSettingsView()` saves when the keyboard closes. Rotate the Digital Crown to move the caret. Double-tap Shift for Caps Lock.

Use `CepheusKeyboard("Password", text: $password, isSecure: true)` for a masked field. The eye temporarily reveals the draft. Secure fields disable Emoji, system input and word learning. The caller receives the actual text through the binding.

`CepheusKeyboard.supportsNativeKeyboard()` returns a Bool based on the watch’s display width in points. It estimates device support for the watchOS onscreen keyboard. Language and input context can still affect availability. The check does not switch keyboards.

## Input methods

The public enum is `CepheusInputMethods`. All layouts are available through the picker.

| Case | Layout | Example |
| --- | --- | --- |
| `.enABC` | English QWERTY | Shift and Caps Lock |
| `.zhHansPinyin` | Simplified Pinyin | `nihao` → 你好 |
| `.zhHansWubi` | Wubi 86, including short codes and phrases | `khlg` → 中国 |
| `.zhHansFlypyShuangpin` | Xiaohe double Pinyin | `vsgo` → 中国 |
| `.zhHantPinyin` | Traditional Pinyin | `zhongguo` → 中國 |
| `.zhHantZhuyin` | Zhuyin with optional tone marks | ㄋㄧˇ → 你 |
| `.zhHantCangjie` | Cangjie roots | 人弓火 (`onf`) → 你 |
| `.zhHantQuick` | First and last Cangjie roots | 人火 (`of`) → 你 |
| `.jaKana` | Japanese kana flick keyboard | にほん → 日本 |
| `.jaRomaji` | Romaji to hiragana, katakana and dictionary kanji | `nihon` → にほん, ニホン, 日本 |
| `.koDubeolsik` | Two-set Hangul | ㅎㅏㄴㄱㅡㄹ → 한글 |
| `.frAZERTY` | French AZERTY | é, à, ç |
| `.deQWERTZ` | German QWERTZ | ä, ö, ü, ß |
| `.esQWERTY` | Spanish QWERTY | ñ, á, ¿ |
| `.ruJCUKEN` | Russian ЙЦУКЕН | ё, щ, ъ |
| `.arArabic` | Arabic, right-to-left editing | مرحبا |

Type a Pinyin prefix such as `w` to see 我 and 王. Tap a candidate to replace its code. Use the arrows to page. The space key becomes Select and accepts the first visible candidate. The shaded text marks the range this choice replaces. Select each Wubi, Cangjie, Quick or Zhuyin code before entering another. Japanese accepts one reading at a time. Emoji rendering depends on the system font.

On the kana pad, tap for the centre kana or flick left, up, right or down for the other four kana. For example, flick な left for に, は down for ほ and わ up for ん. Repeated taps cycle the same group. Tap ゛小゜ to cycle small or voiced forms. Use 数, 英 and あ for numbers, Latin letters and kana. During conversion, 次候補 highlights the next suggestion and 確定 commits the highlighted choice or keeps unconverted kana. In French, Spanish and Arabic, open 123, then #+= and the language-specific key for additional letters.

## Candidate selection and privacy

Simplified and Traditional Pinyin and Flypy suggest phrases alongside single characters. For example, enter `nihaoshijie` and select 你好 to continue choosing a word for `shijie`. The keyboard checks up to 24 Pinyin letters or 12 Flypy keys, reusing previous matches on append. The tables are bundled and searched by code.

Learning is enabled by default for nonsecure fields. Only explicitly selected Chinese and Japanese candidates and their codes are counted. Each layout has its own ranking. Other languages omit the candidate bar. The editor buffers selections until submission, then saves up to 256 counts in the host app’s local UserDefaults. Cancel discards pending selections. Turning off **Remember frequently used choices** clears learned rankings, recent Emoji and language history. The globe menu then offers English and More Languages without remembering selections. The next keyboard session starts in English.

## Data and tests

The project includes generated data, so normal builds require no scripts or network access. To regenerate the tables with Python 3.10+, place the following inputs in one directory and run `python3 Tools/generate.py /path/to/inputs`.

- [Unicode 18.0 emoji-test.txt](https://www.unicode.org/Public/18.0.0/emoji/emoji-test.txt) supplies the fully qualified sequences.
- [Unicode 18.0 Unihan.zip](https://www.unicode.org/Public/18.0.0/ucd/Unihan.zip) supplies traditional variants, Mandarin readings and Cangjie codes. The traditional repertoire uses Big5 characters and variants of the original Cepheus Pinyin entries.
- [Rime wubi86.dict.yaml 0.7](https://github.com/rime/rime-wubi/blob/master/wubi86.dict.yaml) supplies the separate LGPL-3.0 Wubi table. See the bundled [notices](Sources/Cepheus/Resources/Notices) for attribution and licenses.
- Flypy codes follow the [Xiaohe layout](https://github.com/rime/rime-double-pinyin/blob/master/double_pinyin_flypy.schema.yaml) and use the original Cepheus Pinyin candidates.

To regenerate the word tables, run `python3 Tools/phrases.py /path/to/inputs` with pypinyin 0.55.0 and the OpenCC CLI installed. Supply [Jieba dict.txt](https://github.com/fxsjy/jieba/blob/master/jieba/dict.txt) and [Mozc dictionary00.txt through dictionary09.txt](https://github.com/google/mozc/tree/master/src/data/dictionary_oss). The generator uses common Chinese words plus a frequency-ranked subset of Jieba, and a cost-ranked subset of Mozc. See the bundled notices for the source licenses.

In Xcode, select the Cepheus scheme and an Apple Watch simulator, then run Product → Test.

## Attribution

Please display “Powered by Cepheus” or “Powered by Qastor Cepheus” somewhere accessible in your app. You can also include `CepheusSettingsView()` or `CepheusCreditView()` in settings.

## Credits
**ThreeManager785**
- Develop
- Data Collection
- Design

**WindowsMEMZ**
- Chinese Dictionary Sorting
- Debug
- Inspiration

**Linecom**
- Feedbacks

**Captain Log**
- Chinese Character List in Frequency
> 转自船长日志, 本文链接地址: http://www.cslog.cn/Content/word-frequency-list-of-chinese/

**Every Developer & User**
- Really appreaciate for every developer supporing Cepheus, thank you for your patient reading README and using Cepheus.
- And appreaciate for users, which gives me confident to do development further. 

## Privacy
Cepheus collects emojis that are recently used and could be turned off manually.

No any other datas are collected. No data are shared or uploaded to neither other devices nor the Internet.

Cepheus won't be able to know what you've typed.

## Links

https://youtu.be/KvmheS6RhJw

https://www.bilibili.com/video/BV1aw4m1X7m9/?spm_id_from=..search-card.all.click&vd_source=56037b56048bedd71c28cd497f5de805

