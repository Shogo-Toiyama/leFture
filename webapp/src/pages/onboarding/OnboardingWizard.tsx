import React, { useCallback, useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { notifyProfileUpdate } from '../../hooks/useProfile';
import { markOnboardingCompleted } from '../../lib/profile';
import { seedTutorial } from '../../lib/tutorial';
import { isLanguage } from '../../i18n/translations';
import { LanguageHeaderButton } from '../../components/auth/LanguageHeaderButton';
import { OnboardingTopBar } from './OnboardingTopBar';
import { OnboardingIntroStep } from './steps/OnboardingIntroStep';
import { OnboardingLanguageStep } from './steps/OnboardingLanguageStep';
import { OnboardingProfileStep } from './steps/OnboardingProfileStep';
import { OnboardingPlanStep } from './steps/OnboardingPlanStep';
import { OnboardingDoneStep } from './steps/OnboardingDoneStep';

type Step = 'intro' | 'language' | 'profile' | 'plan' | 'done';
const STEPS: Step[] = ['intro', 'language', 'profile', 'plan', 'done'];

// onboarding_page.dart準拠。Webはネイティブ権限が無いためPermissionsステップを
// 省き、Intro → Language → Profile → Plan → Done の5画面構成にする。
// 各ステップの上のグラデーション演出色もFlutter版のAppColorsと同じ値
// (cosmicBlue/growthGreen/starGold)。
const STEP_GRADIENT: Partial<Record<Step, string>> = {
  language: '66, 165, 245', // --blue
  profile: '76, 175, 80', // --green
};

export const OnboardingWizard: React.FC = () => {
  const navigate = useNavigate();
  const [step, setStep] = useState<Step>('intro');
  const [saveFailed, setSaveFailed] = useState(false);
  const completion = useRef<Promise<boolean> | null>(null);

  useEffect(() => {
    window.scrollTo({ top: 0 });
  }, [step]);

  const saveCompletion = useCallback(() => {
    if (completion.current) return completion.current;

    setSaveFailed(false);
    completion.current = markOnboardingCompleted()
      .then((updatedProfile) => {
        notifyProfileUpdate(updatedProfile);
        const displayLanguage = updatedProfile.metadata?.display_language;
        seedTutorial(isLanguage(displayLanguage) ? displayLanguage : 'ja').catch((error) => {
          console.error('Failed to seed tutorial lecture', error);
        });
        return true;
      })
      .catch((error) => {
        console.error('Failed to save onboarding completion', error);
        completion.current = null;
        setSaveFailed(true);
        return false;
      });
    return completion.current;
  }, []);

  // Start saving when Done appears so closing the tab after the save also keeps onboarding complete.
  useEffect(() => {
    if (step === 'done') void saveCompletion();
  }, [step, saveCompletion]);

  const finish = async () => {
    if (await saveCompletion()) navigate('/', { replace: true });
  };

  const goTo = (s: Step) => setStep(s);
  const stepIndex = STEPS.indexOf(step);
  const back = () => {
    if (stepIndex > 0) goTo(STEPS[stepIndex - 1]);
  };
  const next = () => {
    if (stepIndex < STEPS.length - 1) goTo(STEPS[stepIndex + 1]);
  };

  const indicatorIndex = { language: 0, profile: 1, plan: 2 }[step as 'language' | 'profile' | 'plan'];
  const showTopBar = step === 'language' || step === 'profile' || step === 'plan';
  const isFullBleed = step === 'plan';
  const gradientColor = STEP_GRADIENT[step];

  return (
    <div className="onb-page">
      <div
        className="onb-bg-gradient"
        style={{
          background: gradientColor
            ? `linear-gradient(to bottom, rgba(${gradientColor}, 0.32), rgba(${gradientColor}, 0.1) 18%, transparent 35%)`
            : 'transparent',
        }}
        aria-hidden="true"
      />

      {step === 'intro' && (
        <div className="onb-intro-lang-btn">
          <LanguageHeaderButton />
        </div>
      )}

      {showTopBar && (
        <div className="onb-top-bar-wrap">
          <OnboardingTopBar onBack={back} currentStepIndex={indicatorIndex} />
        </div>
      )}

      <div className={isFullBleed ? 'plans-page-inner' : 'onb-content-narrow'} key={step}>
        {step === 'intro' && <OnboardingIntroStep onNext={next} />}
        {step === 'language' && <OnboardingLanguageStep onNext={next} />}
        {step === 'profile' && <OnboardingProfileStep onNext={next} />}
        {step === 'plan' && <OnboardingPlanStep onNext={next} />}
        {step === 'done' && <OnboardingDoneStep onFinish={finish} saveFailed={saveFailed} />}
      </div>
    </div>
  );
};
