import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureReportsScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={5}
      total={6}
      icon="pie-chart-outline"
      titleKey="onboarding.features.reports.title"
      descriptionKey="onboarding.features.reports.description"
      onBack={() => router.back()}
      onNext={() => router.push('/onboarding/features/fleet')}
    />
  );
}
