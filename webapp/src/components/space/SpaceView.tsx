import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ChevronLeft, ChevronUp, PanelRightClose, PanelRightOpen, X } from 'lucide-react';
import { useLanguage } from '../../i18n/LanguageContext';
import { SpaceEngine, drawConstellationThumb, drawThumb, type Rect, type WarpPoint } from '../../lib/space/spaceEngine';
import { fetchGalaxyGroups, visibleGroups, type GalaxyGroup } from '../../lib/space/galaxyGroups';
import { fetchGalaxyStarList } from '../../lib/space/galaxyStarList';
import { KIND_COLOR, type GalaxyStar } from '../../lib/space/starLook';
import { rgba } from '../../lib/space/starForgeCore';
import { drawNebulaThumb } from '../../lib/space/nebulaThumb';
import { onSessionReset } from '../../lib/sessionCache';

/**
 * 星空View(計画 06 の 4)。銀河ページでズームの上限を越えて広げる/「星空へ」でワープして入る。
 * 図鑑のタブ: 星座・星雲・星(0個のタブは出さない)。星雲・星座は galaxy_groups から(設計 07)。
 * - 図鑑: スマホ = ボトムシート(最小/半分/全体)、PC(幅1024px以上)= 右サイドバー 360px
 * - 詳細カード: 星の名前・説明・日付・子(伴星)の一覧・出どころへのリンク。星雲・星座は物語・まとめ・仲間の星。
 *   幅が狭いときは、はじめは見出しと説明だけ(FoldCard)。上へスワイプ・下へのホイール・「続きを見る」で残りが出る
 * - 戻る: 左上のボタン / 星空の端でさらに引く → 逆ワープで銀河へ
 */

type Sheet = 'peek' | 'half' | 'full';
const SHEET_HEIGHT: Record<Sheet, string> = { peek: '96px', half: '50%', full: '88%' };
type Filter = 'all' | 'lecture' | 'chat';
type Tab = 'constellation' | 'nebula' | 'star';

interface SpaceViewProps {
  userId: string;
  /** ワープを始めたときの銀河の星(投影した位置) */
  warpPoints: WarpPoint[];
  /** 逆ワープが終わった(銀河ページに戻る) */
  onExited: () => void;
}

let cache: { userId: string; stars: GalaxyStar[]; groups: GalaxyGroup[] } | null = null;
onSessionReset(() => {
  cache = null;
});

const KIND_KEYS: Record<string, string> = {
  experience: 'spaceKindExperience',
  trait: 'spaceKindTrait',
  value: 'spaceKindValue',
  interest: 'spaceKindInterest',
  idea: 'spaceKindIdea',
  aspiration: 'spaceKindAspiration',
  insight: 'spaceKindInsight',
  topic: 'spaceKindTopic',
};

export const SpaceView: React.FC<SpaceViewProps> = ({ userId, warpPoints, onExited }) => {
  const { t, formatDate, formatNumber } = useLanguage();
  const navigate = useNavigate();
  const rootRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const indexRef = useRef<HTMLDivElement>(null);
  const detailRef = useRef<HTMLDivElement>(null);
  const topRef = useRef<HTMLDivElement>(null);
  const detailCanvasRef = useRef<HTMLCanvasElement>(null);
  const engineRef = useRef<SpaceEngine | null>(null);
  const onExitedRef = useRef(onExited);
  onExitedRef.current = onExited;

  const [stars, setStars] = useState<GalaxyStar[] | null>(cache && cache.userId === userId ? cache.stars : null);
  const [loadError, setLoadError] = useState(false);
  const [entered, setEntered] = useState(false);
  const [leaving, setLeaving] = useState(false);
  const [groups, setGroups] = useState<GalaxyGroup[]>(cache && cache.userId === userId ? cache.groups : []);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [selectedGroupId, setSelectedGroupId] = useState<string | null>(null);
  const [tab, setTab] = useState<Tab>('star');
  const [sheet, setSheet] = useState<Sheet>('peek');
  const [collapsed, setCollapsed] = useState(false);
  const [filter, setFilter] = useState<Filter>('all');
  const [query, setQuery] = useState('');
  const [wide, setWide] = useState(false);
  const [exitGlow, setExitGlow] = useState(0);
  const sheetRef = useRef(sheet);
  sheetRef.current = sheet;
  const wideRef = useRef(wide);
  wideRef.current = wide;

  // 星を読む(前に読んだ星があれば先に出し、裏で読み直す)
  useEffect(() => {
    let alive = true;
    // 星雲・星座が読めなくても、星だけで開く
    Promise.all([fetchGalaxyStarList(userId), fetchGalaxyGroups(userId).catch(() => [] as GalaxyGroup[])])
      .then(([list, gs]) => {
        if (!alive) return;
        cache = { userId, stars: list, groups: gs };
        setStars(list);
        setGroups(gs);
      })
      .catch(() => {
        if (alive) setLoadError(true);
      });
    return () => {
      alive = false;
    };
  }, [userId]);

  // 図鑑・詳細カード・上のボタンの四角(canvas の座標)
  const rectOf = useCallback((el: HTMLElement | null): Rect | null => {
    const root = rootRef.current;
    if (!el || !root) return null;
    const r = el.getBoundingClientRect();
    if (!r.width || !r.height) return null;
    const o = root.getBoundingClientRect();
    return { left: r.left - o.left, top: r.top - o.top, right: r.right - o.left, bottom: r.bottom - o.top };
  }, []);

  useEffect(() => {
    const canvas = canvasRef.current;
    const root = rootRef.current;
    if (!canvas || !root) return;
    const engine = new SpaceEngine(canvas, {
      onSelect: (id) => {
        // 星をタップ / 空をタップ: どちらも星雲・星座の選択はやめる
        setSelectedId(id);
        setSelectedGroupId(null);
        engine.selectGroup(null, false);
      },
      onRequestExit: () => {
        setLeaving(true);
        setSelectedId(null);
        setSelectedGroupId(null);
        engine.warpOut();
      },
      onExited: () => onExitedRef.current(),
      onEntered: () => setEntered(true),
      viewRect: () => {
        const W = root.clientWidth;
        const H = root.clientHeight;
        let left = 0;
        let right = W;
        let bottom = H;
        const ix = rectOf(indexRef.current);
        if (ix) {
          if (wideRef.current) right = Math.min(right, ix.left);
          else bottom = Math.min(bottom, ix.top);
        }
        const d = rectOf(detailRef.current);
        if (d && !detailRef.current?.classList.contains('is-tucked')) {
          if (wideRef.current) left = Math.max(left, d.right + 8);
          else bottom = Math.min(bottom, d.top - 8);
        }
        return { left, top: 0, right, bottom };
      },
      blockedRects: () => [indexRef.current, detailRef.current, topRef.current].map(rectOf).filter((r): r is Rect => !!r),
    });
    engineRef.current = engine;
    engine.warpIn(warpPoints);
    let raf = 0;
    const poll = () => {
      raf = requestAnimationFrame(poll);
      setExitGlow((g) => {
        const v = Math.round(engine.overExit * 20) / 20;
        return v === g ? g : v;
      });
    };
    raf = requestAnimationFrame(poll);
    return () => {
      cancelAnimationFrame(raf);
      engine.destroy();
      engineRef.current = null;
    };
    // warpPoints はワープを始めたときの1回だけ使う
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [rectOf]);

  // 見せる星雲・星座(見えない星を含む星座は出さない。設計 07 の 2-3)
  const shown = useMemo(() => visibleGroups(groups, new Set((stars ?? []).map((s) => s.id))), [groups, stars]);
  const cons = useMemo(() => shown.filter((g) => g.kind === 'constellation').sort((a, b) => b.bornAt.localeCompare(a.bornAt)), [shown]);
  const nebs = useMemo(() => shown.filter((g) => g.kind === 'nebula').sort((a, b) => b.bornAt.localeCompare(a.bornAt)), [shown]);
  const groupById = useMemo(() => new Map(shown.map((g) => [g.id, g])), [shown]);
  const groupsOfStar = useMemo(() => {
    const m = new Map<string, GalaxyGroup[]>();
    for (const g of shown) for (const x of g.members) m.set(x.starId, [...(m.get(x.starId) ?? []), g]);
    return m;
  }, [shown]);

  useEffect(() => {
    if (stars) engineRef.current?.setStars(stars, shown);
  }, [stars, shown]);

  useEffect(() => {
    const root = rootRef.current;
    if (!root) return;
    const ro = new ResizeObserver(() => setWide(root.clientWidth >= 1024));
    ro.observe(root);
    return () => ro.disconnect();
  }, []);

  const byId = useMemo(() => new Map((stars ?? []).map((s) => [s.id, s])), [stars]);
  const selected = selectedId ? byId.get(selectedId) ?? null : null;
  const selectedGroup = selectedGroupId ? groupById.get(selectedGroupId) ?? null : null;

  const selRef = useRef({ star: selectedId, group: selectedGroupId });
  selRef.current = { star: selectedId, group: selectedGroupId };

  // 飛ぶ先は、カードが出て図鑑が下がった後の見える所の真ん中にする(描き直しの後に測ってから飛ぶ)
  const select = useCallback((id: string | null, fly = true) => {
    setSelectedId(id);
    if (id) setSelectedGroupId(null);
    engineRef.current?.select(id, false);
    if (id && !wideRef.current) setSheet('peek');
    if (id && fly) requestAnimationFrame(() => engineRef.current?.select(id, true));
  }, []);

  const selectGroup = useCallback((id: string | null, fly = true) => {
    setSelectedGroupId(id);
    if (id) setSelectedId(null);
    engineRef.current?.selectGroup(id, false);
    if (id && !wideRef.current) setSheet('peek');
    if (id && fly) requestAnimationFrame(() => engineRef.current?.selectGroup(id, true));
  }, []);

  // カードを広げた・たたんだ: 高さが変わり終わってから、見える所の真ん中へ寄せ直す
  const refly = useCallback((what: { star: string } | { group: string }) => {
    window.setTimeout(() => {
      const e = engineRef.current;
      if (!e) return;
      if ('star' in what) {
        if (selRef.current.star === what.star) e.select(what.star, true);
      } else if (selRef.current.group === what.group) e.selectGroup(what.group, true);
    }, 240);
  }, []);

  // 空のタップ・カードの × でも、エンジンの選択を合わせる
  useEffect(() => {
    engineRef.current?.select(selectedId, false);
  }, [selectedId]);

  useEffect(() => {
    engineRef.current?.setDetailCanvas(selected ? detailCanvasRef.current : null, selected?.id ?? null);
  }, [selected]);

  const leave = () => {
    if (leaving) return;
    setLeaving(true);
    setSelectedId(null);
    setSelectedGroupId(null);
    engineRef.current?.warpOut();
  };

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== 'Escape') return;
      if (selectedId) setSelectedId(null);
      else if (selectedGroupId) selectGroup(null, false);
      else if (entered) leave();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  });

  const totals = useMemo(() => {
    const list = stars ?? [];
    const comp = list.reduce((n, s) => n + s.children.length, 0);
    return { main: list.length, comp, all: list.length + comp };
  }, [stars]);

  const items = useMemo(() => {
    let list = [...(stars ?? [])].sort((a, b) => b.occurredAt.localeCompare(a.occurredAt));
    if (filter !== 'all') list = list.filter((s) => s.source === filter);
    const q = query.trim().toLowerCase();
    if (q) list = list.filter((s) => s.title.toLowerCase().includes(q) || s.description.toLowerCase().includes(q));
    return list.slice(0, 400);
  }, [stars, filter, query]);

  const showUI = entered && !leaving;
  const sourceLabel = (s: GalaxyStar) => (s.source === 'lecture' ? t('spaceSourceLecture') : t('spaceSourceChat'));

  return (
    <div className="space-view" ref={rootRef}>
      <canvas ref={canvasRef} className="space-canvas" />
      <div className="space-edge" style={{ opacity: exitGlow * 0.7 }} aria-hidden="true" />

      <div className={`space-top${showUI ? ' is-shown' : ''}`} ref={topRef}>
        <button type="button" className="galaxy-circle-btn" onClick={leave} aria-label={t('spaceBackToGalaxy')} title={t('spaceBackToGalaxy')}>
          <ChevronLeft size={20} strokeWidth={2.4} />
        </button>
        <div className="space-top-heading">
          <h1>{t('spaceTitle')}</h1>
          {stars && <p>{t('spaceStarCount', { n: formatNumber(totals.all) })}</p>}
        </div>
      </div>

      {showUI && (
        <aside
          ref={indexRef}
          className={`space-index ${wide ? 'is-side' : 'is-sheet'}${wide && collapsed ? ' is-collapsed' : ''}`}
          style={wide ? undefined : { height: SHEET_HEIGHT[sheet] }}
          aria-label={t('spaceIndexTitle')}
        >
          {!wide && <SheetHandle sheet={sheet} setSheet={setSheet} indexRef={indexRef} label={t('spaceIndexTitle')} />}
          {wide && (
            // パネルの左端に付いたつまみ。閉じるとパネルごと右へ引っ込み、つまみだけが画面の右端に残る
            <button
              type="button"
              className="space-side-toggle"
              onClick={() => setCollapsed((v) => !v)}
              aria-label={t('spaceIndexToggle')}
              aria-expanded={!collapsed}
              title={t('spaceIndexToggle')}
            >
              {collapsed ? <PanelRightOpen size={22} /> : <PanelRightClose size={22} />}
            </button>
          )}
          <div className="space-index-head">
            <div className="space-tabs" role="tablist">
              {(
                [
                  ['constellation', t('spaceTabConstellations'), cons.length],
                  ['nebula', t('spaceTabNebulae'), nebs.length],
                  ['star', t('spaceTabStars'), totals.all],
                ] as [Tab, string, number][]
              )
                .filter(([k, , n]) => k === 'star' || n > 0)
                .map(([k, label, n]) => (
                  <button
                    key={k}
                    type="button"
                    role="tab"
                    aria-selected={tab === k}
                    className={`space-tab${tab === k ? ' is-on' : ''}`}
                    onClick={() => {
                      setTab(k);
                      if (!wide && sheet === 'peek') setSheet('half');
                    }}
                  >
                    {label}
                    <span className="space-tab-n">{formatNumber(n)}</span>
                  </button>
                ))}
            </div>
            {tab === 'star' && (<>
            <div className="space-tools">
              <input
                type="search"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                onFocus={() => !wide && sheet === 'peek' && setSheet('half')}
                placeholder={t('spaceSearchPlaceholder')}
                aria-label={t('spaceSearchPlaceholder')}
              />
              {(['all', 'lecture', 'chat'] as Filter[]).map((f) => (
                <button key={f} type="button" className={`space-chip${filter === f ? ' is-on' : ''}`} onClick={() => setFilter(f)}>
                  {f === 'all' ? t('spaceFilterAll') : f === 'lecture' ? t('spaceSourceLecture') : t('spaceSourceChat')}
                </button>
              ))}
            </div>
            {stars && <div className="space-note">{t('spaceStarNote', { main: formatNumber(totals.main), comp: formatNumber(totals.comp) })}</div>}
            </>)}
          </div>
          {tab !== 'star' && (
            <div className="space-list">
              {(tab === 'constellation' ? cons : nebs).map((g) => (
                <GroupRow
                  key={g.id}
                  group={g}
                  engineRef={engineRef}
                  selected={g.id === selectedGroupId}
                  meta={t('spaceGroupMeta', { date: formatDate(g.bornAt, { year: 'numeric', month: 'short', day: 'numeric' }), n: formatNumber(g.members.length) })}
                  onClick={() => selectGroup(g.id)}
                />
              ))}
            </div>
          )}
          {tab === 'star' && <div className="space-list">
            {!stars && !loadError && <p className="space-empty">{t('spaceLoading')}</p>}
            {loadError && !stars && <p className="space-empty">{t('spaceLoadError')}</p>}
            {stars && stars.length === 0 && <p className="space-empty">{t('spaceEmpty')}</p>}
            {groupByMonth(items).map(([month, list]) => (
              <React.Fragment key={month}>
                <div className="space-month">{formatDate(month + '-01T00:00:00', { year: 'numeric', month: 'long' })}</div>
                {list.map((s) => (
                  <StarRow key={s.id} star={s} engineRef={engineRef} selected={s.id === selectedId} sourceLabel={sourceLabel(s)} onClick={() => select(s.id)} formatDate={formatDate} />
                ))}
              </React.Fragment>
            ))}
          </div>}
        </aside>
      )}

      {showUI && selected && (
        <FoldCard
          key={selected.id}
          cardRef={detailRef}
          className={`space-detail${wide ? ' is-wide' : ''}${!wide && sheet !== 'peek' ? ' is-tucked' : ''}`}
          label={selected.title}
          compact={!wide}
          onClose={() => setSelectedId(null)}
          onExpandChange={() => refly({ star: selected.id })}
          head={
            <>
              <div className="space-detail-head">
                <canvas ref={detailCanvasRef} />
                <div>
                  <h2>{selected.title}</h2>
                  <div className="space-detail-meta">
                    {t('spaceStarMeta', {
                      date: formatDate(selected.occurredAt, { year: 'numeric', month: 'short', day: 'numeric' }),
                      source: sourceLabel(selected),
                      n: formatNumber(1 + selected.children.length),
                    })}
                  </div>
                </div>
              </div>
            </>
          }
          desc={selected.description}
          rest={
            (groupsOfStar.get(selected.id) ?? []).length > 0 || selected.children.length > 0 || selected.sourceId ? (
              <>
                {(groupsOfStar.get(selected.id) ?? []).length > 0 && (
                  <div className="space-detail-links">
                    {(groupsOfStar.get(selected.id) ?? []).map((g) => (
                      <button key={g.id} type="button" className="space-chip space-chip-group" onClick={() => { setTab(g.kind); selectGroup(g.id); }}>
                        {t(g.kind === 'constellation' ? 'spaceInConstellation' : 'spaceInNebula', { name: g.name })}
                      </button>
                    ))}
                  </div>
                )}
                {selected.children.length > 0 && (
                  <div className="space-kids">
                    {selected.children.map((c, i) => {
                      const strength = c.attributes?.strength;
                      return (
                        <div className="space-kid" key={i}>
                          <span className="space-kid-kind" style={{ background: rgba(KIND_COLOR[c.kind] ?? [200, 210, 235], 1) }}>
                            {KIND_KEYS[c.kind] ? t(KIND_KEYS[c.kind] as Parameters<typeof t>[0]) : c.kind}
                          </span>
                          {c.title}
                          {strength && (
                            <span className="space-kid-strength" title={t('spaceStrength')}>
                              {strength === 'strong' ? '●●●' : strength === 'medium' ? '●●○' : '●○○'}
                            </span>
                          )}
                          {c.quote && <span className="space-kid-quote">「{c.quote}」</span>}
                        </div>
                      );
                    })}
                  </div>
                )}
                {selected.sourceId && (
                  <div className="space-detail-links">
                    <button
                      type="button"
                      className="space-chip"
                      onClick={() => navigate(selected.source === 'lecture' ? `/lectures/${selected.sourceId}` : `/chat/${selected.sourceId}`)}
                    >
                      {selected.source === 'lecture' ? t('spaceOpenLecture') : t('spaceOpenThread')}
                    </button>
                  </div>
                )}
              </>
            ) : null
          }
        />
      )}

      {showUI && selectedGroup && !selected && (
        <FoldCard
          key={selectedGroup.id}
          cardRef={detailRef}
          className={`space-detail${wide ? ' is-wide' : ''}${!wide && sheet !== 'peek' ? ' is-tucked' : ''}`}
          label={selectedGroup.name}
          compact={!wide}
          onClose={() => selectGroup(null, false)}
          onExpandChange={() => refly({ group: selectedGroup.id })}
          head={
            <>
              <div className="space-detail-head">
                {selectedGroup.kind === 'constellation' ? (
                  <ConstellationThumb group={selectedGroup} size={84} />
                ) : (
                  <NebulaThumb group={selectedGroup} engine={engineRef.current} size={84} />
                )}
                <div>
                  <h2>{selectedGroup.name}</h2>
                  <div className="space-detail-meta">
                    {t(selectedGroup.kind === 'constellation' ? 'spaceConstellationMeta' : 'spaceNebulaMeta', {
                      date: formatDate(selectedGroup.bornAt, { year: 'numeric', month: 'short', day: 'numeric' }),
                      n: formatNumber(selectedGroup.members.length),
                    })}
                  </div>
                </div>
              </div>
            </>
          }
          desc={selectedGroup.story || selectedGroup.summary}
          rest={
            <>
              {selectedGroup.story && selectedGroup.summary && <p className="space-detail-summary">{selectedGroup.summary}</p>}
              <div className="space-group-stars">
                {[...selectedGroup.members]
                  .sort((a, b) => (a.role === 'core' ? -1 : b.role === 'core' ? 1 : 0))
                  .map((m) => {
                    const st = byId.get(m.starId);
                    if (!st) return null;
                    return (
                      <button key={m.starId} type="button" className="space-group-star" onClick={() => { setTab('star'); select(m.starId); }}>
                        {m.role === 'core' && <span className="space-role">{t('spaceCoreStar')}</span>}
                        {m.role === 'turn' && <span className="space-role">{t('spaceTurnStar')}</span>}
                        {st.title}
                      </button>
                    );
                  })}
              </div>
            </>
          }
        />
      )}
    </div>
  );
};

/**
 * 詳細カードの共通の形: 見出し + 説明(たたむ間は4行まで)+ 残り。
 * compact(幅が狭いとき)は、はじめは見出しと説明だけ。続きの頭を薄く見せ、「続きを見る」を出す。
 * 開く: 上へスワイプ・下へのホイール・つまみ・「続きを見る」。閉じる: 一番上で下へスワイプ・上へのホイール・つまみ。
 * 別の星・まとまりに変わったら、key で作り直してたたんだ状態に戻す。
 */
const FoldCard: React.FC<{
  cardRef: React.RefObject<HTMLDivElement | null>;
  className: string;
  label: string;
  compact: boolean;
  onClose: () => void;
  onExpandChange: (open: boolean) => void;
  head: React.ReactNode;
  desc?: string | null;
  rest: React.ReactNode | null;
}> = ({ cardRef, className, label, compact, onClose, onExpandChange, head, desc, rest }) => {
  const { t } = useLanguage();
  const [open, setOpen] = useState(false);
  const touch = useRef<{ y: number; top: number } | null>(null);
  const wheel = useRef({ sum: 0, at: 0 });
  const hasMore = rest != null;
  const folded = compact && hasMore && !open;
  const setOpenTo = (v: boolean) => {
    if (v === open || !hasMore) return;
    setOpen(v);
    if (!v && cardRef.current) cardRef.current.scrollTop = 0;
    onExpandChange(v);
  };
  const atTop = () => (cardRef.current?.scrollTop ?? 0) <= 0;
  return (
    <div
      ref={cardRef}
      className={`${className}${compact ? ' is-compact' : ''}${folded ? ' is-folded' : ''}${compact && open ? ' is-open' : ''}`}
      role="dialog"
      aria-label={label}
      onTouchStart={(e) => {
        if (!compact) return;
        touch.current = { y: e.touches[0].clientY, top: cardRef.current?.scrollTop ?? 0 };
      }}
      onTouchEnd={(e) => {
        const st = touch.current;
        touch.current = null;
        if (!compact || !st) return;
        const dy = e.changedTouches[0].clientY - st.y;
        if (!open && dy < -40) setOpenTo(true);
        else if (open && st.top <= 0 && atTop() && dy > 50) setOpenTo(false);
      }}
      onWheel={(e) => {
        if (!compact || !hasMore) return;
        const w = wheel.current;
        const now = performance.now();
        if (now - w.at > 300) w.sum = 0;
        w.at = now;
        w.sum += e.deltaY;
        if (!open && w.sum > 40) {
          w.sum = 0;
          setOpenTo(true);
        } else if (open && atTop() && w.sum < -40) {
          w.sum = 0;
          setOpenTo(false);
        }
      }}
    >
      {compact && hasMore && (
        <button type="button" className="space-fold-grab" onClick={() => setOpenTo(!open)} aria-label={open ? t('spaceCardLess') : t('spaceCardMore')} aria-expanded={open}>
          <span />
        </button>
      )}
      <button type="button" className="space-detail-close" onClick={onClose} aria-label={t('spaceClose')}>
        <X size={20} />
      </button>
      {head}
      {desc && <p className={`space-detail-desc${folded ? ' is-clamped' : ''}`}>{desc}</p>}
      {hasMore &&
        (folded ? (
          <>
            <div className="space-fold-peek" aria-hidden="true" inert>
              {rest}
            </div>
            <button type="button" className="space-fold-more" onClick={() => setOpenTo(true)}>
              <ChevronUp size={16} aria-hidden="true" />
              {t('spaceCardMore')}
            </button>
          </>
        ) : (
          <div className={compact ? 'space-fold-rest' : undefined}>{rest}</div>
        ))}
    </div>
  );
};

/** 星雲のサムネイル: メンバーの星の色を重ねた雲(球ではなく、ちぎれたモヤ) */
const NebulaThumb: React.FC<{ group: GalaxyGroup; engine: SpaceEngine | null; size: number }> = ({ group, engine, size }) => {
  const ref = useRef<HTMLCanvasElement>(null);
  const cols = group.members
    .slice(0, 4)
    .map((m) => engine?.lookOf(m.starId)?.base)
    .filter((c): c is [number, number, number] => !!c);
  const colKey = cols.map((c) => c.join(',')).join('|');
  useEffect(() => {
    if (ref.current) drawNebulaThumb(ref.current, group.id, cols, size);
    // cols は colKey から決まる
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [group.id, colKey, size]);
  return <canvas ref={ref} className="space-nebula-thumb" style={{ width: size, height: size }} aria-hidden="true" />;
};

const ConstellationThumb: React.FC<{ group: GalaxyGroup; size: number }> = ({ group, size }) => {
  const ref = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    if (ref.current) drawConstellationThumb(ref.current, group, size);
  }, [group, size]);
  return <canvas ref={ref} className="space-con-thumb" style={{ width: size, height: size }} aria-hidden="true" />;
};

const GroupRow: React.FC<{
  group: GalaxyGroup;
  engineRef: React.MutableRefObject<SpaceEngine | null>;
  selected: boolean;
  meta: string;
  onClick: () => void;
}> = ({ group, engineRef, selected, meta, onClick }) => (
  <button type="button" className={`space-row${selected ? ' is-selected' : ''}`} onClick={onClick}>
    {group.kind === 'constellation' ? (
      <ConstellationThumb group={group} size={44} />
    ) : (
      <NebulaThumb group={group} engine={engineRef.current} size={44} />
    )}
    <span className="space-row-body">
      <span className="space-row-title">{group.name}</span>
      <span className="space-row-meta">{meta}</span>
    </span>
  </button>
);

function groupByMonth(list: GalaxyStar[]): [string, GalaxyStar[]][] {
  const out: [string, GalaxyStar[]][] = [];
  for (const s of list) {
    const m = s.occurredAt.slice(0, 7);
    const last = out[out.length - 1];
    if (last && last[0] === m) last[1].push(s);
    else out.push([m, [s]]);
  }
  return out;
}

const StarRow: React.FC<{
  star: GalaxyStar;
  engineRef: React.MutableRefObject<SpaceEngine | null>;
  selected: boolean;
  sourceLabel: string;
  onClick: () => void;
  formatDate: (d: string, o?: Intl.DateTimeFormatOptions) => string;
}> = ({ star, engineRef, selected, sourceLabel, onClick, formatDate }) => {
  const cvRef = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    const look = engineRef.current?.lookOf(star.id);
    if (cvRef.current && look) drawThumb(cvRef.current, look);
  }, [star, engineRef]);
  return (
    <button type="button" className={`space-row${selected ? ' is-selected' : ''}`} onClick={onClick}>
      <canvas ref={cvRef} aria-hidden="true" />
      <span className="space-row-body">
        <span className="space-row-title">{star.title}</span>
        <span className="space-row-meta">
          <span className="space-src">{sourceLabel}</span>
          {formatDate(star.occurredAt, { month: 'numeric', day: 'numeric' })}
          {star.children.length > 0 && <span className="space-dots">{'●'.repeat(Math.min(star.children.length, 8))}</span>}
        </span>
      </span>
    </button>
  );
};

const SheetHandle: React.FC<{
  sheet: Sheet;
  setSheet: (s: Sheet) => void;
  indexRef: React.RefObject<HTMLDivElement | null>;
  label: string;
}> = ({ sheet, setSheet, indexRef, label }) => {
  const drag = useRef<{ y0: number; h0: number; moved: boolean } | null>(null);
  return (
    <div
      className="space-handle"
      role="button"
      tabIndex={0}
      aria-label={label}
      onKeyDown={(e) => {
        if (e.key === 'Enter' || e.key === ' ') setSheet(sheet === 'peek' ? 'half' : sheet === 'half' ? 'full' : 'peek');
      }}
      onPointerDown={(e) => {
        const el = indexRef.current;
        if (!el) return;
        (e.target as HTMLElement).setPointerCapture?.(e.pointerId);
        drag.current = { y0: e.clientY, h0: el.getBoundingClientRect().height, moved: false };
        el.style.transition = 'none';
      }}
      onPointerMove={(e) => {
        const el = indexRef.current;
        const d = drag.current;
        if (!el || !d) return;
        if (Math.abs(e.clientY - d.y0) > 6) d.moved = true;
        const parentH = el.parentElement?.clientHeight ?? window.innerHeight;
        el.style.height = `${Math.min(parentH * 0.92, Math.max(80, d.h0 + (d.y0 - e.clientY)))}px`;
      }}
      onPointerUp={() => {
        const el = indexRef.current;
        const d = drag.current;
        drag.current = null;
        if (!el || !d) return;
        el.style.transition = '';
        if (!d.moved) {
          const next: Sheet = sheet === 'peek' ? 'half' : sheet === 'half' ? 'full' : 'peek';
          el.style.height = SHEET_HEIGHT[next];
          setSheet(next);
          return;
        }
        const parentH = el.parentElement?.clientHeight ?? window.innerHeight;
        const h = el.getBoundingClientRect().height;
        const snaps: [Sheet, number][] = [['peek', 96], ['half', parentH * 0.5], ['full', parentH * 0.88]];
        const best = snaps.reduce((b, s) => (Math.abs(s[1] - h) < Math.abs(b[1] - h) ? s : b));
        el.style.height = SHEET_HEIGHT[best[0]];
        setSheet(best[0]);
      }}
    />
  );
};
