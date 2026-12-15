// lib/domain/entities/galaxy_space.dart
//
// 星空View のデータ(Web の webapp/src/lib/space/starLook.ts の GalaxyStar と galaxyGroups.ts の GalaxyGroup と同じ形)。
// 設計: contents_generation/test_codes/learning_galaxy/06_space_view_plan.md、07_groups_storage_display_plan.md

class GalaxyStarChild {
  const GalaxyStarChild({required this.kind, required this.title, this.description = '', this.quote, this.strength});

  /// experience / trait / value / interest / idea / aspiration / insight(講義の星は 'topic')
  final String kind;
  final String title;
  final String description;
  final String? quote;

  /// weak / medium / strong(講義の星には無い)
  final String? strength;

  static GalaxyStarChild? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final attrs = raw['attributes'];
    final strength = attrs is Map ? attrs['strength'] : null;
    return GalaxyStarChild(
      kind: raw['kind'] is String ? raw['kind'] as String : 'topic',
      title: raw['title'] is String ? raw['title'] as String : '',
      description: raw['description'] is String ? raw['description'] as String : '',
      quote: raw['quote'] is String ? raw['quote'] as String : null,
      strength: strength is String ? strength : null,
    );
  }
}

class GalaxyStar {
  const GalaxyStar({
    required this.id,
    required this.title,
    required this.description,
    required this.source,
    required this.sourceId,
    required this.occurredAt,
    required this.children,
    required this.color,
  });

  final String id;
  final String title;
  final String description;

  /// 'lecture' | 'chat' | ...
  final String source;
  final String? sourceId;

  /// 元の出来事の日時(ISO 8601 の文字列のまま。並べ替えと「生まれたて」の判定に使う)
  final String occurredAt;
  final List<GalaxyStarChild> children;

  /// 0〜1。星が生まれたときに決める色の位置(まだ無いこともある)
  final double? color;
}

enum GalaxyGroupKind { nebula, constellation }

enum GalaxyMemberRole { member, core, turn }

class GalaxyGroupMember {
  const GalaxyGroupMember(this.starId, this.role);
  final String starId;
  final GalaxyMemberRole role;
}

/// 星座の絵の1本の線(SVG のパス、1000×1000、y 下向き)。
class ConstellationStroke {
  const ConstellationStroke({required this.d, required this.w, required this.dash, required this.fill});
  final String d;

  /// bold / medium / thin
  final String w;
  final bool dash;
  final bool fill;
}

class ConstellationDot {
  const ConstellationDot(this.x, this.y, this.r);
  final double x;
  final double y;
  final double? r;
}

class ConstellationArt {
  const ConstellationArt(this.strokes, this.dots);
  final List<ConstellationStroke> strokes;
  final List<ConstellationDot> dots;

  static ConstellationArt? fromJson(Object? raw) {
    if (raw is! Map || raw['art'] is! List) return null;
    final strokes = <ConstellationStroke>[];
    for (final a in raw['art'] as List) {
      if (a is Map && a['d'] is String) {
        final w = a['w'];
        strokes.add(ConstellationStroke(
          d: a['d'] as String,
          w: w == 'bold' || w == 'thin' ? w as String : 'medium',
          dash: a['dash'] == true,
          fill: a['fill'] == true,
        ));
      }
    }
    final dots = <ConstellationDot>[];
    for (final d in raw['dots'] is List ? raw['dots'] as List : const []) {
      if (d is Map && d['x'] is num && d['y'] is num) {
        dots.add(ConstellationDot((d['x'] as num).toDouble(), (d['y'] as num).toDouble(), (d['r'] as num?)?.toDouble()));
      }
    }
    return ConstellationArt(strokes, dots);
  }
}

class ConstellationPoint {
  const ConstellationPoint({required this.starId, required this.name, required this.x, required this.y});
  final String starId;
  final String name;
  final double x;
  final double y;
}

class ConstellationLine {
  const ConstellationLine(this.a, this.b, this.part);
  final String a;
  final String b;
  final String part;
}

class ConstellationLayout {
  const ConstellationLayout(this.points, this.lines);
  final List<ConstellationPoint> points;
  final List<ConstellationLine> lines;

  static ConstellationLayout? fromJson(Object? raw) {
    if (raw is! Map || raw['points'] is! List) return null;
    final points = <ConstellationPoint>[];
    for (final p in raw['points'] as List) {
      if (p is Map && p['star_id'] is String && p['x'] is num && p['y'] is num) {
        points.add(ConstellationPoint(
          starId: p['star_id'] as String,
          name: p['name'] is String ? p['name'] as String : '',
          x: (p['x'] as num).toDouble(),
          y: (p['y'] as num).toDouble(),
        ));
      }
    }
    final lines = <ConstellationLine>[];
    for (final l in raw['lines'] is List ? raw['lines'] as List : const []) {
      if (l is Map && l['a'] is String && l['b'] is String) {
        lines.add(ConstellationLine(l['a'] as String, l['b'] as String, l['part'] is String ? l['part'] as String : ''));
      }
    }
    return ConstellationLayout(points, lines);
  }
}

class GalaxyGroup {
  const GalaxyGroup({
    required this.id,
    required this.kind,
    required this.slot,
    required this.name,
    required this.summary,
    required this.story,
    required this.shape,
    required this.art,
    required this.layout,
    required this.bornAt,
    required this.members,
  });

  final String id;
  final GalaxyGroupKind kind;

  /// その人の中で、種類ごとに生まれた順(場所はここから決まる)
  final int slot;
  final String name;
  final String summary;
  final String? story;
  final String? shape;
  final ConstellationArt? art;
  final ConstellationLayout? layout;
  final String bornAt;
  final List<GalaxyGroupMember> members;

  GalaxyGroup withMembers(List<GalaxyGroupMember> m) => GalaxyGroup(
        id: id, kind: kind, slot: slot, name: name, summary: summary, story: story, shape: shape,
        art: art, layout: layout, bornAt: bornAt, members: m,
      );
}

/// 見せるまとまりだけにする(設計 07 の 2-3。Web の visibleGroups と同じ)。
/// - 星雲: 見えない星(ゴミ箱など)をメンバーから外す。0個なら出さない。
/// - 星座: 見えない星が1つでもあれば出さない。配置が無いものも出さない。
List<GalaxyGroup> visibleGalaxyGroups(List<GalaxyGroup> groups, Set<String> liveStarIds) {
  final out = <GalaxyGroup>[];
  for (final g in groups) {
    if (g.kind == GalaxyGroupKind.nebula) {
      final members = g.members.where((m) => liveStarIds.contains(m.starId)).toList();
      if (members.isNotEmpty) out.add(g.withMembers(members));
    } else if (g.layout != null && g.members.isNotEmpty && g.members.every((m) => liveStarIds.contains(m.starId))) {
      out.add(g);
    }
  }
  return out;
}
