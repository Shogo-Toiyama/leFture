// golden.json(Web のコードから作った作り物のデータ)を Dart の形にする。テストどうしで使い回す。

import 'package:lefture/domain/entities/galaxy_space.dart';

GalaxyStar goldenStar(Map j) => GalaxyStar(
      id: j['id'] as String,
      title: j['title'] as String,
      description: j['description'] as String,
      source: j['source'] as String,
      sourceId: j['sourceId'] as String?,
      occurredAt: j['occurredAt'] as String,
      children: [for (final c in j['children'] as List) GalaxyStarChild.fromJson(c)!],
      color: (j['color'] as num?)?.toDouble(),
    );

GalaxyGroup goldenGroup(Map j) => GalaxyGroup(
      id: j['id'] as String,
      kind: j['kind'] == 'nebula' ? GalaxyGroupKind.nebula : GalaxyGroupKind.constellation,
      slot: j['slot'] as int,
      name: j['name'] as String,
      summary: j['summary'] as String,
      story: j['story'] as String?,
      shape: j['shape'] as String?,
      art: ConstellationArt.fromJson(j['art']),
      layout: ConstellationLayout.fromJson(j['layout']),
      bornAt: j['bornAt'] as String,
      members: [
        for (final m in j['members'] as List)
          GalaxyGroupMember(m['starId'] as String, GalaxyMemberRole.values.byName(m['role'] as String)),
      ],
    );
