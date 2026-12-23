/**
 * Bundles every locale namespace. Importing JSON statically keeps
 * translations available offline from first paint (no async loading,
 * no network). Adding a language = adding a folder + one entry here.
 */
import arAbout from '@/locales/ar/about.json';
import arAuth from '@/locales/ar/auth.json';
import arBackup from '@/locales/ar/backup.json';
import arCommon from '@/locales/ar/common.json';
import arInsurance from '@/locales/ar/insurance.json';
import arMaintenance from '@/locales/ar/maintenance.json';
import arReports from '@/locales/ar/reports.json';
import arSchedules from '@/locales/ar/schedules.json';
import arSettings from '@/locales/ar/settings.json';
import arVehicles from '@/locales/ar/vehicles.json';
import enAbout from '@/locales/en/about.json';
import enAuth from '@/locales/en/auth.json';
import enBackup from '@/locales/en/backup.json';
import enCommon from '@/locales/en/common.json';
import enInsurance from '@/locales/en/insurance.json';
import enMaintenance from '@/locales/en/maintenance.json';
import enReports from '@/locales/en/reports.json';
import enSchedules from '@/locales/en/schedules.json';
import enSettings from '@/locales/en/settings.json';
import enVehicles from '@/locales/en/vehicles.json';
import esAbout from '@/locales/es/about.json';
import esAuth from '@/locales/es/auth.json';
import esBackup from '@/locales/es/backup.json';
import esCommon from '@/locales/es/common.json';
import esInsurance from '@/locales/es/insurance.json';
import esMaintenance from '@/locales/es/maintenance.json';
import esReports from '@/locales/es/reports.json';
import esSchedules from '@/locales/es/schedules.json';
import esSettings from '@/locales/es/settings.json';
import esVehicles from '@/locales/es/vehicles.json';
import ruAbout from '@/locales/ru/about.json';
import ruAuth from '@/locales/ru/auth.json';
import ruBackup from '@/locales/ru/backup.json';
import ruCommon from '@/locales/ru/common.json';
import ruInsurance from '@/locales/ru/insurance.json';
import ruMaintenance from '@/locales/ru/maintenance.json';
import ruReports from '@/locales/ru/reports.json';
import ruSchedules from '@/locales/ru/schedules.json';
import ruSettings from '@/locales/ru/settings.json';
import ruVehicles from '@/locales/ru/vehicles.json';

export const resources = {
  en: {
    common: enCommon,
    auth: enAuth,
    settings: enSettings,
    vehicles: enVehicles,
    maintenance: enMaintenance,
    backup: enBackup,
    reports: enReports,
    insurance: enInsurance,
    schedules: enSchedules,
    about: enAbout,
  },
  es: {
    common: esCommon,
    auth: esAuth,
    settings: esSettings,
    vehicles: esVehicles,
    maintenance: esMaintenance,
    backup: esBackup,
    reports: esReports,
    insurance: esInsurance,
    schedules: esSchedules,
    about: esAbout,
  },
  ar: {
    common: arCommon,
    auth: arAuth,
    settings: arSettings,
    vehicles: arVehicles,
    maintenance: arMaintenance,
    backup: arBackup,
    reports: arReports,
    insurance: arInsurance,
    schedules: arSchedules,
    about: arAbout,
  },
  ru: {
    common: ruCommon,
    auth: ruAuth,
    settings: ruSettings,
    vehicles: ruVehicles,
    maintenance: ruMaintenance,
    backup: ruBackup,
    reports: ruReports,
    insurance: ruInsurance,
    schedules: ruSchedules,
    about: ruAbout,
  },
} as const;

export type AppResources = typeof resources;
