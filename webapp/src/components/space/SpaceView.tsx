import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ChevronLeft, PanelRightClose, PanelRightOpen, X } from 'lucide-react';
import { useLanguage } from '../../i18n/LanguageContext';
import { SpaceEngine, drawThumb, type Rect, type WarpPoint } from '../../lib/space/spaceEngine';
import { fetchGalaxyStarList } from '../../lib/space/galaxyStarList';
import { KIND_COLOR, type GalaxyStar } from '../../lib/space/starLook';
import { rgba } from '../../lib/space/starForgeCore';

/**
 * 星空View(計画 06 の 4)。銀河ページでズームの上限を越えて広げる/「星空へ」でワープして入る。
 * 今は星だけ(星雲・星座のタブは、本番に仕組みができてから出す)。
 * - 図鑑: スマホ = ボトムシート(最小/半分/全体)、PC(幅1024px以上)= 右サイドバー 360px
 * - 詳細カード: 星の名前・説明・日付・子(伴星)の一覧・出どころへのリンク
 * - 戻る: 左上のボタン / 星空の端でさらに引く → 逆ワープで銀河へ
 */

type Sheet = 'peek' | 'half' | 'full';
const SHEET_HEIGHT: Record<Sheet, string> = { peek: '96px', half: '50%', full: '88%' };
type Filter = 'all' | 'lecture' | 'chat';

interface SpaceViewProps {
  userId: string;
  /** ワープを始めたときの銀河の星(投影した位置) */
  warpPoints: WarpPoint[];
  /** 逆ワープが終わった(銀河ページに戻る) */
  onExited: () => void;
}

let cache: { userId: string; stars: GalaxyStar[] } | null = null;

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
  const [selectedId, setSelectedId] = useState<string | null>(null);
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
    fetchGalaxyStarList(userId)
      .then((list) => {
        if (!alive) return;
        cache = { userId, stars: list };
        setStars(list);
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
      onSelect: (id) => setSelectedId(id),
      onRequestExit: () => {
        setLeaving(true);
        setSelectedId(null);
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

  useEffect(() => {
    if (stars) engineRef.current?.setStars(stars);
  }, [stars]);

  useEffect(() => {
    const root = rootRef.current;
    if (!root) return;
    const ro = new ResizeObserver(() => setWide(root.clientWidth >= 1024));
    ro.observe(root);
    return () => ro.disconnect();
  }, []);

  const byId = useMemo(() => new Map((stars ?? []).map((s) => [s.id, s])), [stars]);
  const selected = selectedId ? byId.get(selectedId) ?? null : null;

  const select = useCallback((id: string | null, fly = true) => {
    setSelectedId(id);
    engineRef.current?.select(id, fly);
    if (id && !wideRef.current) setSheet('peek');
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
    engineRef.current?.warpOut();
  };

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== 'Escape') return;
      if (selectedId) setSelectedId(null);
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
        {wide && (
          <button
            type="button"
            className="galaxy-circle-btn"
            onClick={() => setCollapsed((v) => !v)}
            aria-label={t('spaceIndexToggle')}
            title={t('spaceIndexToggle')}
          >
            {collapsed ? <PanelRightOpen size={18} /> : <PanelRightClose size={18} />}
          </button>
        )}
      </div>

      {showUI && (
        <aside
          ref={indexRef}
          className={`space-index ${wide ? 'is-side' : 'is-sheet'}${wide && collapsed ? ' is-collapsed' : ''}`}
          style={wide ? undefined : { height: SHEET_HEIGHT[sheet] }}
          aria-label={t('spaceIndexTitle')}
        >
          {!wide && <SheetHandle sheet={sheet} setSheet={setSheet} indexRef={indexRef} label={t('spaceIndexTitle')} />}
          <div className="space-index-head">
            <div className="space-tabs" role="tablist">
              <button type="button" role="tab" aria-selected="true" className="space-tab is-on" onClick={() => !wide && sheet === 'peek' && setSheet('half')}>
                {t('spaceTabStars')}
                <span className="space-tab-n">{formatNumber(totals.all)}</span>
              </button>
            </div>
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
          </div>
          <div className="space-list">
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
          </div>
        </aside>
      )}

      {showUI && selected && (
        <div
          ref={detailRef}
          className={`space-detail${wide ? ' is-wide' : ''}${!wide && sheet !== 'peek' ? ' is-tucked' : ''}`}
          role="dialog"
          aria-label={selected.title}
        >
          <button type="button" className="space-detail-close" onClick={() => setSelectedId(null)} aria-label={t('spaceClose')}>
            <X size={20} />
          </button>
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
          {selected.description && <p className="space-detail-desc">{selected.description}</p>}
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
        </div>
      )}
    </div>
  );
};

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
