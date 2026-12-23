import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureChecklistsScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={4}
      total={6}
      icon="checkbox-outline"
      titleKey="onboarding.features.checklists.title"
      descriptionKey="onboarding.features.checklists.description"
      onBack={() => router.back()}
      onNext={() => router.push('/onboarding/features/reports')}
    />
  );
}
