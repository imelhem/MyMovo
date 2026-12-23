import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureMaintenanceScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={3}
      total={6}
      icon="construct"
      titleKey="onboarding.features.maintenance.title"
      descriptionKey="onboarding.features.maintenance.description"
      onBack={() => router.back()}
      onNext={() => router.push('/onboarding/features/checklists')}
    />
  );
}
