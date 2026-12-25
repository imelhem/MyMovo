// Legacy `CATEGORY_ICONS` (manage-data.tsx) and `categoryIcon`
// (list-editor.tsx), which agree.
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../data/lists/lists.dart';

IconData listCategoryIcon(ListCategory c) => switch (c) {
  ListCategory.fuelType => Ionicons.water,
  ListCategory.gasStation => Ionicons.business,
  ListCategory.chargingNetwork => Ionicons.flash,
  ListCategory.serviceType => Ionicons.construct,
  ListCategory.expenseCategory => Ionicons.card,
  ListCategory.incomeSource => Ionicons.cash,
  ListCategory.paymentMethod => Ionicons.wallet,
  ListCategory.place => Ionicons.location,
  ListCategory.driver => Ionicons.person,
  ListCategory.cargoType => Ionicons.cube,
  ListCategory.unit => Ionicons.scale,
  ListCategory.reason => Ionicons.documentText,
};
