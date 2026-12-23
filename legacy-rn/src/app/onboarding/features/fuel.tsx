import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureFuelScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={1}
      total={6}
      icon="flame"
      titleKey="onboarding.features.fuel.title"
      descriptionKey="onboarding.features.fuel.description"
      onNext={() => router.push('/onboarding/features/expenses')}
    />
  );
}
