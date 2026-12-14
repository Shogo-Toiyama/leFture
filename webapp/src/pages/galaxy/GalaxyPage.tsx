import React, { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ChevronLeft, ChevronRight, MoreHorizontal, RefreshCw, Check } from 'lucide-react';
import { useAuth } from '../../auth/AuthProvider';
import { GalaxyView, type GalaxyWarpBridge, type GalaxyZoomInfo } from '../../components/GalaxyView';
import { SpaceView } from '../../components/space/SpaceView';
import type { WarpPoint } from '../../lib/space/spaceEngine';
import { Modal } from '../../components/Modal';
import { useGalaxyStats, type GalaxyActivity, type GalaxyStarsBreakdown } from '../../hooks/useGalaxyStats';
import { useLanguage } from '../../i18n/LanguageContext';
import { galaxySeedForUser } from '../../lib/galaxyGrowth';
import { galaxyShownIn, navigateWithViewTransition } from '../../lib/viewTransition';

/**
 * 銀河ページ。全面の銀河(ドラッグで回転・ホイールやピンチでズーム)の上に、
 * 上部: 銀河のタイトルと集めた星の数 / 下部: 「これまでの活動」(授業・チャット)を重ねる。
 * 「くわしく」で Stats 詳細のモーダルが開く。日記・星座・星雲は、機能ができたら項目を足す。
 * データは、アプリを開いているあいだ1つの置き場(useGalaxyStats)から読む。ページを開くたびには取らず、まだ取れていないときと更新ボタンのときだけサーバーへ聞く。
 * ズームの上限を越えてさらに広げる(上限の1.35倍)か、上限の80%を越えると出る「星空へ」で、ワープして星空View に入る(計画 06 の 4-0)。
 */
export const GalaxyPage: React.FC = () => {
  const { t, formatNumber } = useLanguage();
  const { user } = useAuth();
  const navigate = useNavigate();
  const { stars, activity, reloading, reload } = useGalaxyStats(user?.id);
  const [autoRotate, setAutoRotate] = useState(true);
  const [menuOpen, setMenuOpen] = useState(false);
  const [detailOpen, setDetailOpen] = useState(false);
  const menuRef = useRef<HTMLDivElement>(null);
  const warpBridgeRef = useRef<GalaxyWarpBridge | null>(null);
  const [zoomInfo, setZoomInfo] = useState<GalaxyZoomInfo>({ nearMax: false, over: 0 });
  const [space, setSpace] = useState<{ points: WarpPoint[] } | null>(null);

  const enterSpace = () => {
    if (space || !user) return;
    setMenuOpen(false);
    setSpace({ points: warpBridgeRef.current?.snapshot() ?? [] });
  };
  const exitedSpace = () => {
    setSpace(null);
    setZoomInfo({ nearMax: false, over: 0 });
    warpBridgeRef.current?.settleAfterReturn();
  };

  useEffect(() => {
    if (!menuOpen) return;
    const onDown = (e: PointerEvent) => {
      if (!menuRef.current?.contains(e.target as Node)) setMenuOpen(false);
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMenuOpen(false);
    };
    document.addEventListener('pointerdown', onDown);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('pointerdown', onDown);
      document.removeEventListener('keydown', onKey);
    };
  }, [menuOpen]);

  const goBack = () => {
    // Home の銀河の枠へ縮んで戻る(View Transitions)
    navigateWithViewTransition(() => {
      if (window.history.length > 1) navigate(-1);
      else navigate('/');
    }, galaxyShownIn('.home-hero'));
  };

  return (
    <div className={`galaxy-page${space ? ' is-in-space' : ''}`}>
      <GalaxyView
        className="galaxy-page-view"
        interactive
        autoRotate={autoRotate}
        earnedStars={stars?.total ?? null}
        seed={galaxySeedForUser(user?.id)}
        warpBridgeRef={warpBridgeRef}
        onZoomInfo={setZoomInfo}
        onWarpRequest={enterSpace}
      />
      <div className="galaxy-warp-edge" style={{ opacity: space ? 0 : zoomInfo.over }} aria-hidden="true" />
      {!space && (
        <button type="button" className={`galaxy-to-space${zoomInfo.nearMax ? ' is-shown' : ''}`} onClick={enterSpace} tabIndex={zoomInfo.nearMax ? 0 : -1}>
          {t('spaceToSpace')}
        </button>
      )}

      <header className="galaxy-page-top">
        <button type="button" className="galaxy-circle-btn" onClick={goBack} aria-label={t('galaxyBack')}>
          <ChevronLeft size={20} strokeWidth={2.4} />
        </button>
        <div className="galaxy-page-heading">
          <h1 className="galaxy-page-title">{t('yourGalaxy')}</h1>
          <p className="galaxy-page-count">
            <span className="galaxy-page-count-num">{stars ? formatNumber(stars.total) : '–'}</span>
            <span className="galaxy-page-count-unit">{t('galaxyPageStarsUnit')}</span>
          </p>
        </div>
        <div className="galaxy-menu" ref={menuRef}>
          <button
            type="button"
            className="galaxy-circle-btn"
            aria-haspopup="menu"
            aria-expanded={menuOpen}
            aria-label={t('galaxyMenuTooltip')}
            onClick={() => setMenuOpen((v) => !v)}
          >
            <MoreHorizontal size={20} strokeWidth={2.2} />
          </button>
          {menuOpen && (
            <div className="galaxy-menu-list" role="menu">
              <button
                type="button"
                role="menuitemcheckbox"
                aria-checked={autoRotate}
                className="galaxy-menu-item"
                onClick={() => {
                  setAutoRotate((v) => !v);
                  setMenuOpen(false);
                }}
              >
                <span className="galaxy-menu-check">{autoRotate && <Check size={16} strokeWidth={2.6} />}</span>
                {t('galaxyMenuAutoRotate')}
              </button>
            </div>
          )}
        </div>
      </header>

      {activity && (
        <section className="galaxy-activity" aria-label={t('galaxyActivityTitle')}>
          <div className="galaxy-activity-head">
            <span>{t('galaxyActivityTitle')}</span>
            <div className="galaxy-activity-actions">
              <ReloadButton reloading={reloading} onClick={() => void reload()} />
              <button type="button" className="galaxy-more" onClick={() => setDetailOpen(true)}>
                {t('galaxyActivityMore')}
                <ChevronRight size={15} strokeWidth={2.4} />
              </button>
            </div>
          </div>
          <div className="galaxy-activity-stats">
            <div className="galaxy-stat">
              <div className="galaxy-stat-name">{t('galaxyStatLectures')}</div>
              <div className="galaxy-stat-value">
                {formatNumber(activity.lectureCount)}
                <small>{t('galaxyUnitLectures')}</small>
              </div>
              <div className="galaxy-stat-sub">
                {formatHours(formatNumber, activity)} {t('galaxyUnitHours')}
              </div>
            </div>
            <div className="galaxy-stat">
              <div className="galaxy-stat-name">{t('galaxyStatChat')}</div>
              <div className="galaxy-stat-value">
                {formatNumber(activity.chatMessageCount)}
                <small>{t('galaxyUnitMessages')}</small>
              </div>
              <div className="galaxy-stat-sub">{t('galaxyStatChatNote')}</div>
            </div>
          </div>
        </section>
      )}

      {space && user && <SpaceView userId={user.id} warpPoints={space.points} onExited={exitedSpace} />}

      <Modal open={detailOpen} onClose={() => setDetailOpen(false)} title={t('galaxyStatsTitle')}>
        <GalaxyStatsDetail
          stars={stars}
          activity={activity}
          reloading={reloading}
          onReload={() => void reload()}
        />
      </Modal>
    </div>
  );
};

function formatHours(formatNumber: (v: number, o?: Intl.NumberFormatOptions) => string, activity: GalaxyActivity) {
  return formatNumber(activity.lectureSeconds / 3600, { maximumFractionDigits: 1 });
}

const ReloadButton: React.FC<{ reloading: boolean; onClick: () => void }> = ({ reloading, onClick }) => {
  const { t } = useLanguage();
  return (
    <button
      type="button"
      className="galaxy-reload"
      onClick={onClick}
      disabled={reloading}
      aria-label={t('galaxyReloadTooltip')}
      title={t('galaxyReloadTooltip')}
    >
      <RefreshCw size={16} strokeWidth={2.2} className={reloading ? 'is-spinning' : undefined} />
    </button>
  );
};

const GalaxyStatsDetail: React.FC<{
  stars: GalaxyStarsBreakdown | null;
  activity: GalaxyActivity | null;
  reloading: boolean;
  onReload: () => void;
}> = ({ stars, activity, reloading, onReload }) => {
  const { t, formatNumber } = useLanguage();
  const row = (label: string, value: string) => (
    <div className="galaxy-detail-row" key={label}>
      <span>{label}</span>
      <strong>{value}</strong>
    </div>
  );
  const starUnit = (n: number) => `${formatNumber(n)} ${t('galaxyUnitStars')}`;
  return (
    <div className="galaxy-detail">
      <div className="galaxy-detail-reload">
        <ReloadButton reloading={reloading} onClick={onReload} />
      </div>
      {stars && (
        <section>
          <h3>{t('galaxyStatsSectionStars')}</h3>
          {row(t('galaxyStatsEarned'), starUnit(stars.total))}
          {row(t('galaxyStatsFromLectures'), starUnit(stars.bySource.lecture ?? 0))}
          {row(t('galaxyStatsFromChat'), starUnit(stars.bySource.chat ?? 0))}
        </section>
      )}
      {activity && (
        <>
          <section>
            <h3>{t('galaxyStatsSectionLectures')}</h3>
            {row(t('galaxyStatsLectureCount'), `${formatNumber(activity.lectureCount)} ${t('galaxyUnitLectures')}`)}
            {row(t('galaxyStatsLectureHours'), `${formatHours(formatNumber, activity)} ${t('galaxyUnitHours')}`)}
            <p className="galaxy-detail-hint">{t('galaxyStatsHoursHint')}</p>
          </section>
          <section>
            <h3>{t('galaxyStatsSectionChat')}</h3>
            {row(t('galaxyStatsMessages'), `${formatNumber(activity.chatMessageCount)} ${t('galaxyUnitMessages')}`)}
          </section>
        </>
      )}
    </div>
  );
};
