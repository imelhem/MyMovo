import {
  activityEditRoute,
  activityDateTime,
  activityRecord,
} from '@/db/activity';
import {
  ExtraActivityDetails,
  type ExtraActivity,
} from '@/components/record-timeline';
import { getReminderById } from '@/db/reminders';
import { getReadingById } from '@/db/readings';
import { getRouteById } from '@/db/routes';
import { getIncomeById } from '@/db/incomes';
import Ionicons from '@expo/vector-icons/Ionicons';
import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import Feather from '@expo/vector-icons/Feather';
import { useFocusEffect, useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useCallback, useMemo, useRef, useState, type ReactNode } from 'react';
import {
  ActivityIndicator,
  Alert,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';

import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import { useSession } from '@/context/session';
import { useAppTheme } from '@/context/settings';
import { getExpenseById, type Expense } from '@/db/expenses';
import { getFuelLogById, type FuelLog } from '@/db/fuelLogs';
import { getListItems } from '@/db/lists';
import { getMaintenanceById, type MaintenanceRecord } from '@/db/maintenance';
import {
  getChecklistRunById,
  setChecklistRunItemChecked,
  type ChecklistRun,
} from '@/db/checklists';
import { displayName, getVehicleById } from '@/db/vehicles';
import {
  formatKm,
  formatMoney,
  formatTypeName,
  fuelTypeLabel,
} from '@/utils/format';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import type { OdometerUnit } from '@/db/settings';

type Kind =
  | 'fuel'
  | 'expense'
  | 'service'
  | 'checklist'
  | 'reminder'
  | 'reading'
  | 'route'
  | 'income';

function ServiceLogDetails({
  service,
  vehicleName,
  unit,
  locationName,
  driverName,
}: {
  service: MaintenanceRecord;
  vehicleName: string;
  unit?: OdometerUnit;
  locationName: string | null;
  driverName: string | null;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const styles = useMemo(() => makeDetailStyles(palette), [palette]);
  const name = formatTypeName(service.serviceTypes) || service.serviceType;
  const dateLine = service.date + (service.time ? ` · ${service.time}` : '');

  return (
    <View style={styles.section}>
      <View style={styles.card}>
        <View style={styles.heroRow}>
          <View style={styles.heroIcon}>
            <Ionicons name="construct" size={26} color={palette.brand} />
          </View>
          <View style={styles.heroText}>
            <Text style={styles.heroTitle} numberOfLines={2}>
              {name}
            </Text>
            <Text style={styles.heroDate}>{dateLine}</Text>
          </View>
        </View>
        <View style={styles.tileRow}>
          <View style={styles.tile}>
            <View style={styles.tileIcon}>
              <Ionicons name="car-sport" size={16} color={palette.brand} />
            </View>
            <Text style={styles.tileLabel}>
              {t('maintenance.logView.vehicle')}
            </Text>
            <Text style={styles.tileValue} numberOfLines={1}>
              {vehicleName || '—'}
            </Text>
          </View>
          <View style={styles.tile}>
            <View style={styles.tileIcon}>
              <MaterialCommunityIcons
                name="gauge"
                size={16}
                color={palette.brand}
              />
            </View>
            <Text style={styles.tileLabel}>
              {t('maintenance.logView.odometer')}
            </Text>
            <Text style={styles.tileValue} numberOfLines={1}>
              {service.odometer != null
                ? formatKm(service.odometer, unit)
                : '—'}
            </Text>
          </View>
        </View>
      </View>

      <View style={styles.card}>
        <Text style={styles.sectionTitle}>
          {t('maintenance.logView.costSummary')}
        </Text>
        <View style={styles.costRow}>
          <View style={styles.costIcon}>
            <Ionicons
              name={
                service.type === 'preventive'
                  ? 'shield-checkmark-outline'
                  : 'build-outline'
              }
              size={15}
              color={palette.brand}
            />
          </View>
          <Text style={styles.costName} numberOfLines={1}>
            {t('maintenance.logView.nature')}
          </Text>
          <Text style={styles.costAmount}>
            {t(`maintenance.serviceForm.kind.${service.type ?? 'other'}`)}
          </Text>
        </View>
        {service.items.map((item) => (
          <View key={item.serviceType} style={styles.costRow}>
            <View style={styles.costIcon}>
              <Ionicons name="build-outline" size={15} color={palette.brand} />
            </View>
            <Text style={styles.costName} numberOfLines={1}>
              {item.serviceType}
            </Text>
            <Text style={styles.costAmount}>{formatMoney(item.amount)}</Text>
          </View>
        ))}
        {service.discount > 0 ? (
          <View style={styles.costRow}>
            <View style={styles.costIcon}>
              <Ionicons name="cut-outline" size={15} color={palette.brand} />
            </View>
            <Text style={styles.costName} numberOfLines={1}>
              {t('maintenance.logView.discount')}
            </Text>
            <Text style={styles.costAmount}>
              −{formatMoney(service.discount)}
            </Text>
          </View>
        ) : null}
        <View style={styles.totalBlock}>
          <Text style={styles.totalLabel}>
            {t('maintenance.logView.totalCost')}
          </Text>
          <Text style={styles.totalValue}>
            {formatMoney(service.totalCost)}
          </Text>
        </View>
      </View>

      {service.title ||
      locationName ||
      driverName ||
      service.paymentMethod ||
      service.description ? (
        <View style={styles.card}>
          <Text style={styles.sectionTitle}>
            {t('maintenance.logView.details')}
          </Text>
          {service.title ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons name="text-outline" size={15} color={palette.brand} />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.title')}
              </Text>
              <Text style={styles.costAmount}>{service.title}</Text>
            </View>
          ) : null}
          {locationName ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="location-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.location')}
              </Text>
              <Text style={styles.costAmount}>{locationName}</Text>
            </View>
          ) : null}
          {driverName ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="person-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.driver')}
              </Text>
              <Text style={styles.costAmount}>{driverName}</Text>
            </View>
          ) : null}
          {service.paymentMethod ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons name="card-outline" size={15} color={palette.brand} />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.payment')}
              </Text>
              <Text style={styles.costAmount}>{service.paymentMethod}</Text>
            </View>
          ) : null}
          {service.description ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="document-text-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.description')}
              </Text>
              <Text style={styles.costAmount}>{service.description}</Text>
            </View>
          ) : null}
        </View>
      ) : null}

      {service.notes ? (
        <NoteCard
          styles={styles}
          palette={palette}
          title={t('maintenance.logView.notes')}
          icon={<Feather name="align-left" size={15} color={palette.brand} />}
          text={service.notes}
        />
      ) : null}
    </View>
  );
}

function makeDetailStyles(palette: {
  card: string;
  border: string;
  brand: string;
  foreground: string;
  foregroundMuted: string;
  backgroundElevated: string;
}) {
  const tint = `${palette.brand}26`;
  return StyleSheet.create({
    section: {
      gap: 12,
    },
    card: {
      backgroundColor: palette.card,
      borderColor: palette.border,
      borderWidth: 1,
      borderRadius: 16,
      padding: 16,
      shadowColor: '#000',
      shadowOpacity: 0.2,
      shadowRadius: 10,
      shadowOffset: { width: 0, height: 4 },
      elevation: 3,
    },
    heroRow: {
      flexDirection: 'row',
      alignItems: 'center',
      gap: 14,
    },
    heroIcon: {
      width: 56,
      height: 56,
      borderRadius: 28,
      alignItems: 'center',
      justifyContent: 'center',
      backgroundColor: tint,
    },
    heroText: {
      flex: 1,
      gap: 4,
    },
    heroTitle: {
      fontFamily: 'IBMPlexSansArabic_700Bold',
      fontSize: 20,
      letterSpacing: -0.4,
      color: palette.foreground,
    },
    heroDate: {
      fontFamily: 'IBMPlexMono_500Medium',
      fontSize: 13,
      letterSpacing: 0.3,
      color: palette.foregroundMuted,
    },
    tileRow: {
      flexDirection: 'row',
      gap: 10,
      marginTop: 14,
    },
    tile: {
      flex: 1,
      backgroundColor: palette.backgroundElevated,
      borderRadius: 12,
      padding: 12,
      gap: 6,
    },
    tileIcon: {
      width: 30,
      height: 30,
      borderRadius: 15,
      alignItems: 'center',
      justifyContent: 'center',
      backgroundColor: tint,
    },
    tileLabel: {
      fontFamily: 'IBMPlexSansArabic_500Medium',
      fontSize: 11,
      textTransform: 'uppercase',
      letterSpacing: 1,
      color: palette.foregroundMuted,
    },
    tileValue: {
      fontFamily: 'IBMPlexSansArabic_600SemiBold',
      fontSize: 14,
      color: palette.foreground,
    },
    sectionTitle: {
      fontFamily: 'IBMPlexSansArabic_600SemiBold',
      fontSize: 13,
      textTransform: 'uppercase',
      letterSpacing: 1.2,
      color: palette.foregroundMuted,
      marginBottom: 4,
    },
    costRow: {
      flexDirection: 'row',
      alignItems: 'center',
      gap: 10,
      paddingVertical: 8,
    },
    costIcon: {
      width: 30,
      height: 30,
      borderRadius: 15,
      alignItems: 'center',
      justifyContent: 'center',
      backgroundColor: tint,
    },
    costName: {
      flex: 1,
      fontFamily: 'IBMPlexSansArabic_500Medium',
      fontSize: 15,
      color: palette.foreground,
    },
    costAmount: {
      fontFamily: 'IBMPlexMono_500Medium',
      fontSize: 15,
      letterSpacing: 0.3,
      color: palette.foreground,
    },
    totalBlock: {
      marginTop: 10,
      backgroundColor: palette.backgroundElevated,
      borderRadius: 12,
      paddingVertical: 12,
      paddingHorizontal: 14,
      flexDirection: 'row',
      alignItems: 'center',
      justifyContent: 'space-between',
    },
    totalLabel: {
      fontFamily: 'IBMPlexSansArabic_700Bold',
      fontSize: 15,
      color: palette.foreground,
    },
    totalValue: {
      fontFamily: 'IBMPlexMono_700Bold',
      fontSize: 24,
      letterSpacing: 0.5,
      color: palette.brand,
    },
    noteHeader: {
      flexDirection: 'row',
      alignItems: 'center',
      gap: 10,
      marginBottom: 6,
    },
    noteText: {
      fontFamily: 'IBMPlexSansArabic_400Regular',
      fontSize: 15,
      lineHeight: 22,
      color: palette.foreground,
    },
  });
}

type DetailStyles = ReturnType<typeof makeDetailStyles>;

function HeroCard({
  styles,
  palette,
  icon,
  title,
  dateLine,
  tiles,
}: {
  styles: DetailStyles;
  palette: { brand: string; foreground: string; foregroundMuted: string };
  icon: ReactNode;
  title: string;
  dateLine: string;
  tiles: { icon: ReactNode; label: string; value: string }[];
}) {
  return (
    <View style={styles.card}>
      <View style={styles.heroRow}>
        <View style={styles.heroIcon}>{icon}</View>
        <View style={styles.heroText}>
          <Text style={styles.heroTitle} numberOfLines={2}>
            {title}
          </Text>
          <Text style={styles.heroDate}>{dateLine}</Text>
        </View>
      </View>
      {tiles.length > 0 ? (
        <View style={styles.tileRow}>
          {tiles.map((tile) => (
            <View key={tile.label} style={styles.tile}>
              <View style={styles.tileIcon}>{tile.icon}</View>
              <Text style={styles.tileLabel}>{tile.label}</Text>
              <Text style={styles.tileValue} numberOfLines={1}>
                {tile.value}
              </Text>
            </View>
          ))}
        </View>
      ) : null}
    </View>
  );
}

function CostSummary({
  styles,
  palette,
  rows,
  discount,
  totalLabel,
  total,
}: {
  styles: DetailStyles;
  palette: { brand: string; foreground: string };
  rows: { icon: ReactNode; name: string; amount: string; key: string }[];
  discount: number;
  totalLabel: string;
  total: string;
}) {
  const { t } = useAppTranslation();
  return (
    <View style={styles.card}>
      <Text style={styles.sectionTitle}>
        {t('maintenance.logView.costSummary')}
      </Text>
      {rows.map((row) => (
        <View key={row.key} style={styles.costRow}>
          <View style={styles.costIcon}>{row.icon}</View>
          <Text style={styles.costName} numberOfLines={1}>
            {row.name}
          </Text>
          <Text style={styles.costAmount}>{row.amount}</Text>
        </View>
      ))}
      {discount > 0 ? (
        <View style={styles.costRow}>
          <View style={styles.costIcon}>
            <Ionicons name="cut-outline" size={15} color={palette.brand} />
          </View>
          <Text style={styles.costName} numberOfLines={1}>
            {t('maintenance.logView.discount')}
          </Text>
          <Text style={styles.costAmount}>−{formatMoney(discount)}</Text>
        </View>
      ) : null}
      <View style={styles.totalBlock}>
        <Text style={styles.totalLabel}>{totalLabel}</Text>
        <Text style={styles.totalValue}>{total}</Text>
      </View>
    </View>
  );
}

function NoteCard({
  styles,
  palette,
  title,
  icon,
  text,
}: {
  styles: DetailStyles;
  palette: { brand: string };
  title: string;
  icon: ReactNode;
  text: string;
}) {
  return (
    <View style={styles.card}>
      <View style={styles.noteHeader}>
        <View style={styles.costIcon}>{icon}</View>
        <Text style={styles.sectionTitle}>{title}</Text>
      </View>
      <Text style={styles.noteText}>{text}</Text>
    </View>
  );
}

function FuelLogDetails({
  log,
  vehicleName,
  unit,
}: {
  log: FuelLog;
  vehicleName: string;
  unit?: OdometerUnit;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const styles = useMemo(() => makeDetailStyles(palette), [palette]);
  const isCharge = log.fuelType === 'Electric';
  // Named after the fuel type that was logged, translated when known.
  const name =
    fuelTypeLabel(log.fuelType) ||
    log.chargingStation ||
    log.station ||
    t('maintenance.timeline.fuelStop');
  const chargingTypeLabels: Record<string, string> = {
    slow: t('maintenance.fuelForm.chargingSlow'),
    fast: t('maintenance.fuelForm.chargingFast'),
    rapid: t('maintenance.fuelForm.chargingRapid'),
    ultra_rapid: t('maintenance.fuelForm.chargingUltra'),
  };
  return (
    <View style={styles.section}>
      <HeroCard
        styles={styles}
        palette={palette}
        icon={
          isCharge ? (
            <Ionicons name="flash" size={26} color={palette.brand} />
          ) : (
            <Ionicons name="water" size={26} color={palette.brand} />
          )
        }
        title={name}
        dateLine={log.date + (log.time ? ` · ${log.time}` : '')}
        tiles={[
          {
            icon: <Ionicons name="car-sport" size={16} color={palette.brand} />,
            label: t('maintenance.logView.vehicle'),
            value: vehicleName || '—',
          },
          {
            icon: (
              <MaterialCommunityIcons
                name="gauge"
                size={16}
                color={palette.brand}
              />
            ),
            label: t('maintenance.logView.odometer'),
            value: log.odometer != null ? formatKm(log.odometer, unit) : '—',
          },
        ]}
      />
      <View style={styles.card}>
        <Text style={styles.sectionTitle}>
          {isCharge
            ? t('maintenance.logView.chargingDetails')
            : t('maintenance.logView.fillupDetails')}
        </Text>
        {[
          ...(isCharge
            ? [
                ...(log.chargingType
                  ? [
                      {
                        key: 'ctype',
                        icon: (
                          <Ionicons
                            name="flash-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.fuelForm.chargingType'),
                        amount:
                          chargingTypeLabels[log.chargingType] ??
                          log.chargingType,
                      },
                    ]
                  : []),
                ...(log.chargingLocation
                  ? [
                      {
                        key: 'cloc',
                        icon: (
                          <Ionicons
                            name={
                              log.chargingLocation === 'home'
                                ? 'home-outline'
                                : 'business-outline'
                            }
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.fuelForm.chargingLocation'),
                        amount:
                          log.chargingLocation === 'home'
                            ? t('maintenance.logView.locationHome')
                            : t('maintenance.logView.locationPublic'),
                      },
                    ]
                  : []),
                ...(log.chargingKwh != null
                  ? [
                      {
                        key: 'kwh',
                        icon: (
                          <MaterialCommunityIcons
                            name="lightning-bolt"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.energy'),
                        amount: `${log.chargingKwh.toFixed(2)} kWh`,
                      },
                    ]
                  : []),
                ...(log.chargingSpeedKw != null
                  ? [
                      {
                        key: 'speed',
                        icon: (
                          <Ionicons
                            name="speedometer-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.speed'),
                        amount: `${log.chargingSpeedKw.toFixed(1)} kW`,
                      },
                    ]
                  : []),
                ...(log.chargingDurationMin != null
                  ? [
                      {
                        key: 'duration',
                        icon: (
                          <Ionicons
                            name="time-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.duration'),
                        amount: `${log.chargingDurationMin} min`,
                      },
                    ]
                  : []),
                ...(log.chargingCostPerKwh != null
                  ? [
                      {
                        key: 'cpkwh',
                        icon: (
                          <Ionicons
                            name="pricetag-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.costPerKwh'),
                        amount: formatMoney(log.chargingCostPerKwh),
                      },
                    ]
                  : []),
                ...(log.chargingStation
                  ? [
                      {
                        key: 'cstation',
                        icon: (
                          <Ionicons
                            name="location-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.chargingStation'),
                        amount: log.chargingStation,
                      },
                    ]
                  : []),
                ...(log.chargingNetwork
                  ? [
                      {
                        key: 'cnetwork',
                        icon: (
                          <Ionicons
                            name="git-network-outline"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.fuelForm.chargingNetwork'),
                        amount: log.chargingNetwork,
                      },
                    ]
                  : []),
                ...(log.batteryCapacityKwh != null
                  ? [
                      {
                        key: 'capacity',
                        icon: (
                          <MaterialCommunityIcons
                            name="battery"
                            size={15}
                            color={palette.brand}
                          />
                        ),
                        name: t('maintenance.logView.batteryCapacity'),
                        amount: `${log.batteryCapacityKwh.toFixed(1)} kWh`,
                      },
                    ]
                  : []),
              ]
            : []),
          {
            key: 'amount',
            icon: (
              <Ionicons name="beaker-outline" size={15} color={palette.brand} />
            ),
            name: isCharge
              ? t('maintenance.logView.charging')
              : t('maintenance.logView.amount'),
            amount: isCharge
              ? ''
              : `${log.liters.toFixed(2)} ${t('common.units.liter')}`,
          },
          ...(log.pricePerLiter != null && !isCharge
            ? [
                {
                  key: 'price',
                  icon: (
                    <Ionicons
                      name="pricetag-outline"
                      size={15}
                      color={palette.brand}
                    />
                  ),
                  name: t('maintenance.logView.pricePerLiter'),
                  amount: log.pricePerLiter.toFixed(3),
                },
              ]
            : []),
          ...(log.station
            ? [
                {
                  key: 'station',
                  icon: (
                    <Ionicons
                      name="business-outline"
                      size={15}
                      color={palette.brand}
                    />
                  ),
                  name: t('maintenance.logView.station'),
                  amount: log.station,
                },
              ]
            : []),
          ...(log.fullTank
            ? [
                {
                  key: 'tank',
                  icon: (
                    <Ionicons
                      name="checkmark-circle-outline"
                      size={15}
                      color={palette.brand}
                    />
                  ),
                  name: t('maintenance.logView.tank'),
                  amount: t('maintenance.logView.full'),
                },
              ]
            : []),
        ].map((row) => (
          <View key={row.key} style={styles.costRow}>
            <View style={styles.costIcon}>{row.icon}</View>
            <Text style={styles.costName} numberOfLines={1}>
              {row.name}
            </Text>
            <Text style={styles.costAmount}>{row.amount}</Text>
          </View>
        ))}
        <View style={styles.totalBlock}>
          <Text style={styles.totalLabel}>
            {t('maintenance.logView.totalCost')}
          </Text>
          <Text style={styles.totalValue}>{formatMoney(log.cost)}</Text>
        </View>
      </View>
      {log.notes ? (
        <NoteCard
          styles={styles}
          palette={palette}
          title={t('maintenance.logView.notes')}
          icon={<Feather name="align-left" size={15} color={palette.brand} />}
          text={log.notes}
        />
      ) : null}
    </View>
  );
}

function ExpenseLogDetails({
  expense,
  vehicleName,
  unit,
  locationName,
  driverName,
}: {
  expense: Expense;
  vehicleName: string;
  unit?: OdometerUnit;
  locationName: string | null;
  driverName: string | null;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const styles = useMemo(() => makeDetailStyles(palette), [palette]);
  const name = formatTypeName(expense.categories) || expense.category;
  return (
    <View style={styles.section}>
      <HeroCard
        styles={styles}
        palette={palette}
        icon={
          <Ionicons name="receipt-outline" size={26} color={palette.brand} />
        }
        title={name}
        dateLine={expense.date + (expense.time ? ` · ${expense.time}` : '')}
        tiles={[
          {
            icon: <Ionicons name="car-sport" size={16} color={palette.brand} />,
            label: t('maintenance.logView.vehicle'),
            value: vehicleName || '—',
          },
          {
            icon: (
              <MaterialCommunityIcons
                name="gauge"
                size={16}
                color={palette.brand}
              />
            ),
            label: t('maintenance.logView.odometer'),
            value:
              expense.odometer != null ? formatKm(expense.odometer, unit) : '—',
          },
        ]}
      />
      <CostSummary
        styles={styles}
        palette={palette}
        rows={expense.items.map((item) => ({
          key: item.category,
          icon: (
            <Ionicons name="pricetag-outline" size={15} color={palette.brand} />
          ),
          name: item.category,
          amount: formatMoney(item.amount),
        }))}
        discount={expense.discount}
        totalLabel={t('maintenance.logView.totalCost')}
        total={formatMoney(expense.amount)}
      />
      {expense.title ||
      locationName ||
      driverName ||
      expense.paymentMethod ||
      expense.description ? (
        <View style={styles.card}>
          <Text style={styles.sectionTitle}>
            {t('maintenance.logView.details')}
          </Text>
          {expense.title ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons name="text-outline" size={15} color={palette.brand} />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.title')}
              </Text>
              <Text style={styles.costAmount}>{expense.title}</Text>
            </View>
          ) : null}
          {locationName ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="location-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.location')}
              </Text>
              <Text style={styles.costAmount}>{locationName}</Text>
            </View>
          ) : null}
          {driverName ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="person-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.driver')}
              </Text>
              <Text style={styles.costAmount}>{driverName}</Text>
            </View>
          ) : null}
          {expense.paymentMethod ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons name="card-outline" size={15} color={palette.brand} />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.payment')}
              </Text>
              <Text style={styles.costAmount}>{expense.paymentMethod}</Text>
            </View>
          ) : null}
          {expense.description ? (
            <View style={styles.costRow}>
              <View style={styles.costIcon}>
                <Ionicons
                  name="document-text-outline"
                  size={15}
                  color={palette.brand}
                />
              </View>
              <Text style={styles.costName} numberOfLines={1}>
                {t('maintenance.logView.description')}
              </Text>
              <Text style={styles.costAmount}>{expense.description}</Text>
            </View>
          ) : null}
        </View>
      ) : null}
      {expense.notes ? (
        <NoteCard
          styles={styles}
          palette={palette}
          title={t('maintenance.logView.notes')}
          icon={<Feather name="align-left" size={15} color={palette.brand} />}
          text={expense.notes}
        />
      ) : null}
    </View>
  );
}

export function ChecklistLogDetails({
  run,
  vehicleName,
  onToggle,
  saving = false,
}: {
  run: ChecklistRun;
  vehicleName: string;
  onToggle?: (itemId: number, checked: boolean) => void;
  saving?: boolean;
}) {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const styles = useMemo(() => makeDetailStyles(palette), [palette]);
  const done = run.items.filter((i) => i.checked).length;
  return (
    <View style={styles.section}>
      <HeroCard
        styles={styles}
        palette={palette}
        icon={
          <Ionicons name="checkbox-outline" size={26} color={palette.brand} />
        }
        title={run.templateName ?? t('maintenance.timeline.checklist')}
        dateLine={run.date + (run.time ? ` · ${run.time}` : '')}
        tiles={[
          {
            icon: <Ionicons name="car-sport" size={16} color={palette.brand} />,
            label: t('maintenance.logView.vehicle'),
            value: vehicleName || '—',
          },
          {
            icon: (
              <Feather name="check-square" size={16} color={palette.brand} />
            ),
            label: t('maintenance.logView.progress'),
            value: `${done}/${run.items.length}`,
          },
        ]}
      />
      <View style={styles.card}>
        <Text style={styles.sectionTitle}>
          {t('maintenance.logView.items')}
        </Text>
        {run.items.map((item) => (
          <Pressable
            key={item.id}
            style={[styles.costRow, { minHeight: 48 }]}
            accessibilityRole="checkbox"
            accessibilityLabel={item.label}
            accessibilityState={{
              checked: item.checked,
              disabled: !onToggle || saving,
            }}
            disabled={!onToggle || saving}
            onPress={() => onToggle?.(item.id, !item.checked)}
          >
            <View style={styles.costIcon}>
              <Ionicons
                name={item.checked ? 'checkmark-circle' : 'ellipse-outline'}
                size={15}
                color={palette.brand}
              />
            </View>
            <Text style={styles.costName} numberOfLines={2}>
              {item.label}
            </Text>
          </Pressable>
        ))}
      </View>
      {run.notes ? (
        <NoteCard
          styles={styles}
          palette={palette}
          title={t('maintenance.logView.notes')}
          icon={<Feather name="align-left" size={15} color={palette.brand} />}
          text={run.notes}
        />
      ) : null}
    </View>
  );
}

export default function LogViewScreen() {
  const router = useRouter();
  const db = useSQLiteContext();
  const { palette } = useAppTheme();
  const { t, isRTL } = useAppTranslation();
  const params = useLocalSearchParams<{ kind?: string; id?: string }>();
  const kind = params.kind as Kind | undefined;
  const id = params.id ? Number(params.id) : NaN;

  const [loading, setLoading] = useState(true);
  const [notFound, setNotFound] = useState(false);
  const [vehicleName, setVehicleName] = useState('');
  const [unit, setUnit] = useState<OdometerUnit | undefined>(undefined);
  const [extra, setExtra] = useState<ExtraActivity | null>(null);
  const [extraPlaces, setExtraPlaces] = useState<
    { id: number; name: string }[]
  >([]);
  const [fuel, setFuel] = useState<FuelLog | null>(null);
  const [expense, setExpense] = useState<Expense | null>(null);
  const [service, setService] = useState<MaintenanceRecord | null>(null);
  const [checklist, setChecklist] = useState<ChecklistRun | null>(null);
  const { can } = useSession();
  const checklistWrite = useRef(false);
  const [savingChecklist, setSavingChecklist] = useState(false);
  async function toggleChecklistItem(itemId: number, checked: boolean) {
    if (
      !can('edit') ||
      checklistWrite.current ||
      !checklist?.items.some((item) => item.id === itemId)
    )
      return;
    checklistWrite.current = true;
    setSavingChecklist(true);
    try {
      await setChecklistRunItemChecked(db, itemId, checked);
      setChecklist((current) =>
        current
          ? {
              ...current,
              items: current.items.map((item) =>
                item.id === itemId ? { ...item, checked } : item,
              ),
            }
          : current,
      );
    } catch {
      Alert.alert(t('common.listSelect.saveFailed'));
    } finally {
      checklistWrite.current = false;
      setSavingChecklist(false);
    }
  }

  const [locationName, setLocationName] = useState<string | null>(null);
  const [driverName, setDriverName] = useState<string | null>(null);

  // Reload on focus so returning from the edit form shows the saved changes
  // instead of the record as it was when the screen first opened.
  useFocusEffect(
    useCallback(() => {
      let active = true;
      async function load() {
        setLoading(true);
        setNotFound(false);
        setFuel(null);
        setExpense(null);
        setService(null);
        setChecklist(null);
        setExtra(null);
        setLocationName(null);
        setDriverName(null);

        if (kind == null || !Number.isFinite(id)) {
          setNotFound(true);
          setLoading(false);
          return;
        }
        const [places, drivers] = await Promise.all([
          getListItems(db, 'place'),
          getListItems(db, 'driver'),
        ]);
        if (!active) return;

        if (kind === 'fuel') {
          const log = await getFuelLogById(db, id);
          if (!active) return;
          if (!log) {
            setNotFound(true);
          } else {
            setFuel(log);
            const vehicle = await getVehicleById(db, log.vehicleId);
            if (!active) return;
            if (vehicle) {
              setVehicleName(displayName(vehicle));
              setUnit(vehicle.odometerUnit);
            }
          }
        } else if (kind === 'expense') {
          const record = await getExpenseById(db, id);
          if (!active) return;
          if (!record) {
            setNotFound(true);
          } else {
            setExpense(record);
            const vehicle = await getVehicleById(db, record.vehicleId);
            if (!active) return;
            if (vehicle) {
              setVehicleName(displayName(vehicle));
              setUnit(vehicle.odometerUnit);
            }
            if (record.locationId != null) {
              setLocationName(
                places.find((p) => p.id === record.locationId)?.name ?? null,
              );
            }
            if (record.driverId != null) {
              setDriverName(
                drivers.find((d) => d.id === record.driverId)?.name ?? null,
              );
            }
          }
        } else if (kind === 'service') {
          const record = await getMaintenanceById(db, id);
          if (!active) return;
          if (!record) {
            setNotFound(true);
          } else {
            setService(record);
            const vehicle = await getVehicleById(db, record.vehicleId);
            if (!active) return;
            if (vehicle) {
              setVehicleName(displayName(vehicle));
              setUnit(vehicle.odometerUnit);
            }
            if (record.locationId != null) {
              setLocationName(
                places.find((p) => p.id === record.locationId)?.name ?? null,
              );
            }
            if (record.driverId != null) {
              setDriverName(
                drivers.find((d) => d.id === record.driverId)?.name ?? null,
              );
            }
          }
        } else if (kind === 'checklist') {
          const run = await getChecklistRunById(db, id);
          if (!active) return;
          if (!run) {
            setNotFound(true);
          } else {
            setChecklist(run);
            const vehicle = await getVehicleById(db, run.vehicleId);
            if (!active) return;
            if (vehicle) {
              setVehicleName(displayName(vehicle));
              setUnit(vehicle.odometerUnit);
            }
          }
        }
        if (
          kind === 'reminder' ||
          kind === 'reading' ||
          kind === 'route' ||
          kind === 'income'
        ) {
          const item: ExtraActivity | null =
            kind === 'reminder'
              ? await getReminderById(db, id).then((reminder) =>
                  reminder ? { kind: 'reminder', reminder } : null,
                )
              : kind === 'reading'
                ? await getReadingById(db, id).then((reading) =>
                    reading ? { kind: 'reading', reading } : null,
                  )
                : kind === 'route'
                  ? await getRouteById(db, id).then((route) =>
                      route ? { kind: 'route', route } : null,
                    )
                  : await getIncomeById(db, id).then((income) =>
                      income ? { kind: 'income', income } : null,
                    );
          if (!active) return;
          if (!item) setNotFound(true);
          else {
            setExtra(item);
            setExtraPlaces(places);
            const record = activityRecord(item);
            const vehicle = await getVehicleById(db, record.vehicleId);
            if (!active) return;
            if (vehicle) {
              setVehicleName(displayName(vehicle));
              setUnit(vehicle.odometerUnit);
            }
            if ('driverId' in record && record.driverId != null)
              setDriverName(
                drivers.find((driver) => driver.id === record.driverId)?.name ??
                  null,
              );
          }
        } else if (!['fuel', 'expense', 'service', 'checklist'].includes(kind))
          setNotFound(true);
        setLoading(false);
      }
      load();
      return () => {
        active = false;
      };
    }, [db, kind, id]),
  );

  function openEdit() {
    if (kind === 'fuel' && fuel) {
      router.push({
        pathname: '/fuel-log-form',
        params: { id: String(fuel.id) },
      });
    } else if (kind === 'expense' && expense) {
      router.push({
        pathname: '/expense-form',
        params: { id: String(expense.id) },
      });
    } else if (kind === 'service' && service) {
      router.push({
        pathname: '/maintenance-form',
        params: { id: String(service.id) },
      });
    } else if (extra) {
      router.push(activityEditRoute(extra));
    } else if (kind === 'checklist' && checklist) {
      router.push({
        pathname: '/checklist-run',
        params: { runId: String(checklist.id) },
      });
    }
  }

  const title = extra
    ? extra.kind === 'reminder'
      ? extra.reminder.title
      : extra.kind === 'income'
        ? extra.income.source
        : t(`maintenance.recordTypes.${extra.kind}`)
    : kind === 'fuel'
      ? (fuel?.fuelType ?? fuel?.station ?? t('maintenance.timeline.fuelStop'))
      : kind === 'expense'
        ? formatTypeName(expense?.categories ?? []) || expense?.category
        : kind === 'service'
          ? formatTypeName(service?.serviceTypes ?? []) || service?.serviceType
          : (checklist?.templateName ?? t('maintenance.timeline.checklist'));

  const attachments = extra
    ? parseAttachments(activityRecord(extra).attachments)
    : kind === 'expense'
      ? parseAttachments(expense?.attachments ?? null)
      : kind === 'service'
        ? parseAttachments(service?.attachments ?? null)
        : kind === 'fuel'
          ? parseAttachments(fuel?.attachments)
          : parseAttachments(checklist?.attachments);

  return (
    <SafeAreaView edges={['top', 'bottom']} className="flex-1 bg-background">
      <View className="flex-row items-center justify-between px-4 pb-2 pt-4">
        {kind === 'service' ? (
          <>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.back')}
              onPress={() => router.back()}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons
                name={isRTL ? 'chevron-forward' : 'chevron-back'}
                size={22}
                color={palette.foreground}
              />
            </Pressable>
            <Text className="font-sans-bold text-xl text-foreground">
              {t('maintenance.logView.service')}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('maintenance.logView.editService')}
              onPress={openEdit}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Feather name="edit-2" size={18} color={palette.brand} />
            </Pressable>
          </>
        ) : (
          <>
            <Text
              className="font-sans-bold text-xl text-foreground"
              numberOfLines={1}
            >
              {loading ? t('maintenance.logView.record') : title}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={t('common.close')}
              onPress={() => router.back()}
              className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
            >
              <Ionicons name="close" size={22} color={palette.foreground} />
            </Pressable>
          </>
        )}
      </View>

      {loading ? (
        <View className="flex-1 items-center justify-center">
          <ActivityIndicator color={palette.brand} size="large" />
        </View>
      ) : notFound ? (
        <View className="flex-1 items-center justify-center gap-2 px-8">
          <Text className="font-sans-semibold text-lg text-foreground">
            {t('maintenance.logView.notFound')}
          </Text>
          <Text className="text-center font-sans text-sm text-foreground-muted">
            {t('maintenance.logView.notFoundHint')}
          </Text>
        </View>
      ) : (
        <ScrollView
          contentContainerStyle={{ padding: 16, paddingBottom: 32, gap: 12 }}
        >
          {extra ? (
            <View className="gap-3 rounded-2xl border border-border bg-card p-4">
              <Text className="font-sans-semibold text-lg text-foreground">
                {t(`maintenance.recordTypes.${extra.kind}`)}
              </Text>
              <Text className="font-sans text-sm text-foreground-muted">
                {vehicleName}
              </Text>
              <Text className="font-mono text-xs text-foreground-muted">
                {activityDateTime(extra)}
              </Text>
              <ExtraActivityDetails
                item={extra}
                unit={unit}
                places={extraPlaces}
                driverName={driverName}
              />
            </View>
          ) : fuel ? (
            <FuelLogDetails log={fuel} vehicleName={vehicleName} unit={unit} />
          ) : expense ? (
            <ExpenseLogDetails
              expense={expense}
              vehicleName={vehicleName}
              unit={unit}
              locationName={locationName}
              driverName={driverName}
            />
          ) : checklist ? (
            <ChecklistLogDetails
              run={checklist}
              vehicleName={vehicleName}
              onToggle={
                can('edit')
                  ? (itemId, checked) =>
                      void toggleChecklistItem(itemId, checked)
                  : undefined
              }
              saving={savingChecklist}
            />
          ) : service ? (
            <ServiceLogDetails
              service={service}
              vehicleName={vehicleName}
              unit={unit}
              locationName={locationName}
              driverName={driverName}
            />
          ) : null}

          {attachments.length > 0 ? (
            <View className="gap-2 rounded-2xl border border-border bg-card p-4">
              <AttachmentField
                value={attachments}
                readOnly
                label={t('maintenance.logView.attachments', {
                  count: attachments.length,
                })}
              />
            </View>
          ) : null}

          {kind !== 'service' ? (
            <Pressable
              accessibilityRole="button"
              onPress={openEdit}
              className="flex-row items-center justify-center gap-2 rounded-2xl bg-brand py-4 active:opacity-90"
            >
              <Ionicons
                name="create-outline"
                size={18}
                color={palette.onBrand}
              />
              <Text className="font-sans-semibold text-base text-on-brand">
                {t('maintenance.logView.edit')}
              </Text>
            </Pressable>
          ) : null}
        </ScrollView>
      )}
    </SafeAreaView>
  );
}
