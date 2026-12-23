import React from 'react';
import {
  SafeAreaView,
  ScrollView,
  View,
  Text,
  TouchableOpacity,
  StyleSheet,
  StatusBar,
} from 'react-native';

// ---- Design tokens (mirrors the HTML reference) ----
const colors = {
  bg: '#0B0C0E',
  surface: '#16181C',
  surfaceHi: '#1D2024',
  raised: '#212429',
  line: '#2E3137',
  text: '#F2F1EC',
  textDim: '#ABADB4',
  textFaint: '#7A7C83',
  orange: '#FF5B1F',
  orangeDim: '#3A2318',
  green: '#3DDC97',
  greenDim: '#132821',
  amber: '#F5B04D',
  amberDim: '#332512',
  red: '#FF5C5C',
  redDim: '#331616',
};
const radius = 16;
const radiusSm = 11;

export default function App() {
  return (
    <SafeAreaView style={styles.safe}>
      <StatusBar barStyle="light-content" backgroundColor={colors.bg} />
      <ScrollView
        style={styles.screen}
        contentContainerStyle={{ paddingBottom: 24 }}
        showsVerticalScrollIndicator={false}
      >
        <TopBar />
        <Hero />
        <VehicleHealth />
        <Checklist />
        <RecentActivity />
        <ThisMonth />
        <View style={{ height: 90 }} />
      </ScrollView>
      <BottomNav />
    </SafeAreaView>
  );
}

// ---------- Top bar ----------
function TopBar() {
  return (
    <View style={styles.topbar}>
      <Text style={styles.h1}>Garage</Text>
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
        <View style={styles.vehiclePill}>
          <View style={styles.vehicleDot}>
            <Text style={{ fontSize: 11 }}>🚗</Text>
          </View>
          <Text style={styles.vehiclePillText}>BYD · Official</Text>
          <Text style={styles.chev}>▾</Text>
        </View>
        <View style={styles.iconBtn}>
          <Text style={{ fontSize: 14 }}>🔍</Text>
        </View>
      </View>
    </View>
  );
}

// ---------- Hero: odometer + fuel status + primary action ----------
function Hero() {
  const fuelPct = 27;
  return (
    <View style={styles.hero}>
      <View style={styles.heroTop}>
        <Text style={styles.heroName}>Seal · 2025</Text>
        <View style={styles.statusChip}>
          <View style={styles.statusDot} />
          <Text style={styles.statusChipText}>All systems normal</Text>
        </View>
      </View>

      <Text style={styles.odoLabel}>Odometer</Text>
      <Text style={styles.heroOdo}>
        4,001<Text style={styles.heroOdoUnit}> mi</Text>
      </Text>

      <View style={styles.fuelBlock}>
        <FuelRing percent={fuelPct} />
        <View style={{ flex: 1 }}>
          <Text style={styles.fuelHeadline}>
            <Text style={{ color: colors.amber }}>~135 mi</Text> to empty
          </Text>
          <Text style={styles.fuelContext}>Refuel by Sep 30 · 5,501 mi</Text>
        </View>
        <TouchableOpacity style={styles.fuelCta} activeOpacity={0.85}>
          <Text style={styles.fuelCtaText}>Log fuel</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

// Simple ring stand-in: RN has no conic-gradient, so this uses a filled
// circle with a percentage label. Swap for react-native-svg if you need
// a true progress ring.
function FuelRing({ percent }) {
  return (
    <View style={styles.fuelRing}>
      <Text style={styles.fuelRingText}>{percent}%</Text>
    </View>
  );
}

// ---------- Vehicle health: horizontal-scroll chips ----------
const HEALTH_ITEMS = [
  { key: 'service', title: 'Service', sub: 'OK · 2,400 mi', icon: '✓', tone: 'ok' },
  { key: 'tires', title: 'Tires', sub: 'Normal · Sep 10', icon: '✓', tone: 'ok' },
  { key: 'registration', title: 'Registration', sub: 'Due in 18d', icon: '📋', tone: 'soon' },
];

function VehicleHealth() {
  return (
    <View style={styles.section}>
      <SectionHead title="Vehicle health" actionLabel="View all" />
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={{ gap: 8, paddingRight: 4 }}
      >
        {HEALTH_ITEMS.map((item) => (
          <View
            key={item.key}
            style={[
              styles.healthChip,
              item.tone === 'ok' ? styles.healthChipOk : styles.healthChipSoon,
            ]}
          >
            <View
              style={[
                styles.healthIcon,
                { backgroundColor: item.tone === 'ok' ? colors.greenDim : colors.amberDim },
              ]}
            >
              <Text style={{ color: item.tone === 'ok' ? colors.green : colors.amber, fontSize: 12 }}>
                {item.icon}
              </Text>
            </View>
            <Text style={styles.healthTitle}>{item.title}</Text>
            <Text
              style={[
                styles.healthSub,
                { color: item.tone === 'ok' ? colors.green : colors.amber },
              ]}
            >
              {item.sub}
            </Text>
          </View>
        ))}
      </ScrollView>
    </View>
  );
}

// ---------- Checklist: active/in-progress state ----------
function Checklist() {
  const totalSteps = 5;
  const doneSteps = 3;
  return (
    <View style={styles.section}>
      <SectionHead title="Checklist" actionLabel="View all" />
      <View style={styles.checklistCard}>
        <View style={styles.checklistTop}>
          <View style={styles.ring}>
            <View style={styles.ringHole} />
          </View>
          <View style={{ flex: 1 }}>
            <Text style={styles.checklistTitle}>Pre-trip inspection</Text>
            <Text style={styles.checklistSub}>{doneSteps} of {totalSteps} steps done</Text>
          </View>
          <Text style={styles.checklistPct}>60%</Text>
        </View>
        <View style={styles.stepRow}>
          {Array.from({ length: totalSteps }).map((_, i) => (
            <View
              key={i}
              style={[styles.stepPill, i < doneSteps && styles.stepPillDone]}
            />
          ))}
        </View>
      </View>
    </View>
  );
}

// ---------- Recent activity: grouped by day ----------
const ACTIVITY = [
  { day: 'Today', name: 'Gasoline', meta: '4,001 mi', amount: '₪1,443.13' },
  { day: 'Sep 16', name: 'Gasoline', meta: '3,801 mi', amount: '₪384.00' },
];

function RecentActivity() {
  return (
    <View style={styles.section}>
      <SectionHead title="Recent activity" actionLabel="View all" />
      {ACTIVITY.map((row, i) => (
        <View key={i}>
          <Text style={styles.dayLabel}>{row.day}</Text>
          <TouchableOpacity style={styles.activityRow} activeOpacity={0.85}>
            <View style={styles.activityIcon}>
              <Text style={{ fontSize: 13 }}>⛽</Text>
            </View>
            <View style={{ flex: 1 }}>
              <Text style={styles.activityName}>{row.name}</Text>
              <Text style={styles.activityMeta}>{row.meta}</Text>
            </View>
            <Text style={styles.activityAmt}>{row.amount}</Text>
            <Text style={styles.activityChev}>›</Text>
          </TouchableOpacity>
        </View>
      ))}
    </View>
  );
}

// ---------- This month: analytical stats + Reports entry ----------
function ThisMonth() {
  return (
    <View style={styles.section}>
      <View style={styles.sectionHeadRow}>
        <Text style={styles.h2}>This month</Text>
        <TouchableOpacity style={styles.reportsBtn} activeOpacity={0.8}>
          <Text style={styles.reportsBtnText}>📊 Reports</Text>
        </TouchableOpacity>
      </View>
      <View style={styles.statRow}>
        <View style={styles.stat}>
          <Text style={styles.statLabel}>Fuel spend</Text>
          <Text style={[styles.statValue, { color: colors.orange }]}>₪1,859</Text>
          <Text style={[styles.trend, { color: colors.red }]}>
            ↑ 12% <Text style={styles.trendCtx}>vs last month</Text>
          </Text>
        </View>
        <View style={styles.stat}>
          <Text style={styles.statLabel}>Efficiency</Text>
          <Text style={[styles.statValue, { color: colors.green }]}>
            37.2 <Text style={styles.statUnit}>mi/gal</Text>
          </Text>
          <Text style={[styles.trend, { color: colors.green }]}>
            ↑ 4% <Text style={styles.trendCtx}>vs avg</Text>
          </Text>
        </View>
      </View>
    </View>
  );
}

// ---------- Shared section header ----------
function SectionHead({ title, actionLabel }) {
  return (
    <View style={styles.sectionHeadRow}>
      <Text style={styles.h2}>{title}</Text>
      <TouchableOpacity>
        <Text style={styles.sectionHeadLink}>{actionLabel}</Text>
      </TouchableOpacity>
    </View>
  );
}

// ---------- Bottom nav ----------
function BottomNav() {
  return (
    <View style={styles.navbar}>
      <NavItem icon="🚗" label="Garage" active />
      <NavItem icon="📊" label="Reports" />
      <View style={styles.navFabWrap}>
        <TouchableOpacity style={styles.navFab} activeOpacity={0.85}>
          <Text style={styles.navFabPlus}>+</Text>
        </TouchableOpacity>
        <Text style={styles.navFabLabel}>Add</Text>
      </View>
      <NavItem icon="🔔" label="Reminders" />
      <NavItem icon="⚙" label="Settings" />
    </View>
  );
}

function NavItem({ icon, label, active }) {
  return (
    <TouchableOpacity style={styles.navItem} activeOpacity={0.7}>
      <Text style={{ fontSize: 17 }}>{icon}</Text>
      <Text style={[styles.navItemLabel, active && { color: colors.orange }]}>{label}</Text>
    </TouchableOpacity>
  );
}

// ---------- Styles ----------
const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: colors.bg },
  screen: { flex: 1, paddingHorizontal: 14 },

  topbar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 12,
  },
  h1: { fontSize: 20, fontWeight: '700', color: colors.text },
  h2: { fontSize: 14.5, fontWeight: '700', color: colors.text },

  vehiclePill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 7,
    backgroundColor: colors.surfaceHi,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: 20,
    paddingVertical: 6,
    paddingHorizontal: 11,
  },
  vehicleDot: {
    width: 20,
    height: 20,
    borderRadius: 10,
    backgroundColor: colors.orange,
    alignItems: 'center',
    justifyContent: 'center',
  },
  vehiclePillText: { fontSize: 12.5, fontWeight: '600', color: colors.text },
  chev: { fontSize: 9, color: colors.textFaint },
  iconBtn: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: colors.surface,
    alignItems: 'center',
    justifyContent: 'center',
  },

  hero: {
    backgroundColor: colors.surfaceHi,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radius,
    padding: 16,
  },
  heroTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'flex-start' },
  heroName: { fontSize: 14, fontWeight: '600', color: colors.textDim },
  statusChip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 5,
    backgroundColor: colors.greenDim,
    borderRadius: 20,
    paddingVertical: 4,
    paddingHorizontal: 10,
  },
  statusDot: { width: 6, height: 6, borderRadius: 3, backgroundColor: colors.green },
  statusChipText: { fontSize: 11.5, fontWeight: '600', color: colors.green },

  odoLabel: { fontSize: 11, fontWeight: '600', color: colors.textFaint, marginTop: 14 },
  heroOdo: { fontSize: 36, fontWeight: '700', color: colors.text, marginTop: 4 },
  heroOdoUnit: { fontSize: 14, fontWeight: '500', color: colors.textDim },

  fuelBlock: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 14,
    marginTop: 18,
    backgroundColor: colors.raised,
    borderRadius: radiusSm,
    paddingVertical: 12,
    paddingHorizontal: 14,
  },
  fuelRing: {
    width: 44,
    height: 44,
    borderRadius: 22,
    borderWidth: 3,
    borderColor: colors.amber,
    alignItems: 'center',
    justifyContent: 'center',
  },
  fuelRingText: { fontSize: 10, fontWeight: '700', color: colors.amber },
  fuelHeadline: { fontSize: 15, fontWeight: '700', color: colors.text },
  fuelContext: { fontSize: 11.5, color: colors.textDim, marginTop: 2 },
  fuelCta: { backgroundColor: colors.amber, borderRadius: 9, paddingVertical: 9, paddingHorizontal: 13 },
  fuelCtaText: { fontSize: 11.5, fontWeight: '700', color: '#1A1206' },

  section: { marginTop: 22 },
  sectionHeadRow: { flexDirection: 'row', alignItems: 'baseline', justifyContent: 'space-between', marginBottom: 10 },
  sectionHeadLink: { fontSize: 12.5, fontWeight: '600', color: colors.textDim },

  healthChip: {
    width: 118,
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radiusSm,
    padding: 11,
  },
  healthChipOk: {},
  healthChipSoon: {},
  healthIcon: {
    width: 26, height: 26, borderRadius: 8,
    alignItems: 'center', justifyContent: 'center', marginBottom: 8,
  },
  healthTitle: { fontSize: 12.5, fontWeight: '600', color: colors.text },
  healthSub: { fontSize: 10.5, marginTop: 2, lineHeight: 13 },

  checklistCard: {
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.line,
    borderRadius: radiusSm,
    padding: 14,
  },
  checklistTop: { flexDirection: 'row', alignItems: 'center', gap: 11 },
  ring: {
    width: 34, height: 34, borderRadius: 17,
    borderWidth: 4, borderColor: colors.orange,
    alignItems: 'center', justifyContent: 'center',
  },
  ringHole: { width: 20, height: 20, borderRadius: 10, backgroundColor: colors.surface },
  checklistTitle: { fontSize: 13.5, fontWeight: '600', color: colors.text },
  checklistSub: { fontSize: 11.5, color: colors.textDim, marginTop: 1 },
  checklistPct: { fontSize: 13, fontWeight: '700', color: colors.orange },
  stepRow: { flexDirection: 'row', gap: 6, marginTop: 12 },
  stepPill: { flex: 1, height: 5, borderRadius: 3, backgroundColor: colors.raised },
  stepPillDone: { backgroundColor: colors.orange },

  dayLabel: { fontSize: 11, fontWeight: '600', color: colors.textFaint, marginBottom: 7, marginTop: 4 },
  activityRow: {
    flexDirection: 'row', alignItems: 'center', gap: 11,
    backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.line,
    borderRadius: radiusSm, paddingVertical: 11, paddingHorizontal: 13, marginBottom: 8,
  },
  activityIcon: {
    width: 30, height: 30, borderRadius: 9, backgroundColor: colors.orangeDim,
    alignItems: 'center', justifyContent: 'center',
  },
  activityName: { fontSize: 13.5, fontWeight: '600', color: colors.text },
  activityMeta: { fontSize: 11, color: colors.textFaint, marginTop: 1 },
  activityAmt: { fontSize: 13.5, fontWeight: '700', color: colors.text },
  activityChev: { fontSize: 13, color: colors.textFaint, marginLeft: 4 },

  statRow: { flexDirection: 'row', gap: 8 },
  stat: {
    flex: 1, backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.line,
    borderRadius: radiusSm, padding: 13,
  },
  statLabel: { fontSize: 11, color: colors.textDim, fontWeight: '500' },
  statValue: { fontSize: 20, fontWeight: '700', marginTop: 6 },
  statUnit: { fontSize: 11.5, color: colors.textDim, fontWeight: '500' },
  trend: { fontSize: 11, fontWeight: '600', marginTop: 7 },
  trendCtx: { color: colors.textFaint, fontWeight: '500' },
  reportsBtn: {
    backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.line,
    borderRadius: 16, paddingVertical: 7, paddingHorizontal: 12,
  },
  reportsBtnText: { fontSize: 12.5, fontWeight: '600', color: colors.textDim },

  navbar: {
    position: 'absolute', left: 0, right: 0, bottom: 0, height: 78,
    flexDirection: 'row', alignItems: 'center',
    backgroundColor: 'rgba(18,19,22,0.96)',
    borderTopWidth: 1, borderTopColor: colors.line,
    paddingBottom: 6,
  },
  navItem: { flex: 1, alignItems: 'center', gap: 4 },
  navItemLabel: { fontSize: 10, fontWeight: '600', color: colors.textFaint },
  navFabWrap: { flex: 1, alignItems: 'center', gap: 4 },
  navFab: {
    width: 34, height: 34, borderRadius: 10,
    backgroundColor: colors.orangeDim, alignItems: 'center', justifyContent: 'center',
  },
  navFabPlus: { fontSize: 17, fontWeight: '700', color: colors.orange },
  navFabLabel: { fontSize: 10, fontWeight: '600', color: colors.textFaint },
});