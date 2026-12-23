import { useRouter } from 'expo-router';

import { OnboardingFeatureStep } from '@/components/onboarding-feature-step';

export default function OnboardingFeatureExpensesScreen() {
  const router = useRouter();

  return (
    <OnboardingFeatureStep
      step={2}
      total={6}
      icon="cash-outline"
      titleKey="onboarding.features.expenses.title"
      descriptionKey="onboarding.features.expenses.description"
      onBack={() => router.back()}
      onNext={() => router.push('/onboarding/features/maintenance')}
    />
  );
}
