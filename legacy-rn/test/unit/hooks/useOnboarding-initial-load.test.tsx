import { renderHook, waitFor } from '@testing-library/react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';

import { useOnboarding } from '@/hooks/useOnboarding';

/**
 * The first load of the onboarding flag happens once per module instance.
 * This suite lives in its own file because Jest gives every test file a
 * fresh module registry: the flag has to be written to storage BEFORE the
 * first render, otherwise the module has already loaded it.
 */
describe('useOnboarding initial load', () => {
  it('reads the persisted flag', async () => {
    await AsyncStorage.setItem('vehico_onboarding_completed', '1');

    const { result } = renderHook(() => useOnboarding());

    await waitFor(() => expect(result.current.completed).toBe(true));
    expect(result.current.isLoading).toBe(false);
  });
});
