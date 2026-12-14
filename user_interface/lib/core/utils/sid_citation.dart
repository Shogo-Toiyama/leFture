/// SID引用記法のパース/修復/除去ヘルパー。
///
/// バックエンドのLLMが生成するコンテンツ(deep_notes, review_cards, summary等)には
/// `⟦s000011-s000014⟧` のような形式でトランスクリプト文への引用が埋め込まれる。
///
/// 正規のフォーマット:
///   - 二重角カッコ ⟦ (U+27E6) と ⟧ (U+27E7) で囲まれる
///   - 中身は小文字の `s` + 0埋め6桁の数字 (例: s000042)
///   - 複数はカンマ区切り: ⟦s000010, s000015⟧
///   - 範囲はハイフン区切り: ⟦s000010-s000015⟧
///
/// ただしLLM出力なので揺れがある前提でパースする:
///   - 閉じカッコの欠落 (⟦s000010 のまま文末/次のカッコまで)
///   - 大文字の S
///   - 数字が6桁でない (s42, s0042 など)
///   - 全角/類似Unicode文字のカンマ・ハイフン (、 ， – — − ‐ など)
///   - 類似の角カッコ (〚〛 [[ ]] など)
library;

/// 1つの引用グループ(⟦...⟧ 1個分)のパース結果。
import 'markdown_fences.dart';

class SidCitation {
  const SidCitation({
    required this.raw,
    required this.start,
    required this.end,
    required this.sids,
  });

  /// 元テキスト内でマッチした生の文字列 (例: "⟦s000010-s000012⟧")
  final String raw;

  /// 元テキスト内での開始オフセット
  final int start;

  /// 元テキスト内での終了オフセット (exclusive)
  final int end;

  /// 展開済みのSID番号リスト (範囲は展開される)。
  /// 例: ⟦s000010-s000012⟧ → [10, 11, 12]
  final List<int> sids;

  /// "s000010" 形式の文字列リスト
  List<String> get sidStrings => sids.map(formatSid).toList();
}

/// SID番号を正規の "s000042" 形式にフォーマットする。
String formatSid(int number) => 's${number.toString().padLeft(6, '0')}';

// 開きカッコとして受け付ける表記 (揺れ含む。'[' は一重カッコの厳格SID判定用で最後に置く)
const _openBrackets = ['⟦', '〚', '[[', '['];
// 閉じカッコとして受け付ける表記 (揺れ含む)
const _closeBrackets = ['⟧', '〛', ']]'];

// ハイフン/ダッシュとして受け付ける文字 (ASCII - / 各種Unicodeダッシュ / 全角)
const _dashChars = '-‐‑‒–—―−－~〜～';
// カンマとして受け付ける文字 (ASCII , / 全角 / 読点 / セミコロン)
const _commaChars = ',，、;；';

final _strictSidItemPattern = RegExp(
  r'^\s*[sS]\s*(?:0\d{1,5}|\d{4,6})'
  r'(?:\s*[' + _dashChars + r']\s*[sS]\s*(?:0\d{1,5}|\d{4,6}))?\s*$',
);

bool _isStrictSidBody(String body) {
  final parts = body.split(RegExp('[$_commaChars]')).where((p) => p.trim().isNotEmpty).toList();
  if (parts.isEmpty) return false;
  return parts.every(_strictSidItemPattern.hasMatch);
}

/// 中身の "s000010-s000012, s000020" のような文字列をSID番号リストに展開する。
/// パースできない断片は黙って読み飛ばす(全体を失敗させない)。
List<int> _parseSidBody(String body) {
  final sids = <int>[];

  // カンマ類で分割
  final parts = body.split(RegExp('[$_commaChars]'));
  final sidPattern = RegExp(r'[sS]\s*0*(\d{1,6})');

  for (final part in parts) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;

    // ダッシュ類が含まれていれば範囲として扱う
    final rangeSplit = trimmed.split(RegExp('[$_dashChars]'));
    if (rangeSplit.length >= 2) {
      final fromMatch = sidPattern.firstMatch(rangeSplit.first);
      final toMatch = sidPattern.firstMatch(rangeSplit.last);
      if (fromMatch != null && toMatch != null) {
        var from = int.parse(fromMatch.group(1)!);
        var to = int.parse(toMatch.group(1)!);
        if (from > to) {
          // 逆順は入れ替えて救済
          final tmp = from;
          from = to;
          to = tmp;
        }
        // 異常に広い範囲はLLMの暴走とみなして端点のみ採用
        if (to - from > 5000) {
          sids..add(from)..add(to);
        } else {
          for (var i = from; i <= to; i++) {
            sids.add(i);
          }
        }
        continue;
      }
    }

    // 単体SID
    final single = sidPattern.firstMatch(trimmed);
    if (single != null) {
      sids.add(int.parse(single.group(1)!));
    }
  }

  return sids;
}

/// テキスト中の全SID引用を検出してパースする。
///
/// 閉じカッコが無い場合は、開きカッコ以降の「SID引用として妥当な部分」までを
/// 引用とみなして自動修復する。
List<SidCitation> parseSidCitations(String text) {
  final results = <SidCitation>[];
  final fences = fencedCodeRanges(text).toList();
  var fenceIndex = 0;

  final openPattern = RegExp(_openBrackets.map(RegExp.escape).join('|'));
  final closePattern = RegExp(_closeBrackets.map(RegExp.escape).join('|'));

  var searchStart = 0;
  while (searchStart < text.length) {
    final openMatch = openPattern.firstMatch(text.substring(searchStart));
    if (openMatch == null) break;

    final openStart = searchStart + openMatch.start;
    while (fenceIndex < fences.length && fences[fenceIndex].end <= openStart) {
      fenceIndex++;
    }
    final fence = fenceIndex < fences.length ? fences[fenceIndex] : null;
    if (fence != null && openStart >= fence.start) {
      searchStart = fence.end;
      continue;
    }
    final bodyStart = searchStart + openMatch.end;
    final openToken = openMatch.group(0)!;

    if (openToken == '[') {
      // 一重カッコは厳格に閉じる ']' まで（改行や別の '[' を跨がない）かつ中身が厳格SIDのみの場合だけ採用する。
      final rest = text.substring(bodyStart, fence?.start);
      final closeIdx = rest.indexOf(']');
      final newlineIdx = rest.indexOf('\n');
      final nextSingleOpenIdx = rest.indexOf('[');
      if (closeIdx != -1 &&
          (newlineIdx == -1 || closeIdx < newlineIdx) &&
          (nextSingleOpenIdx == -1 || closeIdx < nextSingleOpenIdx)) {
        final bodyEnd = bodyStart + closeIdx;
        final citationEnd = bodyEnd + 1;
        final body = text.substring(bodyStart, bodyEnd);
        if (_isStrictSidBody(body)) {
          final sids = _parseSidBody(body);
          if (sids.isNotEmpty) {
            results.add(SidCitation(
              raw: text.substring(openStart, citationEnd),
              start: openStart,
              end: citationEnd,
              sids: sids,
            ));
            searchStart = citationEnd;
            continue;
          }
        }
      }
      searchStart = openStart + 1;
      continue;
    }

    final closePatternForDouble = closePattern;
    final doubleOpenPattern = RegExp(['⟦', '〚', '[['].map(RegExp.escape).join('|'));
    final closeMatch = closePatternForDouble.firstMatch(text.substring(bodyStart));
    // 次の開きカッコの位置 (閉じ忘れ判定用)
    final nextOpenMatch = doubleOpenPattern.firstMatch(text.substring(bodyStart));

    int bodyEnd;
    int citationEnd;
    if (closeMatch != null &&
        (nextOpenMatch == null || closeMatch.start < nextOpenMatch.start)) {
      // 正常ケース: 対応する閉じカッコがある
      bodyEnd = bodyStart + closeMatch.start;
      citationEnd = bodyStart + closeMatch.end;
    } else {
      // 修復ケース: 閉じカッコが無い。
      // SID引用として意味を成す文字 (s/S/数字/区切り/空白) が続く範囲までを引用とみなす。
      final validBodyChar = RegExp('[sS0-9 \t$_dashChars$_commaChars]');
      var cursor = bodyStart;
      while (cursor < (fence?.start ?? text.length) && validBodyChar.hasMatch(text[cursor])) {
        cursor++;
      }
      bodyEnd = cursor;
      citationEnd = cursor;
    }

    final body = text.substring(bodyStart, bodyEnd);
    final sids = _parseSidBody(body);

    // SIDが1つも取れなかった場合は引用ではない(例: 数式や別用途のカッコ)とみなし、
    // このカッコはスキップして次を探す。
    if (sids.isNotEmpty) {
      results.add(SidCitation(
        raw: text.substring(openStart, citationEnd),
        start: openStart,
        end: citationEnd,
        sids: sids,
      ));
    }

    searchStart = citationEnd > openStart ? citationEnd : openStart + 1;
  }

  return results;
}

/// テキストからSID引用記法を取り除いた表示用テキストを返す。
///
/// 引用の前に不自然に残るスペースも同時に整理する。
/// 例: "components ⟦s000011-s000014⟧." → "components."
String stripSidCitations(String text) {
  final citations = parseSidCitations(text);
  if (citations.isEmpty) return text;

  final buffer = StringBuffer();
  var cursor = 0;
  for (final c in citations) {
    var chunk = text.substring(cursor, c.start);
    // 引用直前の余分なスペースを削る (改行は保持する)
    chunk = chunk.replaceFirst(RegExp(r'[ \t]+$'), '');
    buffer.write(chunk);
    cursor = c.end;
  }
  buffer.write(text.substring(cursor));

  return buffer.toString();
}

/// 表示用テキスト（引用記号が削られた後）のインデックスから、
/// 元テキスト（引用記号付き）でのインデックスへの変換を行うためのマッピングを作成する。
List<int> buildStrippedToRawMap(String rawText) {
  final citations = parseSidCitations(rawText);
  if (citations.isEmpty) {
    return List.generate(rawText.length + 1, (i) => i);
  }

  final strippedToRaw = <int>[];
  var cursor = 0;

  for (final c in citations) {
    var chunk = rawText.substring(cursor, c.start);
    // 引用直前の余分なスペースを削る
    final trimmedChunk = chunk.replaceFirst(RegExp(r'[ \t]+$'), '');
    final trimmedLen = trimmedChunk.length;

    for (var i = 0; i < trimmedLen; i++) {
      strippedToRaw.add(cursor + i);
    }
    cursor = c.end;
  }

  final remaining = rawText.substring(cursor);
  for (var i = 0; i < remaining.length; i++) {
    strippedToRaw.add(cursor + i);
  }
  
  // 終端文字位置の対応も含めるため、最後に rawText.length を追加
  strippedToRaw.add(rawText.length);

  return strippedToRaw;
}

/// 元テキスト（引用記号付き）のインデックスから、
/// 表示用テキスト（引用記号が削られた後）のインデックスへの変換を行うためのマッピングを作成する。
List<int> buildRawToStrippedMap(String rawText) {
  final citations = parseSidCitations(rawText);
  final rawToStripped = List<int>.filled(rawText.length + 1, 0);
  if (citations.isEmpty) {
    for (var i = 0; i <= rawText.length; i++) {
      rawToStripped[i] = i;
    }
    return rawToStripped;
  }

  var currentStrippedLen = 0;
  var cursor = 0;

  for (final c in citations) {
    var chunk = rawText.substring(cursor, c.start);
    // 引用直前の余分なスペースを削る
    final trimmedChunk = chunk.replaceFirst(RegExp(r'[ \t]+$'), '');
    final trimmedLen = trimmedChunk.length;
    final originalChunkLen = chunk.length;

    // chunkの削られなかった部分
    for (var i = 0; i < trimmedLen; i++) {
      rawToStripped[cursor + i] = currentStrippedLen + i;
    }
    
    // chunkの削られたスペース部分
    final strippedPosAfterChunk = currentStrippedLen + trimmedLen;
    for (var i = trimmedLen; i < originalChunkLen; i++) {
      rawToStripped[cursor + i] = strippedPosAfterChunk;
    }

    // 引用部分 c.start 〜 c.end
    for (var i = c.start; i < c.end; i++) {
      rawToStripped[i] = strippedPosAfterChunk;
    }

    currentStrippedLen += trimmedLen;
    cursor = c.end;
  }

  // 残りの部分
  final remaining = rawText.substring(cursor);
  for (var i = 0; i < remaining.length; i++) {
    rawToStripped[cursor + i] = currentStrippedLen + i;
  }
  
  // 終端文字
  rawToStripped[rawText.length] = currentStrippedLen + remaining.length;

  return rawToStripped;
}
