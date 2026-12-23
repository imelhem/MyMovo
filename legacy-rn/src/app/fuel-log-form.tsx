import { LogNotFoundError } from '@/db/logTransaction';
import { readWithTimeout } from '@/utils/read-timeout';
import {
  useLogSubmission,
  LogPermissionDenied,
} from '@/hooks/useLogSubmission';
import { useInactiveVehicleGuard } from '@/hooks/useInactiveVehicleGuard';
import { useLogValidation } from '@/hooks/useLogValidation';
import { createLogAndCompleteReminder } from '@/db/reminderLogging';
import {
  AttachmentField,
  parseAttachments,
} from '@/components/attachment-field';
import Ionicons from '@expo/vector-icons/Ionicons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSQLiteContext } from 'expo-sqlite';
import { useEffect, useRef, useState } from 'react';
import { VehicleDropdown } from '@/components/vehicle-dropdown';
import {
  Alert,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  ScrollView,
  Switch,
  Text,
  View,
} from 'react-native';

import { DateField } from '@/components/date-field';
import { FormField } from '@/components/form-field';
import { ListSelectField } from '@/components/list-select-field';
import { TimeField } from '@/components/time-field';
import { useAppTheme, useSettingsSnapshot } from '@/context/settings';
import {
  createFuelLog,
  getFuelLogById,
  getFuelLogNeighbors,
  getLatestFuelLog,
  updateFuelLog,
  type ChargingLocation,
  type ChargingType,
} from '@/db/fuelLogs';
import { getListItems, type ListItem } from '@/db/lists';
import { getReminderById } from '@/db/reminders';
import type { OdometerUnit } from '@/db/settings';
import {
  currencySymbolFor,
  getLastVehicleId,
  getSettingsSnapshot,
  setLastVehicleId,
} from '@/db/settings';
import {
  getLatestOdometerReading,
  getPrimaryVehicle,
  getVehicleById,
  getVehicles,
  HYBRID_FUEL_OPTIONS,
  hybridBaseFuel,
  type Vehicle,
} from '@/db/vehicles';
import { useAppTranslation } from '@/i18n/useAppTranslation';
import { isValidISODate, isValidTime, nowTime, todayISO } from '@/utils/date';
import {
  convertLiters,
  convertPricePerFillUnit,
  fillUnitSuffix,
  formatFillAmount,
  formatKm,
  fuelTypeLabel,
  odometerUnitSuffix,
  toBaseLiters,
  toPricePerBaseLiter,
} from '@/utils/format';

type FieldErrors = {
  save?: string;
  date?: string;
  time?: string;
  odometer?: string;
  liters?: string;
  price?: string;
  cost?: string;
  chargingKwh?: string;
  chargingSpeedKw?: string;
  chargingDurationMin?: string;
  chargingCostPerKwh?: string;
  batteryCapacity?: string;
};

type SyncedField = 'liters' | 'price' | 'cost';

/**
 * Which of the two calculated values is currently auto-filled. The volume is
 * only derived when the user types the total and a price per unit is known.
 */
type DerivedField = 'cost' | 'amount';

type ChargeField = 'kwh' | 'speed' | 'duration' | 'costPerKwh';

function parseNum(text: string): number | null {
  const trimmed = text.trim();
  if (trimmed === '') {
    return null;
  }
  const n = Number(trimmed);
  return Number.isFinite(n) ? n : null;
}

function fmt2(n: number): string {
  return n.toFixed(2);
}

function fmt1(n: number): string {
  return n.toFixed(1);
}

/** Price per unit is money with three decimals (7.245), not two. */
function fmt3(n: number): string {
  return n.toFixed(3);
}

function formatTimer(totalSeconds: number): string {
  const safe = Math.max(0, Math.floor(totalSeconds));
  const hours = Math.floor(safe / 3600);
  const minutes = Math.floor((safe % 3600) / 60);
  const seconds = safe % 60;
  const mm = String(minutes).padStart(2, '0');
  const ss = String(seconds).padStart(2, '0');
  return hours > 0 ? `${hours}:${mm}:${ss}` : `${mm}:${ss}`;
}

export default function FuelLogFormScreen() {
  const { palette } = useAppTheme();
  const { t } = useAppTranslation();
  const db = useSQLiteContext();
  const { validateLog, validationDialog } = useLogValidation();
  const settings = useSettingsSnapshot();
  const router = useRouter();
  const params = useLocalSearchParams<{
    id?: string;
    vehicleId?: string;
    reminderId?: string;
  }>();
  const editingId = params.id ? Number(params.id) : null;

  const [vehicleId, setVehicleId] = useState<number | null>(null);
  const { ensureVehicleActive, inactiveVehicleDialog } =
    useInactiveVehicleGuard(vehicleId, !editingId);
  const [vehicleFuelType, setVehicleFuelType] = useState<string | null>(null);
  const [odometerUnit, setOdometerUnit] = useState<OdometerUnit | undefined>(
    undefined,
  );
  const [isPlugin, setIsPlugin] = useState(false);
  const [chargeMode, setChargeMode] = useState(false);
  const [date, setDate] = useState(todayISO());
  const [time, setTime] = useState(nowTime());
  const [odometer, setOdometer] = useState('');
  const [fuelType, setFuelType] = useState('');
  const [liters, setLiters] = useState('');
  const [pricePerUnit, setPricePerUnit] = useState('');
  const [station, setStation] = useState('');
  const [isFullTank, setIsFullTank] = useState(false);
  const [lastOdometer, setLastOdometer] = useState<number | null>(null);
  const [lastDate, setLastDate] = useState<string | null>(null);
  const [totalCost, setTotalCost] = useState('');
  const [derived, setDerived] = useState<DerivedField>('cost');
  const [errors, setErrors] = useState<FieldErrors>({});
  const { saving, allowed, begin, end, commit, isCurrent } = useLogSubmission(
    editingId != null,
  );
  const [attachmentBusy, setAttachmentBusy] = useState(false);
  const [attachments, setAttachments] = useState<string[]>([]);
  const vehicleRequest = useRef(0);
  const [vehicleLoading, setVehicleLoading] = useState(false);
  // Charging-specific state
  const [chargingKwh, setChargingKwh] = useState('');
  const [chargingSpeedKw, setChargingSpeedKw] = useState('');
  const [chargingDurationMin, setChargingDurationMin] = useState('');
  const [chargingType, setChargingType] = useState<ChargingType | ''>('');
  const [chargingStation, setChargingStation] = useState('');
  const [chargingNetwork, setChargingNetwork] = useState('');
  const [stationItems, setStationItems] = useState<ListItem[]>([]);
  const [networkItems, setNetworkItems] = useState<ListItem[]>([]);
  const [chargingCostPerKwh, setChargingCostPerKwh] = useState('');
  const [reminderId, setReminderId] = useState<number | null>(null);
  const [chargingLocation, setChargingLocation] = useState<
    ChargingLocation | ''
  >('');
  const [batteryCapacity, setBatteryCapacity] = useState('');
  const [autoChargeField, setAutoChargeField] = useState<ChargeField | null>(
    null,
  );
  const [costAuto, setCostAuto] = useState(true);
  const [lastLogOdometer, setLastLogOdometer] = useState<number | null>(null);
  const [timerRunning, setTimerRunning] = useState(false);
  const [timerStartedAt, setTimerStartedAt] = useState<number | null>(null);
  const [timerElapsed, setTimerElapsed] = useState(0);
  const [vehicles, setVehicles] = useState<Vehicle[]>([]);

  const plugIn = (vehicleFuelType?.startsWith('Hybrid') ?? false) && isPlugin;
  const electric = vehicleFuelType === 'Electric';
  const baseFuel = hybridBaseFuel(vehicleFuelType);
  const charge = electric || (plugIn && chargeMode);

  useEffect(() => {
    let active = true;
    async function load() {
      const list = await getVehicles(db);
      if (!active) return;
      setVehicles(list);
      let vehicle: Vehicle | null = null;
      if (params.vehicleId != null) {
        vehicle = list.find((v) => v.id === Number(params.vehicleId)) ?? null;
        if (!vehicle) {
          vehicle = await getVehicleById(db, Number(params.vehicleId));
        }
      }
      if (!vehicle) {
        const lastId = await getLastVehicleId(db);
        if (lastId != null) {
          vehicle = list.find((v) => v.id === lastId) ?? null;
          if (!vehicle) {
            vehicle = await getVehicleById(db, lastId);
          }
        }
      }
      if (!vehicle) {
        vehicle = list[0] ?? (await getPrimaryVehicle(db));
      }
      const existingLog = editingId
        ? await getFuelLogById(db, editingId)
        : null;
      if (existingLog) {
        vehicle = list.find((v) => v.id === existingLog.vehicleId) ?? null;
      }
      if (!active) return;
      if (vehicle) {
        void setLastVehicleId(db, vehicle.id);
      }
      await applyVehicle(vehicle);
      if (!active) return;
      if (!editingId && params.reminderId) {
        const reminder = await getReminderById(db, Number(params.reminderId));
        if (!active || !reminder) return;
        const reminderVehicle = list.find(
          (entry) => entry.id === reminder.vehicleId,
        );
        if (!reminderVehicle) return;
        await applyVehicle(reminderVehicle);
        if (!active) return;
        setReminderId(reminder.id);
        setAttachments(parseAttachments(reminder.attachments));
        if (reminder.dueOdometer != null)
          setOdometer((current) =>
            String(Math.max(Number(current) || 0, reminder.dueOdometer ?? 0)),
          );
      }
      const [places, networks] = await Promise.all([
        getListItems(db, 'place'),
        getListItems(db, 'charging_network'),
      ]);
      if (!active) return;
      setStationItems(places);
      setNetworkItems(networks);

      if (editingId) {
        const log = existingLog;
        if (!active || !log) return;
        setAttachments(parseAttachments(log.attachments));
        setDate(log.date);
        setTime(log.time ?? '');
        setOdometer(log.odometer != null ? String(log.odometer) : '');
        setFuelType(log.fuelType ?? vehicle?.fuelType ?? '');
        // Rows are stored in base litres and $/litre, but these fields are in
        // the user's fill unit. Convert on load, otherwise the next save
        // re-converts already-converted values. Full precision, not fmt2/fmt3:
        // m3 needs 5dp and imperial gallons 3dp for the round-trip to be
        // lossless, and any fixed 2dp truncates them on every edit.
        setLiters(formatFillAmount(convertLiters(log.liters)));
        setPricePerUnit(
          log.pricePerLiter != null
            ? formatFillAmount(convertPricePerFillUnit(log.pricePerLiter))
            : '',
        );
        setTotalCost(log.cost.toFixed(2));
        setStation(log.station ?? '');
        setIsFullTank(log.fullTank);
        setChargeMode(log.fuelType === 'Electric');
        // Load charging-specific fields
        setChargingKwh(log.chargingKwh != null ? String(log.chargingKwh) : '');
        setChargingSpeedKw(
          log.chargingSpeedKw != null ? String(log.chargingSpeedKw) : '',
        );
        setChargingDurationMin(
          log.chargingDurationMin != null
            ? String(log.chargingDurationMin)
            : '',
        );
        setChargingType(log.chargingType ?? '');
        setChargingStation(log.chargingStation ?? '');
        setChargingCostPerKwh(
          log.chargingCostPerKwh != null ? String(log.chargingCostPerKwh) : '',
        );
        setChargingLocation(log.chargingLocation ?? '');
        setChargingNetwork(log.chargingNetwork ?? '');
        setBatteryCapacity(
          log.batteryCapacityKwh != null ? String(log.batteryCapacityKwh) : '',
        );
        setAutoChargeField(null);
        setCostAuto(false);
        setTimerElapsed((log.chargingDurationMin ?? 0) * 60);
      }
    }
    load();

    return () => {
      active = false;
      vehicleRequest.current += 1;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [db, editingId, params.vehicleId, params.reminderId]);

  async function applyVehicle(selectedVehicle: Vehicle | null) {
    setVehicleId(selectedVehicle?.id ?? null);
    setVehicleFuelType(selectedVehicle?.fuelType ?? null);
    setOdometerUnit(selectedVehicle?.odometerUnit);
    const plugin =
      (selectedVehicle?.fuelType?.startsWith('Hybrid') ?? false) &&
      selectedVehicle?.isPluginHybrid === true;
    setIsPlugin(plugin);
    setChargeMode(false);
    setFuelType(
      selectedVehicle?.fuelType?.startsWith('Hybrid')
        ? hybridBaseFuel(selectedVehicle.fuelType)
        : (selectedVehicle?.fuelType ?? ''),
    );
    setLastOdometer(null);
    setLastDate(null);
    setLastLogOdometer(null);
    if (!selectedVehicle) return;
    const request = ++vehicleRequest.current;
    setVehicleLoading(true);
    try {
      const [latest, reading] = await Promise.all([
        getLatestFuelLog(db, selectedVehicle.id, editingId ?? undefined),
        getLatestOdometerReading(
          db,
          selectedVehicle.id,
          editingId != null ? { table: 'fuel_logs', id: editingId } : undefined,
        ),
      ]);
      if (request !== vehicleRequest.current) return;
      setLastOdometer(reading);
      setLastDate(latest?.date ?? null);
      setLastLogOdometer(latest?.odometer ?? null);
      if (!editingId) {
        setOdometer(reading != null ? String(reading + 1) : '');
        setPricePerUnit(
          latest?.pricePerLiter != null
            ? fmt3(convertPricePerFillUnit(latest.pricePerLiter))
            : '',
        );
      }
    } finally {
      if (request === vehicleRequest.current) setVehicleLoading(false);
    }
  }

  function selectVehicle(id: number, returnedVehicle?: Vehicle) {
    if (returnedVehicle)
      setVehicles((current) => [
        ...current.filter((vehicle) => vehicle.id !== id),
        returnedVehicle,
      ]);
    const selectedVehicle =
      returnedVehicle ?? vehicles.find((v) => v.id === id);
    if (!selectedVehicle || (id === vehicleId && !returnedVehicle)) return;
    setErrors({});
    if (id !== vehicleId) setReminderId(null);
    setTimerRunning(false);
    setTimerStartedAt(null);
    setTimerElapsed(0);
    if (!returnedVehicle) {
      setLiters('');
      setTotalCost('');
      setChargingKwh('');
      setChargingSpeedKw('');
      setChargingDurationMin('');
      setChargingCostPerKwh('');
      setAutoChargeField(null);
      setCostAuto(false);
    }
    void applyVehicle(selectedVehicle);
    void setLastVehicleId(db, id);
  }

  function applyChange(field: SyncedField, text: string) {
    // The field the user is *not* editing is the one that gets recalculated:
    // typing the total derives the amount from the known price per unit, while
    // typing the price or the amount derives the total.
    const derivedField: DerivedField = field === 'cost' ? 'amount' : 'cost';
    const trio: Record<SyncedField, string> = {
      liters,
      price: pricePerUnit,
      cost: totalCost,
      [field]: text,
    };
    const l = parseNum(trio.liters);
    const p = parseNum(trio.price);
    const c = parseNum(trio.cost);
    const next: Record<SyncedField, string> = { ...trio };
    if (derivedField === 'cost' && l != null && l > 0 && p != null && p > 0) {
      next.cost = fmt2(l * p);
    } else if (
      derivedField === 'amount' &&
      c != null &&
      c > 0 &&
      p != null &&
      p > 0
    ) {
      next.liters = fmt2(c / p);
    }
    if (derivedField !== derived) {
      setDerived(derivedField);
    }
    setLiters(next.liters);
    setPricePerUnit(next.price);
    setTotalCost(next.cost);
  }

  const kwhValue = parseNum(chargingKwh);
  const odometerValue = parseNum(odometer);
  const chargeDistance =
    odometerValue != null && lastLogOdometer != null
      ? odometerValue - lastLogOdometer
      : null;
  const efficiencyPreview =
    chargeDistance != null &&
    chargeDistance > 0 &&
    kwhValue != null &&
    kwhValue > 0
      ? chargeDistance / kwhValue
      : null;
  const efficiencyUnit =
    odometerUnit === 'mi'
      ? 'mi/kWh'
      : odometerUnit === 'hours'
        ? 'h/kWh'
        : 'km/kWh';
  const liveAvgKw =
    kwhValue != null && kwhValue > 0 && timerElapsed > 30
      ? kwhValue / (timerElapsed / 3600)
      : null;

  useEffect(() => {
    if (!timerRunning || timerStartedAt == null) {
      return;
    }
    const id = setInterval(() => {
      setTimerElapsed(Math.floor((Date.now() - timerStartedAt) / 1000));
    }, 1000);
    return () => clearInterval(id);
  }, [timerRunning, timerStartedAt]);

  function startTimer() {
    if (!timerRunning) {
      if (time.trim() === '') {
        setTime(nowTime());
      }
      setTimerStartedAt(Date.now());
      setTimerElapsed(0);
      setTimerRunning(true);
    }
  }

  function stopTimer() {
    const seconds =
      timerStartedAt != null
        ? Math.floor((Date.now() - timerStartedAt) / 1000)
        : timerElapsed;
    setTimerRunning(false);
    setTimerStartedAt(null);
    setTimerElapsed(Math.max(0, seconds));
    const minutes = Math.max(1, Math.round(seconds / 60));
    setChargingDurationMin(String(minutes));
    setAutoChargeField(null);
  }

  function resetTimer() {
    setTimerRunning(false);
    setTimerStartedAt(null);
    setTimerElapsed(0);
    setAutoChargeField(null);
  }

  function applyChargeCost(text: string) {
    setTotalCost(text);
    setCostAuto(false);
  }

  /**
   * Keeps energy (kWh), power (kW) and duration (min) consistent: any two
   * determine the third through kWh = kW × min / 60. `autoChargeField` remembers
   * which value the app filled so a later correction only refreshes that one.
   */
  function applyChargeChange(field: ChargeField, text: string) {
    const next = {
      kwh: field === 'kwh' ? text : chargingKwh,
      speed: field === 'speed' ? text : chargingSpeedKw,
      duration: field === 'duration' ? text : chargingDurationMin,
      costPerKwh: field === 'costPerKwh' ? text : chargingCostPerKwh,
    };
    let auto = autoChargeField;
    const k = parseNum(next.kwh);
    const w = parseNum(next.speed);
    const d = parseNum(next.duration);
    const kOk = k != null && k > 0;
    const wOk = w != null && w > 0;
    const dOk = d != null && d > 0;

    if (kOk && wOk && dOk) {
      if (auto === 'kwh') {
        next.kwh = fmt2((w * d) / 60);
      } else if (auto === 'speed') {
        next.speed = fmt1((k * 60) / d);
      } else if (auto === 'duration') {
        next.duration = String(Math.max(1, Math.round((k * 60) / w)));
      }
    } else if (kOk && wOk) {
      next.duration = String(Math.max(1, Math.round((k * 60) / w)));
      auto = 'duration';
    } else if (kOk && dOk) {
      next.speed = fmt1((k * 60) / d);
      auto = 'speed';
    } else if (wOk && dOk) {
      next.kwh = fmt2((w * d) / 60);
      auto = 'kwh';
    } else if (field === auto) {
      auto = null;
    }

    setChargingKwh(next.kwh);
    setChargingSpeedKw(next.speed);
    setChargingDurationMin(next.duration);
    setChargingCostPerKwh(next.costPerKwh);
    setAutoChargeField(auto);

    const rate = parseNum(next.costPerKwh);
    if (
      kOk &&
      rate != null &&
      rate > 0 &&
      (field === 'kwh' || field === 'costPerKwh' || costAuto)
    ) {
      setTotalCost(fmt2(k * rate));
      setCostAuto(true);
    }
  }

  async function handleSave() {
    if (vehicleLoading || attachmentBusy || !begin()) return;
    try {
      if (vehicleId == null) {
        Alert.alert(
          t('maintenance.noVehicle'),
          t('maintenance.createVehicleFirst'),
        );
        return;
      }
      if (!(await ensureVehicleActive())) return;

      const litersValue = parseNum(liters);
      const priceValue = parseNum(pricePerUnit);
      const costValue = parseNum(totalCost);

      const cleanDate = date.trim();
      const cleanTime = time.trim() === '' ? null : time.trim();
      const next: FieldErrors = {};
      if (!isValidISODate(date)) {
        next.date = t('common.validation.invalidDate');
      } else if (
        editingId == null &&
        lastDate != null &&
        cleanDate < lastDate
      ) {
        next.date = t('maintenance.fuelForm.dateBeforeLast', {
          date: lastDate,
        });
      }
      if (time.trim() !== '' && !isValidTime(time)) {
        next.time = t('common.validation.invalidTime');
      }

      const odometerValue = odometer.trim() === '' ? null : Number(odometer);
      if (odometerValue == null || Number.isNaN(odometerValue)) {
        next.odometer = t('maintenance.fuelForm.odometerRequired');
      } else if (
        editingId == null &&
        lastOdometer != null &&
        odometerValue <= lastOdometer
      ) {
        next.odometer = t('maintenance.fuelForm.odometerGreater', {
          value: formatKm(lastOdometer, odometerUnit),
        });
      }

      if (
        Object.keys(next).length === 0 &&
        editingId != null &&
        odometerValue != null
      ) {
        const neighbors = await readWithTimeout(
          getFuelLogNeighbors(db, vehicleId, cleanDate, cleanTime, editingId),
        );
        if (neighbors.clash) {
          next.date = neighbors.clash.time
            ? t('maintenance.fuelForm.clashDateTime', {
                date: neighbors.clash.date,
                time: neighbors.clash.time,
              })
            : t('maintenance.fuelForm.clashDate', {
                date: neighbors.clash.date,
              });
        } else {
          if (
            neighbors.prev?.odometer != null &&
            odometerValue <= neighbors.prev.odometer
          ) {
            const prevValue = formatKm(neighbors.prev.odometer, odometerUnit);
            next.odometer = neighbors.prev.time
              ? t('maintenance.fuelForm.odoPrevTime', {
                  value: prevValue,
                  date: neighbors.prev.date,
                  time: neighbors.prev.time,
                })
              : t('maintenance.fuelForm.odoPrev', {
                  value: prevValue,
                  date: neighbors.prev.date,
                });
          }
          if (
            neighbors.next?.odometer != null &&
            odometerValue >= neighbors.next.odometer
          ) {
            const nextValue = formatKm(neighbors.next.odometer, odometerUnit);
            next.odometer = neighbors.next.time
              ? t('maintenance.fuelForm.odoNextTime', {
                  value: nextValue,
                  date: neighbors.next.date,
                  time: neighbors.next.time,
                })
              : t('maintenance.fuelForm.odoNext', {
                  value: nextValue,
                  date: neighbors.next.date,
                });
          }
        }
      }

      if (!charge) {
        if (priceValue == null || priceValue <= 0) {
          next.price = t('maintenance.fuelForm.priceRequired');
        }
        if (litersValue == null || litersValue <= 0) {
          next.liters = t('maintenance.fuelForm.amountLitersGreater');
        }
      }
      if (charge) {
        if (costValue == null || costValue <= 0) {
          next.cost = t('maintenance.fuelForm.chargingCostRequired');
        }
        if (chargingKwh.trim() === '' || parseFloat(chargingKwh) <= 0) {
          next.chargingKwh = t('maintenance.fuelForm.chargingKwhRequired');
        }
        if (
          chargingSpeedKw.trim() !== '' &&
          (isNaN(Number(chargingSpeedKw)) || Number(chargingSpeedKw) <= 0)
        ) {
          next.chargingSpeedKw = t('maintenance.fuelForm.chargingSpeedInvalid');
        }
        if (
          chargingDurationMin.trim() !== '' &&
          (isNaN(Number(chargingDurationMin)) ||
            Number(chargingDurationMin) <= 0)
        ) {
          next.chargingDurationMin = t(
            'maintenance.fuelForm.chargingDurationInvalid',
          );
        }
        if (
          chargingCostPerKwh.trim() !== '' &&
          (isNaN(Number(chargingCostPerKwh)) || Number(chargingCostPerKwh) <= 0)
        ) {
          next.chargingCostPerKwh = t(
            'maintenance.fuelForm.chargingCostPerKwhInvalid',
          );
        }
        if (
          batteryCapacity.trim() !== '' &&
          (isNaN(Number(batteryCapacity)) || Number(batteryCapacity) <= 0)
        ) {
          next.batteryCapacity = t(
            'maintenance.fuelForm.batteryCapacityInvalid',
          );
        }
      }

      setErrors(next);
      if (Object.keys(next).length > 0) {
        return;
      }

      let litersFinal: number | null =
        litersValue != null ? toBaseLiters(litersValue) : null;
      let priceFinal: number | null =
        priceValue != null ? toPricePerBaseLiter(priceValue) : null;
      let costFinal: number | null = costValue;
      if (derived === 'cost' && priceFinal != null && litersFinal != null) {
        costFinal = litersFinal * priceFinal;
      } else if (
        derived === 'amount' &&
        costFinal != null &&
        priceFinal != null &&
        priceFinal > 0
      ) {
        litersFinal = costFinal / priceFinal;
      }

      if (
        !(await validateLog({
          kind: 'fuel',
          vehicleId,
          id: editingId,
          date,
          time,
          category: charge ? 'Electric' : fuelType,
          amount: charge ? costValue : costFinal,
          quantity: charge ? Number(chargingKwh) : litersFinal,
          unitPrice: charge
            ? (costValue ?? 0) / Number(chargingKwh)
            : priceFinal,
          capacity:
            charge && batteryCapacity.trim() ? Number(batteryCapacity) : null,
          odometer: odometerValue,
        }))
      )
        return;

      await commit(db, async (tx) => {
        const input = {
          vehicleId,
          date: date.trim(),
          time: time.trim() === '' ? null : time.trim(),
          odometer: odometerValue,
          fuelType: charge
            ? 'Electric'
            : fuelType.trim() === ''
              ? null
              : fuelType.trim(),
          liters: charge ? 0 : (litersFinal ?? 0),
          cost: charge ? (costValue ?? 0) : (costFinal ?? 0),
          pricePerLiter: charge ? null : priceFinal,
          fullTank: charge ? false : isFullTank,
          station: station.trim() === '' ? null : station.trim(),
          notes: null,
          attachments: attachments.length ? JSON.stringify(attachments) : null,
          // Charging fields
          chargingKwh:
            charge && chargingKwh.trim() !== ''
              ? parseFloat(chargingKwh)
              : null,
          chargingSpeedKw:
            charge && chargingSpeedKw.trim() !== ''
              ? parseFloat(chargingSpeedKw)
              : null,
          chargingDurationMin:
            charge && chargingDurationMin.trim() !== ''
              ? parseInt(chargingDurationMin)
              : null,
          chargingType: charge && chargingType ? chargingType : null,
          chargingStation:
            charge && chargingStation.trim() !== ''
              ? chargingStation.trim()
              : null,
          chargingNetwork:
            charge && chargingNetwork.trim() !== ''
              ? chargingNetwork.trim()
              : null,
          chargingCostPerKwh:
            charge && chargingCostPerKwh.trim() !== ''
              ? parseFloat(chargingCostPerKwh)
              : null,
          chargingLocation: charge ? chargingLocation || null : null,
          batteryCapacityKwh:
            charge && batteryCapacity.trim() !== ''
              ? parseFloat(batteryCapacity)
              : null,
          // Repair metadata. `fillUnit` is a global setting, so the unit must be
          // captured per row or the repair multiplier is unknowable later.
          fillUnitAtWrite: charge ? null : getSettingsSnapshot().fillUnit,
          conversionVersion: 1,
          updatedAt: new Date().toISOString(),
        };
        if (editingId) {
          await updateFuelLog(tx, editingId, input);
        } else {
          await createLogAndCompleteReminder(
            tx,
            {
              reminderId,
              vehicleId,
              odometer: odometerValue,
              date: input.date,
            },
            (tx) => createFuelLog(tx, input),
          );
        }
      });
      if (isCurrent()) router.back();
    } catch (error) {
      setErrors((current) => ({
        ...current,
        save:
          error instanceof LogNotFoundError
            ? t('maintenance.logMissing')
            : reminderId != null
              ? t('maintenance.reminderLogSaveFailed')
              : t('maintenance.logSaveFailed'),
      }));
    } finally {
      end();
    }
  }

  if (!allowed) return <LogPermissionDenied />;

  return (
    <KeyboardAvoidingView
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      className="flex-1 bg-background"
    >
      {inactiveVehicleDialog}
      {validationDialog}
      <View className="flex-row items-center justify-between gap-3 px-4 pb-2 pt-4">
        <View className="min-w-0 flex-1">
          <Text className="font-sans-bold text-xl text-foreground">
            {editingId
              ? t('maintenance.fuelForm.edit')
              : t('maintenance.fuelForm.new')}
          </Text>
        </View>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={t('common.close')}
          disabled={saving}
          onPress={() => router.back()}
          className="h-10 w-10 items-center justify-center rounded-full bg-background-elevated active:opacity-70"
        >
          <Ionicons name="close" size={22} color={palette.foreground} />
        </Pressable>
      </View>
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={{ paddingBottom: 32 }}
      >
        <View className="mx-4 mb-6 gap-5 rounded-2xl bg-card p-4">
          <VehicleDropdown
            vehicles={vehicles}
            selectedId={vehicleId}
            onSelect={selectVehicle}
          />
          <View className="flex-row items-center gap-2 rounded-xl border border-border bg-background-elevated px-3 py-2.5">
            <Ionicons
              name={charge ? 'flash-outline' : 'water-outline'}
              size={19}
              color={palette.brand}
            />
            <Text className="font-sans text-sm text-foreground-muted">
              {t('vehicles.form.fuelType')}
            </Text>
            <Text className="flex-1 text-right font-sans-semibold text-sm text-foreground">
              {fuelTypeLabel(
                charge ? 'Electric' : fuelType || vehicleFuelType || '',
              ) || '—'}
            </Text>
          </View>

          <View className="flex-row gap-3">
            <View className="flex-1">
              <DateField
                label={t('common.dateTime.date')}
                value={date}
                onChange={setDate}
                error={errors.date}
                hint={
                  lastDate != null
                    ? t('maintenance.fuelForm.lastRecordDate', {
                        date: lastDate,
                      })
                    : undefined
                }
              />
            </View>
            <View className="flex-1">
              <TimeField
                label={t('common.dateTime.time')}
                value={time}
                onChange={setTime}
                error={errors.time}
              />
            </View>
          </View>
          {vehicleFuelType?.startsWith('Hybrid') ? (
            plugIn ? (
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.fuelForm.mode')}
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {['Fuel fill-up', 'Electric charge'].map((option) => {
                    const active = (option === 'Electric charge') === charge;
                    const optionLabel =
                      option === 'Electric charge'
                        ? t('maintenance.fuelForm.electricCharge')
                        : t('maintenance.fuelForm.fuelFillup');
                    return (
                      <Pressable
                        key={option}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => {
                          const charging = option === 'Electric charge';
                          setChargeMode(charging);
                          setFuelType(charging ? 'Electric' : baseFuel);
                        }}
                        className={`rounded-full border px-3 py-1.5 ${
                          active
                            ? 'border-brand bg-brand'
                            : 'border-border bg-card'
                        }`}
                      >
                        <Text
                          className={`text-sm ${
                            active
                              ? 'font-sans-semibold text-on-brand'
                              : 'font-sans text-foreground'
                          }`}
                        >
                          {optionLabel}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
              </View>
            ) : (
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.fuelForm.fuel')}
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {HYBRID_FUEL_OPTIONS.map((option) => {
                    const active =
                      option === fuelType ||
                      (fuelType === '' && option === vehicleFuelType);
                    return (
                      <Pressable
                        key={option}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => setFuelType(active ? '' : option)}
                        className={`rounded-full border px-3 py-1.5 ${
                          active
                            ? 'border-brand bg-brand'
                            : 'border-border bg-card'
                        }`}
                      >
                        <Text
                          className={`text-sm ${
                            active
                              ? 'font-sans-semibold text-on-brand'
                              : 'font-sans text-foreground'
                          }`}
                        >
                          {fuelTypeLabel(option)}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
              </View>
            )
          ) : null}
          <FormField
            label={t('maintenance.fuelForm.odometerWithUnit', {
              unit: odometerUnitSuffix(odometerUnit),
            })}
            value={odometer}
            onChangeText={setOdometer}
            placeholder="e.g. 45000"
            keyboardType="number-pad"
            error={errors.odometer}
            hint={
              lastOdometer != null
                ? t('maintenance.fuelForm.lastRecorded', {
                    value: formatKm(lastOdometer, odometerUnit),
                  })
                : undefined
            }
            mono
          />
          {charge ? (
            <View className="gap-3">
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.fuelForm.chargingType', {
                    defaultValue: 'Charging type',
                  })}
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {(['slow', 'fast', 'rapid', 'ultra_rapid'] as const).map(
                    (type) => {
                      const active = type === chargingType;
                      const labels: Record<ChargingType, string> = {
                        slow: t('maintenance.fuelForm.chargingSlow'),
                        fast: t('maintenance.fuelForm.chargingFast'),
                        rapid: t('maintenance.fuelForm.chargingRapid'),
                        ultra_rapid: t('maintenance.fuelForm.chargingUltra'),
                      };
                      return (
                        <Pressable
                          key={type}
                          accessibilityRole="radio"
                          accessibilityState={{ selected: active }}
                          onPress={() => setChargingType(active ? '' : type)}
                          className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                        >
                          <Text
                            className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
                          >
                            {labels[type]}
                          </Text>
                        </Pressable>
                      );
                    },
                  )}
                </View>
              </View>
              <View className="gap-1.5">
                <Text className="font-sans-medium text-sm text-foreground">
                  {t('maintenance.fuelForm.chargingLocation')}
                </Text>
                <View className="flex-row flex-wrap gap-2">
                  {(
                    [
                      {
                        key: 'home',
                        label: t('maintenance.fuelForm.locationHome'),
                      },
                      {
                        key: 'public',
                        label: t('maintenance.fuelForm.locationPublic'),
                      },
                    ] as const
                  ).map((option) => {
                    const active = option.key === chargingLocation;
                    return (
                      <Pressable
                        key={option.key}
                        accessibilityRole="radio"
                        accessibilityState={{ selected: active }}
                        onPress={() => {
                          const picked = active ? '' : option.key;
                          setChargingLocation(picked);
                          if (
                            picked === 'home' &&
                            chargingStation.trim() === ''
                          ) {
                            setChargingStation(
                              t('maintenance.fuelForm.homeStationDefault', {
                                defaultValue: 'Home',
                              }),
                            );
                          }
                        }}
                        className={`rounded-full border px-3 py-1.5 ${active ? 'border-brand bg-brand' : 'border-border bg-card'}`}
                      >
                        <Text
                          className={`text-sm ${active ? 'font-sans-semibold text-on-brand' : 'font-sans text-foreground'}`}
                        >
                          {option.label}
                        </Text>
                      </Pressable>
                    );
                  })}
                </View>
              </View>
              <View className="flex-row items-end gap-2">
                <View className="min-w-0 flex-1">
                  <FormField
                    label={t('maintenance.fuelForm.energyCharged')}
                    value={chargingKwh}
                    onChangeText={(text) => applyChargeChange('kwh', text)}
                    placeholder="45.5"
                    keyboardType="decimal-pad"
                    error={errors.chargingKwh}
                    mono
                  />
                </View>
                <View className="min-w-0 flex-1">
                  <FormField
                    label={t('maintenance.fuelForm.costPerKwh')}
                    value={chargingCostPerKwh}
                    onChangeText={(text) =>
                      applyChargeChange('costPerKwh', text)
                    }
                    placeholder="0.45"
                    keyboardType="decimal-pad"
                    error={errors.chargingCostPerKwh}
                    mono
                  />
                </View>
                <View className="min-w-0 flex-1">
                  <FormField
                    label={t('maintenance.fuelForm.totalWithUnit', {
                      unit: currencySymbolFor(settings),
                    })}
                    value={totalCost}
                    onChangeText={applyChargeCost}
                    placeholder="12.50"
                    keyboardType="decimal-pad"
                    error={errors.cost}
                    bold
                    mono
                  />
                </View>
              </View>
              <Text className="font-sans text-xs text-foreground-muted">
                {t('maintenance.fuelForm.chargingAutoHint')}
              </Text>
              <View className="flex-row gap-3">
                <FormField
                  label={t('maintenance.fuelForm.chargingSpeed')}
                  value={chargingSpeedKw}
                  onChangeText={(text) => applyChargeChange('speed', text)}
                  placeholder="e.g. 50"
                  keyboardType="decimal-pad"
                  error={errors.chargingSpeedKw}
                  hint={t('maintenance.fuelForm.speedHint')}
                  mono
                />
                <FormField
                  label={t('maintenance.fuelForm.durationMin')}
                  value={chargingDurationMin}
                  onChangeText={(text) => applyChargeChange('duration', text)}
                  placeholder="e.g. 30"
                  keyboardType="number-pad"
                  error={errors.chargingDurationMin}
                  hint={t('maintenance.fuelForm.durationHint')}
                  mono
                />
              </View>
              <View className="gap-2 rounded-xl border border-border bg-background px-4 py-3">
                <View className="flex-row items-center justify-between">
                  <View>
                    <Text className="font-sans-medium text-sm text-foreground">
                      {t('maintenance.fuelForm.sessionTimer')}
                    </Text>
                    <Text className="font-mono text-2xl text-brand">
                      {formatTimer(timerElapsed)}
                    </Text>
                  </View>
                  <View className="flex-row gap-2">
                    {timerRunning ? (
                      <Pressable
                        accessibilityRole="button"
                        accessibilityLabel={t('maintenance.fuelForm.stopTimer')}
                        onPress={stopTimer}
                        className="rounded-full bg-brand px-3 py-1.5 active:opacity-80"
                      >
                        <Text className="font-sans-semibold text-sm text-on-brand">
                          {t('maintenance.fuelForm.stopTimer')}
                        </Text>
                      </Pressable>
                    ) : (
                      <Pressable
                        accessibilityRole="button"
                        accessibilityLabel={t(
                          'maintenance.fuelForm.startTimer',
                        )}
                        onPress={startTimer}
                        className="rounded-full border border-border bg-background px-3 py-1.5 active:opacity-80"
                      >
                        <Text className="font-sans-semibold text-sm text-foreground">
                          {t('maintenance.fuelForm.startTimer')}
                        </Text>
                      </Pressable>
                    )}
                    {timerElapsed > 0 && !timerRunning ? (
                      <Pressable
                        accessibilityRole="button"
                        accessibilityLabel={t(
                          'maintenance.fuelForm.resetTimer',
                        )}
                        onPress={resetTimer}
                        className="rounded-full border border-border bg-background px-3 py-1.5 active:opacity-80"
                      >
                        <Text className="font-sans-semibold text-sm text-foreground">
                          {t('maintenance.fuelForm.resetTimer')}
                        </Text>
                      </Pressable>
                    ) : null}
                  </View>
                </View>
                {liveAvgKw != null ? (
                  <Text className="font-sans text-xs text-foreground-muted">
                    {t('maintenance.fuelForm.liveAvgPower', {
                      value: fmt1(liveAvgKw),
                    })}
                  </Text>
                ) : null}
              </View>
              <View className="flex-row items-center gap-2 rounded-2xl border border-border bg-background px-4 py-3">
                <Ionicons
                  name="flash-outline"
                  size={16}
                  color={palette.brand}
                />
                <Text className="flex-1 font-sans text-xs text-foreground-muted">
                  {efficiencyPreview != null
                    ? t('maintenance.fuelForm.efficiencyPreview', {
                        value: fmt2(efficiencyPreview),
                        unit: efficiencyUnit,
                      })
                    : t('maintenance.fuelForm.efficiencyPreviewHint')}
                </Text>
              </View>
              <ListSelectField
                label={t('maintenance.fuelForm.chargingStation')}
                listCategory="place"
                valueId={
                  stationItems.find(
                    (item) =>
                      item.name.toLowerCase() ===
                      chargingStation.trim().toLowerCase(),
                  )?.id ?? null
                }
                onChange={(_id, item) => {
                  setChargingStation(item?.name ?? '');
                  if (item)
                    setStationItems((current) =>
                      current.some((entry) => entry.id === item.id)
                        ? current
                        : [...current, item],
                    );
                }}
                onAdd={(item) => {
                  setChargingStation(item.name);
                  void getListItems(db, 'place').then((list) =>
                    setStationItems(list),
                  );
                }}
                placeholder={t(
                  'maintenance.fuelForm.chargingStationPlaceholder',
                )}
              />
              <ListSelectField
                label={t('maintenance.fuelForm.chargingNetwork')}
                listCategory="charging_network"
                valueId={
                  networkItems.find(
                    (item) =>
                      item.name.toLowerCase() ===
                      chargingNetwork.trim().toLowerCase(),
                  )?.id ?? null
                }
                onChange={(_id, item) => {
                  setChargingNetwork(item?.name ?? '');
                  if (item)
                    setNetworkItems((current) =>
                      current.some((entry) => entry.id === item.id)
                        ? current
                        : [...current, item],
                    );
                }}
                onAdd={(item) => {
                  setChargingNetwork(item.name);
                  void getListItems(db, 'charging_network').then((list) =>
                    setNetworkItems(list),
                  );
                }}
                placeholder={t(
                  'maintenance.fuelForm.chargingNetworkPlaceholder',
                )}
              />
              <FormField
                label={t('maintenance.fuelForm.batteryCapacity')}
                value={batteryCapacity}
                onChangeText={setBatteryCapacity}
                placeholder="e.g. 58"
                keyboardType="decimal-pad"
                error={errors.batteryCapacity}
                hint={t('maintenance.fuelForm.batteryCapacityHint')}
                mono
              />
            </View>
          ) : (
            <View className="flex-row items-end gap-2">
              <View className="flex-1">
                <FormField
                  label={t('maintenance.fuelForm.amountWithUnit', {
                    unit: fillUnitSuffix(),
                  })}
                  value={liters}
                  onChangeText={(text) => applyChange('liters', text)}
                  placeholder="42.5"
                  keyboardType="decimal-pad"
                  error={errors.liters}
                  mono
                />
              </View>
              <View className="flex-1">
                <FormField
                  label={t('maintenance.fuelForm.pricePerUnitLabel', {
                    unit: fillUnitSuffix(),
                  })}
                  value={pricePerUnit}
                  onChangeText={(text) => applyChange('price', text)}
                  placeholder="1.85"
                  keyboardType="decimal-pad"
                  error={errors.price}
                  mono
                />
              </View>
              <View className="flex-1">
                <FormField
                  label={t('maintenance.fuelForm.totalWithUnit', {
                    unit: currencySymbolFor(settings),
                  })}
                  value={totalCost}
                  onChangeText={(text) =>
                    charge ? applyChargeCost(text) : applyChange('cost', text)
                  }
                  placeholder={charge ? '12.50' : '78.50'}
                  keyboardType="decimal-pad"
                  error={errors.cost}
                  bold
                  mono
                />
              </View>
            </View>
          )}
          {!charge ? (
            <ListSelectField
              label={t('maintenance.fuelForm.stationName')}
              listCategory="place"
              valueId={
                stationItems.find(
                  (item) =>
                    item.name.toLowerCase() === station.trim().toLowerCase(),
                )?.id ?? null
              }
              onChange={(_id, item) => {
                setStation(item?.name ?? '');
                if (item)
                  setStationItems((current) =>
                    current.some((entry) => entry.id === item.id)
                      ? current
                      : [...current, item],
                  );
              }}
              onAdd={(item) => {
                setStation(item.name);
                void getListItems(db, 'place').then((list) =>
                  setStationItems(list),
                );
              }}
              placeholder={t('maintenance.fuelForm.stationPlaceholder')}
            />
          ) : null}
          {!charge ? (
            <View className="flex-row items-center justify-between rounded-xl border border-border bg-card px-4 py-3">
              <Text className="font-sans text-base text-foreground">
                {t('maintenance.fuelForm.fullTank')}
              </Text>
              <Switch
                value={isFullTank}
                onValueChange={setIsFullTank}
                trackColor={{ false: palette.border, true: palette.brand }}
                thumbColor={palette.foreground}
              />
            </View>
          ) : null}
          {errors.save ? (
            <Text
              accessibilityRole="alert"
              className="font-sans text-sm text-danger"
            >
              {errors.save}
            </Text>
          ) : null}
          <AttachmentField
            value={attachments}
            onChange={setAttachments}
            onBusyChange={setAttachmentBusy}
          />
          <Pressable
            accessibilityRole="button"
            onPress={handleSave}
            disabled={saving || vehicleLoading || attachmentBusy}
            className="items-center rounded-2xl bg-brand py-4 active:opacity-90"
          >
            <Text className="font-sans-semibold text-base text-on-brand">
              {saving
                ? t('common.saving')
                : editingId
                  ? t('common.saveChanges')
                  : t('maintenance.fuelForm.addFuelLog')}
            </Text>
          </Pressable>
        </View>
      </ScrollView>
    </KeyboardAvoidingView>
  );
}
