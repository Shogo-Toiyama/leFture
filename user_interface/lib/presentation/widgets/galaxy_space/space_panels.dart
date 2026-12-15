// lib/presentation/widgets/galaxy_space/space_panels.dart
//
// 星空View の図鑑・詳細カード・上の見出し(Web の webapp/src/components/space/SpaceView.tsx と同じ中身。計画 07 の 5、F5)。
// - 図鑑: スマホ = ボトムシート(最小 96px / 半分 / 88%)、幅 1024px 以上 = 右のサイドパネル 360px
// - タブ: 星座・星雲・星(0個のタブは出さない。星はいつも出す)
// - 詳細カード: 星(名前・説明・日付・子の一覧・属する星雲と星座・出どころへのリンク)と、星雲・星座(物語・まとめ・仲間の星)

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lefture/core/galaxy_space/star_look.dart';
import 'package:lefture/domain/entities/galaxy_space.dart';
import 'package:lefture/l10n/generated/app_localizations.dart';
import 'package:lefture/presentation/widgets/galaxy_space/constellation_art.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_engine.dart';
import 'package:lefture/presentation/widgets/galaxy_space/space_thumbs.dart';

// Web の index.css の色
const spaceText = Color(0xFFE9ECFF);
const spaceMuted = Color(0xFF9AA3C7);
const spaceLine = Color(0x2EA0B4FF); // rgba(160,180,255,0.18)
const spacePanel = Color(0xDB0C0E1E); // rgba(12,14,30,0.86)

enum SpaceTab { constellation, nebula, star }

enum SpaceSheet { peek, half, full }

enum SpaceFilter { all, lecture, chat }

String spaceFormatNumber(BuildContext context, num n) => NumberFormat.decimalPattern(Localizations.localeOf(context).toString()).format(n);

String spaceFormatDate(BuildContext context, String iso, DateFormat Function(String locale) f) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  return f(Localizations.localeOf(context).toString()).format(d.toLocal());
}

String spaceSourceLabel(AppLocalizations l10n, GalaxyStar s) => s.source == 'lecture' ? l10n.spaceSourceLecture : l10n.spaceSourceChat;

String spaceKindLabel(AppLocalizations l10n, String kind) => switch (kind) {
      'experience' => l10n.spaceKindExperience,
      'trait' => l10n.spaceKindTrait,
      'value' => l10n.spaceKindValue,
      'interest' => l10n.spaceKindInterest,
      'idea' => l10n.spaceKindIdea,
      'aspiration' => l10n.spaceKindAspiration,
      'insight' => l10n.spaceKindInsight,
      'topic' => l10n.spaceKindTopic,
      _ => kind,
    };

/// 主星の数・伴星の数・合計
({int main, int comp, int all}) spaceTotals(List<GalaxyStar> stars) {
  final comp = stars.fold<int>(0, (n, s) => n + s.children.length);
  return (main: stars.length, comp: comp, all: stars.length + comp);
}

// ---------------------------------------------------------------------------- 上の見出し

class SpaceTopBar extends StatelessWidget {
  const SpaceTopBar({super.key, required this.stars, required this.back});
  final List<GalaxyStar>? stars;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = stars;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        back,
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.spaceTitle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 1.8, color: Color(0xFFC9D1F5))),
            if (s != null)
              Text(
                l10n.spaceStarCount(spaceFormatNumber(context, spaceTotals(s).all)),
                style: const TextStyle(fontSize: 12, color: spaceMuted),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------- 図鑑

class SpaceIndex extends StatefulWidget {
  const SpaceIndex({
    super.key,
    required this.engine,
    required this.stars,
    required this.loadError,
    required this.constellations,
    required this.nebulae,
    required this.tab,
    required this.onTab,
    required this.selectedId,
    required this.selectedGroupId,
    required this.onSelectStar,
    required this.onSelectGroup,
    required this.wide,
    required this.sheet,
    required this.onSheet,
    required this.collapsed,
    required this.onToggleCollapsed,
  });

  final SpaceEngine engine;
  final List<GalaxyStar>? stars;
  final bool loadError;
  final List<GalaxyGroup> constellations;
  final List<GalaxyGroup> nebulae;
  final SpaceTab tab;
  final ValueChanged<SpaceTab> onTab;
  final String? selectedId;
  final String? selectedGroupId;
  final ValueChanged<String> onSelectStar;
  final ValueChanged<String> onSelectGroup;
  final bool wide;
  final SpaceSheet sheet;
  final ValueChanged<SpaceSheet> onSheet;
  final bool collapsed;
  final VoidCallback onToggleCollapsed;

  /// シートの高さ(親の高さに対して)
  static double sheetHeight(SpaceSheet s, double parentH) => switch (s) {
        SpaceSheet.peek => 96,
        SpaceSheet.half => parentH * 0.5,
        SpaceSheet.full => parentH * 0.88,
      };

  @override
  State<SpaceIndex> createState() => _SpaceIndexState();
}

class _SpaceIndexState extends State<SpaceIndex> {
  SpaceFilter _filter = SpaceFilter.all;
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  double? _dragH; // ドラッグ中のシートの高さ
  double _dragMoved = 0;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    _searchFocus.addListener(() {
      if (_searchFocus.hasFocus && !widget.wide && widget.sheet == SpaceSheet.peek) widget.onSheet(SpaceSheet.half);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  SpaceSheet _next(SpaceSheet s) => switch (s) {
        SpaceSheet.peek => SpaceSheet.half,
        SpaceSheet.half => SpaceSheet.full,
        SpaceSheet.full => SpaceSheet.peek,
      };

  List<GalaxyStar> _items() {
    var list = [...?widget.stars]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    if (_filter != SpaceFilter.all) list = list.where((s) => s.source == _filter.name).toList();
    final q = _query.text.trim().toLowerCase();
    if (q.isNotEmpty) list = list.where((s) => s.title.toLowerCase().contains(q) || s.description.toLowerCase().contains(q)).toList();
    return list.take(400).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stars = widget.stars;
    final totals = spaceTotals(stars ?? const []);
    final tabs = [
      (SpaceTab.constellation, l10n.spaceTabConstellations, widget.constellations.length),
      (SpaceTab.nebula, l10n.spaceTabNebulae, widget.nebulae.length),
      (SpaceTab.star, l10n.spaceTabStars, totals.all),
    ].where((t) => t.$1 == SpaceTab.star || t.$3 > 0);

    final head = Padding(
      padding: EdgeInsets.fromLTRB(14, widget.wide ? 18 : 4, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (k, label, n) in tabs)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _Tab(
                      label: label,
                      count: spaceFormatNumber(context, n),
                      on: widget.tab == k,
                      onTap: () {
                        widget.onTab(k);
                        if (!widget.wide && widget.sheet == SpaceSheet.peek) widget.onSheet(SpaceSheet.half);
                      },
                    ),
                  ),
                ),
            ],
          ),
          if (widget.tab == SpaceTab.star) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 32,
                    child: TextField(
                      controller: _query,
                      focusNode: _searchFocus,
                      style: const TextStyle(color: spaceText, fontSize: 12.5),
                      cursorColor: spaceText,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: l10n.spaceSearchPlaceholder,
                        hintStyle: const TextStyle(color: spaceMuted, fontSize: 12.5),
                        filled: true,
                        fillColor: const Color(0x4D000000),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: spaceLine)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0x80A0BEFF))),
                      ),
                    ),
                  ),
                ),
                for (final f in SpaceFilter.values) ...[
                  const SizedBox(width: 6),
                  SpaceChip(
                    label: switch (f) {
                      SpaceFilter.all => l10n.spaceFilterAll,
                      SpaceFilter.lecture => l10n.spaceSourceLecture,
                      SpaceFilter.chat => l10n.spaceSourceChat,
                    },
                    on: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
                ],
              ],
            ),
            if (stars != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.spaceStarNote(spaceFormatNumber(context, totals.main), spaceFormatNumber(context, totals.comp)),
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C96B8)),
              ),
            ],
          ],
        ],
      ),
    );

    final list = widget.tab == SpaceTab.star ? _starList(context, l10n) : _groupList(context, l10n);

    final body = Column(
      children: [
        if (!widget.wide) _handle(),
        // 一番小さくしたシート(96px)にはタブまでしか入らない。入らない間は一覧を外して、はみ出す分を切る
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => c.maxHeight < 160
                ? SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: head)
                : Column(children: [head, Expanded(child: list)]),
          ),
        ),
      ],
    );

    final panel = ClipRRect(
      borderRadius: widget.wide ? BorderRadius.zero : const BorderRadius.vertical(top: Radius.circular(18)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: spacePanel,
            border: widget.wide ? const Border(left: BorderSide(color: spaceLine)) : const Border(top: BorderSide(color: spaceLine)),
          ),
          child: Material(type: MaterialType.transparency, child: body),
        ),
      ),
    );

    if (widget.wide) {
      return LayoutBuilder(
        builder: (context, c) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: panel),
            // パネルの左端に付いたつまみ。閉じるとパネルごと右へ引っ込み、つまみだけが画面の右端に残る
            Positioned(
              top: 14,
              left: -40,
              child: _SideToggle(collapsed: widget.collapsed, tooltip: l10n.spaceIndexToggle, onTap: widget.onToggleCollapsed),
            ),
          ],
        ),
      );
    }
    return panel;
  }

  Widget _handle() {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.spaceIndexTitle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSheet(_next(widget.sheet)),
        onVerticalDragStart: (_) {
          final parentH = _parentHeight();
          setState(() {
            _dragH = SpaceIndex.sheetHeight(widget.sheet, parentH);
            _dragMoved = 0;
          });
          SpaceIndexDrag.of(context)?.call(_dragH);
        },
        onVerticalDragUpdate: (d) {
          final parentH = _parentHeight();
          _dragMoved += d.delta.dy.abs();
          setState(() => _dragH = ((_dragH ?? 96) - d.delta.dy).clamp(80.0, parentH * 0.92));
          SpaceIndexDrag.of(context)?.call(_dragH);
        },
        onVerticalDragEnd: (_) {
          final parentH = _parentHeight();
          final h = _dragH ?? 96;
          setState(() => _dragH = null);
          SpaceIndexDrag.of(context)?.call(null);
          if (_dragMoved < 6) {
            widget.onSheet(_next(widget.sheet));
            return;
          }
          var best = SpaceSheet.peek;
          for (final s in SpaceSheet.values) {
            if ((SpaceIndex.sheetHeight(s, parentH) - h).abs() < (SpaceIndex.sheetHeight(best, parentH) - h).abs()) best = s;
          }
          widget.onSheet(best);
        },
        child: SizedBox(
          height: 22,
          child: Center(
            child: Container(width: 38, height: 4, decoration: BoxDecoration(color: const Color(0x59C8D2FF), borderRadius: BorderRadius.circular(2))),
          ),
        ),
      ),
    );
  }

  double _parentHeight() => SpaceIndexDrag.parentHeightOf(context) ?? MediaQuery.sizeOf(context).height;

  Widget _message(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(text, style: const TextStyle(fontSize: 13, color: spaceMuted)),
      );

  Widget _starList(BuildContext context, AppLocalizations l10n) {
    final stars = widget.stars;
    if (stars == null) return ListView(padding: EdgeInsets.zero, children: [_message(widget.loadError ? l10n.spaceLoadError : l10n.spaceLoading)]);
    if (stars.isEmpty) return ListView(padding: EdgeInsets.zero, children: [_message(l10n.spaceEmpty)]);
    final items = _items();
    // 月ごとにまとめる(見出しは上に貼り付く)
    final months = <(String, List<GalaxyStar>)>[];
    for (final s in items) {
      final m = s.occurredAt.length >= 7 ? s.occurredAt.substring(0, 7) : s.occurredAt;
      if (months.isNotEmpty && months.last.$1 == m) {
        months.last.$2.add(s);
      } else {
        months.add((m, [s]));
      }
    }
    return CustomScrollView(
      slivers: [
        for (final (month, list) in months)
          SliverMainAxisGroup(
            slivers: [
              PinnedHeaderSliver(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xF20C0E1E), Color(0xF20C0E1E), Color(0x000C0E1E)],
                      stops: [0, 0.7, 1],
                    ),
                  ),
                  child: Text(
                    spaceFormatDate(context, '$month-01T00:00:00', DateFormat.yMMMM),
                    style: const TextStyle(fontSize: 11.5, letterSpacing: 0.7, color: spaceMuted),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => _StarRow(
                    star: list[i],
                    look: widget.engine.lookOf(list[i].id),
                    selected: list[i].id == widget.selectedId,
                    onTap: () => widget.onSelectStar(list[i].id),
                  ),
                ),
              ),
            ],
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }

  Widget _groupList(BuildContext context, AppLocalizations l10n) {
    final groups = widget.tab == SpaceTab.constellation ? widget.constellations : widget.nebulae;
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
      children: [
        for (final g in groups)
          _Row(
            selected: g.id == widget.selectedGroupId,
            onTap: () => widget.onSelectGroup(g.id),
            leading: g.kind == GalaxyGroupKind.constellation
                ? ConstellationThumb(group: g, size: 44)
                : NebulaSwatch(group: g, engine: widget.engine),
            title: g.name,
            meta: Text(
              l10n.spaceGroupMeta(spaceFormatDate(context, g.bornAt, DateFormat.yMMMd), spaceFormatNumber(context, g.members.length)),
              style: const TextStyle(fontSize: 11.5, color: spaceMuted),
            ),
          ),
      ],
    );
  }
}

/// シートの高さをドラッグ中に親へ伝える(親が星空の見える所を計算し直すため)
class SpaceIndexDrag extends InheritedWidget {
  const SpaceIndexDrag({super.key, required this.onDrag, required this.parentHeight, required super.child});
  final ValueChanged<double?> onDrag;
  final double parentHeight;

  static ValueChanged<double?>? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SpaceIndexDrag>()?.onDrag;
  static double? parentHeightOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SpaceIndexDrag>()?.parentHeight;

  @override
  bool updateShouldNotify(SpaceIndexDrag old) => old.parentHeight != parentHeight;
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.count, required this.on, required this.onTap});
  final String label;
  final String count;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: on ? const Color(0x247896FF) : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: on ? const Color(0x47A0BEFF) : Colors.transparent)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Text.rich(
            TextSpan(
              text: label,
              children: [TextSpan(text: '  $count', style: const TextStyle(fontSize: 11, color: Color(0xB3E9ECFF)))],
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: on ? spaceText : spaceMuted),
          ),
        ),
      ),
    );
  }
}

class SpaceChip extends StatelessWidget {
  const SpaceChip({super.key, required this.label, required this.onTap, this.on = false, this.group = false});
  final String label;
  final VoidCallback onTap;
  final bool on;
  final bool group;

  @override
  Widget build(BuildContext context) {
    final border = on ? const Color(0x80A0BEFF) : (group ? const Color(0x66A0BEFF) : spaceLine);
    return Material(
      color: on ? const Color(0x1F7896FF) : Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(label, style: TextStyle(fontSize: 11.5, color: on ? spaceText : (group ? const Color(0xFFC9D4FF) : spaceMuted))),
        ),
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.collapsed, required this.tooltip, required this.onTap});
  final bool collapsed;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: spacePanel,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(12)),
            side: BorderSide(color: spaceLine),
          ),
          child: SizedBox(
            width: 40,
            height: 44,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: tooltip,
              onPressed: onTap,
              icon: Icon(collapsed ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: const Color(0xFFC9D1F5), size: 24),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.selected, required this.onTap, required this.leading, required this.title, required this.meta});
  final bool selected;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final Widget meta;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0x297896FF) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.35, color: spaceText)),
                    const SizedBox(height: 1),
                    meta,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.star, required this.look, required this.selected, required this.onTap});
  final GalaxyStar star;
  final StarLook? look;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Row(
      selected: selected,
      onTap: onTap,
      leading: StarThumb(look: look),
      title: star.title,
      meta: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: spaceLine)),
            child: Text(spaceSourceLabel(l10n, star), style: const TextStyle(fontSize: 10, color: spaceMuted)),
          ),
          const SizedBox(width: 6),
          Text(spaceFormatDate(context, star.occurredAt, DateFormat.Md), style: const TextStyle(fontSize: 11.5, color: spaceMuted)),
          if (star.children.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text('●' * (star.children.length > 8 ? 8 : star.children.length), style: const TextStyle(fontSize: 8, letterSpacing: 1, color: Color(0xFFCFD8FF))),
          ],
        ],
      ),
    );
  }
}

/// 星座の小さな絵(背景つき、角丸)
class ConstellationThumb extends StatelessWidget {
  const ConstellationThumb({super.key, required this.group, required this.size});
  final GalaxyGroup group;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ColoredBox(
        color: constellationThumbBackground,
        child: SizedBox.square(dimension: size, child: CustomPaint(painter: ConstellationThumbPainter(group))),
      ),
    );
  }
}

// ---------------------------------------------------------------------------- 詳細カード

class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.onClose, required this.child, this.physics, this.controller});
  final VoidCallback onClose;
  final Widget child;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 40, offset: Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xEB0A0C1C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x47A0BEFF)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  SingleChildScrollView(controller: controller, physics: physics, padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: child),
                  Positioned(
                    top: 2,
                    right: 4,
                    child: IconButton(
                      tooltip: l10n.spaceClose,
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, color: spaceMuted, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _head(Widget picture, String title, String meta) => Padding(
      padding: const EdgeInsets.only(right: 32),
      child: Row(
        children: [
          picture,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16.5, height: 1.35, color: spaceText, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(meta, style: const TextStyle(fontSize: 12, color: spaceMuted)),
              ],
            ),
          ),
        ],
      ),
    );

const _desc = TextStyle(fontSize: 13, height: 1.65, color: Color(0xFFD7DCF5));

class StarDetailCard extends StatelessWidget {
  const StarDetailCard({
    super.key,
    required this.engine,
    required this.star,
    required this.groups,
    required this.onClose,
    required this.onOpenGroup,
    required this.onOpenSource,
    this.compact = false,
    this.onExpandChanged,
  });

  final SpaceEngine engine;
  final GalaxyStar star;

  /// この星が属する星雲・星座
  final List<GalaxyGroup> groups;
  final VoidCallback onClose;
  final ValueChanged<GalaxyGroup> onOpenGroup;
  final VoidCallback onOpenSource;

  /// スマホ: はじめは名前とまとめだけ。上へスワイプ(またはつまみを押す)と残り(星雲・星座、子の一覧、出どころ)が出る
  final bool compact;
  final ValueChanged<bool>? onExpandChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final look = engine.lookOf(star.id);
    final hasMore = groups.isNotEmpty || star.children.isNotEmpty || star.sourceId != null;
    return _FoldCard(
      foldKey: star.id,
      compact: compact,
      onClose: onClose,
      onExpandChanged: onExpandChanged,
      head: _head(
        look == null ? const SizedBox.square(dimension: 84) : DetailStar(engine: engine, look: look),
        star.title,
        l10n.spaceStarMeta(
          spaceFormatDate(context, star.occurredAt, DateFormat.yMMMd),
          spaceSourceLabel(l10n, star),
          spaceFormatNumber(context, 1 + star.children.length),
        ),
      ),
      desc: star.description,
      rest: !hasMore
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (groups.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final g in groups)
                          SpaceChip(
                            group: true,
                            label: g.kind == GalaxyGroupKind.constellation ? l10n.spaceInConstellation(g.name) : l10n.spaceInNebula(g.name),
                            onTap: () => onOpenGroup(g),
                          ),
                      ],
                    ),
                  ),
                if (star.children.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final c in star.children) _Kid(child: c)],
                    ),
                  ),
                if (star.sourceId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(children: [
                      SpaceChip(label: star.source == 'lecture' ? l10n.spaceOpenLecture : l10n.spaceOpenThread, onTap: onOpenSource),
                    ]),
                  ),
              ],
            ),
    );
  }
}

/// 詳細カードの共通の形: 見出し + 説明(たたむ間は4行まで)+ 残り。
/// compact(スマホ)のときは、はじめは見出しと説明だけ。上へスワイプ・つまみ・「続きを見る」で残りが出て、下へスワイプで戻る
class _FoldCard extends StatefulWidget {
  const _FoldCard({
    required this.foldKey,
    required this.compact,
    required this.onClose,
    required this.head,
    required this.desc,
    required this.rest,
    this.onExpandChanged,
  });

  /// 中身が別のもの(別の星・まとまり)に変わったら、たたんだ状態に戻す
  final String foldKey;
  final bool compact;
  final VoidCallback onClose;
  final Widget head;
  final String? desc;
  final Widget? rest;
  final ValueChanged<bool>? onExpandChanged;

  @override
  State<_FoldCard> createState() => _FoldCardState();
}

class _FoldCardState extends State<_FoldCard> {
  bool _open = false;
  final _scroll = ScrollController();
  double _pull = 0; // 広げた状態で、一番上からさらに下へ引いた量

  @override
  void didUpdateWidget(_FoldCard old) {
    super.didUpdateWidget(old);
    if (old.foldKey != widget.foldKey) _open = false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool get _hasMore => widget.rest != null;

  void _setOpen(bool v) {
    if (v == _open || !_hasMore) return;
    setState(() => _open = v);
    if (!v && _scroll.hasClients) _scroll.jumpTo(0);
    widget.onExpandChanged?.call(v);
  }

  /// 広げた中身が長くてスクロールする間は、一番上で下へ引いたら小さくする
  bool _onScroll(ScrollNotification n) {
    if (!_open) return false;
    if (n is ScrollStartNotification) _pull = 0;
    if (n is OverscrollNotification && n.dragDetails != null && n.overscroll < 0) _pull -= n.overscroll;
    if (n is ScrollUpdateNotification && n.dragDetails != null && n.metrics.pixels < 0) _pull = -n.metrics.pixels;
    if (_pull > 48) {
      _pull = 0;
      _setOpen(false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folded = widget.compact && !_open;
    final rest = widget.rest;
    final desc = widget.desc;
    final card = _CardFrame(
      onClose: widget.onClose,
      controller: _scroll,
      physics: folded ? const NeverScrollableScrollPhysics() : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.compact && _hasMore) _grabber(l10n),
          widget.head,
          if (desc != null && desc.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Text(desc, style: _desc, maxLines: folded ? 4 : null, overflow: folded ? TextOverflow.ellipsis : null),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: rest == null ? const SizedBox(width: double.infinity) : (folded ? _foldedHint(l10n, rest) : rest),
          ),
        ],
      ),
    );
    if (!widget.compact) return card;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: GestureDetector(
        // 中身がスクロールしない間は、カードのどこでも上下のスワイプで広げる・小さくする
        onVerticalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -150) _setOpen(true);
          if (v > 150) _setOpen(false);
        },
        child: card,
      ),
    );
  }

  /// たたんでいる間の「下にまだある」しるし: 続きの頭を少しだけ薄く見せ、その下に「続きを見る ⌃」
  Widget _foldedHint(AppLocalizations l10n, Widget rest) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IgnorePointer(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)],
              ).createShader(r),
              child: ClipRect(
                child: SizedBox(
                  height: 40,
                  child: OverflowBox(alignment: Alignment.topCenter, maxHeight: double.infinity, child: rest),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            excludeSemantics: true,
            label: l10n.spaceCardMore,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _setOpen(true),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: Color(0xFFB9C4EE)),
                    const SizedBox(width: 2),
                    Text(l10n.spaceCardMore, style: const TextStyle(fontSize: 12, color: Color(0xFFB9C4EE))),
                  ],
                ),
              ),
            ),
          ),
        ],
      );

  Widget _grabber(AppLocalizations l10n) => Semantics(
        button: true,
        label: _open ? l10n.spaceCardLess : l10n.spaceCardMore,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _setOpen(!_open),
          child: SizedBox(
            height: 14,
            width: double.infinity,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0x59C8D2FF), borderRadius: BorderRadius.circular(2))),
            ),
          ),
        ),
      );
}

class _Kid extends StatelessWidget {
  const _Kid({required this.child});
  final GalaxyStarChild child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final col = kindColor[child.kind] ?? const [200.0, 210.0, 235.0];
    final strength = child.strength;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0x09FFFFFF),
        border: Border.all(color: const Color(0x0DFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Color.fromRGBO(col[0].round(), col[1].round(), col[2].round(), 1),
                    ),
                    child: Text(
                      spaceKindLabel(l10n, child.kind),
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF0B0D1C)),
                    ),
                  ),
                ),
                TextSpan(text: child.title),
                if (strength != null)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Tooltip(
                      message: l10n.spaceStrength,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          strength == 'strong' ? '●●●' : (strength == 'medium' ? '●●○' : '●○○'),
                          style: const TextStyle(fontSize: 8.5, letterSpacing: 1, color: Color(0xFFCFD8FF)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            style: const TextStyle(fontSize: 12.5, height: 1.5, color: spaceText),
          ),
          if (child.quote != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('「${child.quote}」', style: const TextStyle(fontSize: 12.5, height: 1.5, color: spaceMuted)),
            ),
        ],
      ),
    );
  }
}

class GroupDetailCard extends StatelessWidget {
  const GroupDetailCard({
    super.key,
    required this.engine,
    required this.group,
    required this.starsById,
    required this.onClose,
    required this.onOpenStar,
    this.compact = false,
    this.onExpandChanged,
  });

  final SpaceEngine engine;
  final GalaxyGroup group;
  final Map<String, GalaxyStar> starsById;
  final VoidCallback onClose;
  final ValueChanged<String> onOpenStar;

  /// スマホ: はじめは名前と物語(無ければまとめ)だけ。残り(まとめ・仲間の星)は「続きを見る」で
  final bool compact;
  final ValueChanged<bool>? onExpandChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isCon = group.kind == GalaxyGroupKind.constellation;
    final date = spaceFormatDate(context, group.bornAt, DateFormat.yMMMd);
    final n = spaceFormatNumber(context, group.members.length);
    final members = [...group.members]..sort((a, b) => a.role == GalaxyMemberRole.core ? -1 : (b.role == GalaxyMemberRole.core ? 1 : 0));
    final story = group.story ?? '';
    final summaryInRest = story.isNotEmpty && group.summary.isNotEmpty;
    return _FoldCard(
      foldKey: group.id,
      compact: compact,
      onClose: onClose,
      onExpandChanged: onExpandChanged,
      head: _head(
        isCon ? ConstellationThumb(group: group, size: 84) : NebulaSwatch(group: group, engine: engine, size: 84),
        group.name,
        isCon ? l10n.spaceConstellationMeta(date, n) : l10n.spaceNebulaMeta(date, n),
      ),
      desc: story.isNotEmpty ? story : group.summary,
      rest: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summaryInRest)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x4DA0BEFF))),
              child: Text(group.summary, style: const TextStyle(fontSize: 12, height: 1.55, color: Color(0xFFB9C4EE))),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in members)
                  if (starsById[m.starId] case final st?) _MemberChip(member: m, star: st, onTap: () => onOpenStar(m.starId)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberChip extends StatelessWidget {
  const _MemberChip({required this.member, required this.star, required this.onTap});
  final GalaxyGroupMember member;
  final GalaxyStar star;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final m = member;
    return Material(
      color: const Color(0x08FFFFFF),
      shape: const StadiumBorder(side: BorderSide(color: spaceLine)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.role == GalaxyMemberRole.core || m.role == GalaxyMemberRole.turn) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), color: const Color(0xE6FFD678)),
                  child: Text(
                    m.role == GalaxyMemberRole.core ? l10n.spaceCoreStar : l10n.spaceTurnStar,
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF14162B)),
                  ),
                ),
                const SizedBox(width: 5),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(star.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFFD7DCF5))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
