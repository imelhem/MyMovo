import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureFleetScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={6}
      total={6}
      icon="car-outline"
      titleKey="onboarding.features.fleet.title"
      descriptionKey="onboarding.features.fleet.description"
      onBack={() => router.back()}
      isLast
      onNext={() => router.push('/onboarding/vehicle')}
    />
  );
}
