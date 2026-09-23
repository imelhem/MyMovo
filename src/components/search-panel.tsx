import Ionicons from '@expo/vector-icons/Ionicons';
import { useState } from 'react';
import { Modal, Pressable, ScrollView, Text, TextInput, View } from 'react-native';

import { DateField } from '@/components/date-field';
import { useAppTheme } from '@/context/settings';
import { RANGE_OPTIONS, type RangeKey } from '@/utils/record-filter';

type SearchPanelProps = {
  query: string;
  onQuery: (query: string) => void;
  typeOptions: { key: string; label: string }[];
  typeFilter: string;
  onTypeFilter: (key: string) => void;
  range: RangeKey;
  onRange: (range: RangeKey) => void;
  customStart: string;
  onCustomStart: (value: string) => void;
  customEnd: string;
  onCustomEnd: (value: string) => void;
  totalText: string;
};

/**
 * Shared record search panel: text box, type filter chips, time-range
 * modal picker, custom date range, and a result total. Used identically
 * by Garage and Reports.
 */
export function SearchPanel({
  query,
  onQuery,
  typeOptions,
  typeFilter,
  onTypeFilter,
  range,
  onRange,
  customStart,
  onCustomStart,
  customEnd,
  onCustomEnd,
  totalText,
}: SearchPanelProps) {
  const { palette } = useAppTheme();
  const [rangeOpen, setRangeOpen] = useState(false);
  const searching = query.trim() !== '';

  return (
    <View className="gap-2 pb-1">
      <View className="flex-row items-center gap-2 rounded-2xl border border-border bg-card px-4 py-1">
        <Ionicons name="search" size={18} color={palette.foregroundMuted} />
        <TextInput
          value={query}
          onChangeText={onQuery}
          placeholder="Search records…"
          placeholderTextColor={palette.foregroundMuted}
          returnKeyType="search"
          autoFocus
          className="flex-1 py-2.5 font-sans text-base text-foreground"
        />
        {searching ? (
          <Pressable
            accessibilityRole="button"
            accessibilityLabel="Clear search"
            onPress={() => onQuery('')}
            hitSlop={8}
          >
            <Ionicons name="close-circle" size={18} color={palette.foregroundMuted} />
          </Pressable>
        ) : null}
      </View>
      <View className="flex-row flex-wrap items-center gap-2">
        {typeOptions.map((option) => {
          const active = option.key === typeFilter;
          return (
            <Pressable
              key={option.key}
              accessibilityRole="radio"
              accessibilityState={{ selected: active }}
              onPress={() => onTypeFilter(option.key)}
              className={`rounded-full border px-3 py-1.5 ${
                active ? 'border-brand bg-brand' : 'border-border bg-card'
              }`}
            >
              <Text
                className={`text-xs ${
                  active
                    ? 'font-sans-semibold text-on-brand'
                    : 'font-sans text-foreground'
                }`}
              >
                {option.label}
              </Text>
            </Pressable>
          );
        })}
      </View>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel="Select time range"
        onPress={() => setRangeOpen(true)}
        className="flex-row items-center gap-3 rounded-2xl border border-border bg-card py-2.5 pl-4 pr-2.5"
      >
        <Ionicons name="calendar-outline" size={18} color={palette.brand} />
        <Text className="flex-1 font-sans text-base text-foreground" numberOfLines={1}>
          {range === 'custom' && customStart && customEnd
            ? `${customStart} → ${customEnd}`
            : (RANGE_OPTIONS.find((o) => o.key === range)?.label ?? 'All time')}
        </Text>
        <View className="h-9 w-9 items-center justify-center rounded-full bg-brand">
          <Ionicons name="chevron-down" size={20} color={palette.onBrand} />
        </View>
      </Pressable>
      {range === 'custom' ? (
        <View className="flex-row gap-3">
          <View className="flex-1">
            <DateField
              label="Start date"
              value={customStart}
              onChange={onCustomStart}
            />
          </View>
          <View className="flex-1">
            <DateField
              label="End date"
              value={customEnd}
              onChange={onCustomEnd}
            />
          </View>
        </View>
      ) : null}
      <Text className="font-sans text-xs text-foreground-muted">{totalText}</Text>

      <Modal
        visible={rangeOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setRangeOpen(false)}
      >
        <View className="flex-1 items-center justify-center bg-black/60 px-6">
          <View className="max-h-[80%] w-full rounded-[20px] border border-border bg-card p-4">
            <View className="flex-row items-center justify-between pb-3">
              <Text className="font-sans-bold text-lg text-foreground">
                Time range
              </Text>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Close"
                onPress={() => setRangeOpen(false)}
                className="h-9 w-9 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
              >
                <Ionicons name="close" size={20} color={palette.foreground} />
              </Pressable>
            </View>
            <ScrollView
              nestedScrollEnabled
              keyboardShouldPersistTaps="handled"
              contentContainerStyle={{ gap: 4, paddingBottom: 4 }}
            >
              {RANGE_OPTIONS.map((option) => {
                const active = option.key === range;
                return (
                  <Pressable
                    key={option.key}
                    accessibilityRole="radio"
                    accessibilityState={{ selected: active }}
                    onPress={() => {
                      onRange(option.key);
                      setRangeOpen(false);
                    }}
                    className="flex-row items-center gap-3 rounded-2xl px-3 py-3 active:bg-background-elevated"
                  >
                    <View
                      className={`h-6 w-6 items-center justify-center rounded-full border ${
                        active ? 'border-brand bg-brand' : 'border-border'
                      }`}
                    >
                      {active ? (
                        <Ionicons name="checkmark" size={14} color={palette.onBrand} />
                      ) : null}
                    </View>
                    <Text
                      className={`flex-1 text-base ${
                        active
                          ? 'font-sans-semibold text-foreground'
                          : 'font-sans text-foreground'
                      }`}
                    >
                      {option.label}
                    </Text>
                  </Pressable>
                );
              })}
            </ScrollView>
            <Pressable
              accessibilityRole="button"
              onPress={() => setRangeOpen(false)}
              className="mt-3 items-center rounded-2xl bg-brand py-3.5 active:opacity-90"
            >
              <Text className="font-sans-semibold text-base text-on-brand">Done</Text>
            </Pressable>
          </View>
        </View>
      </Modal>
    </View>
  );
}
