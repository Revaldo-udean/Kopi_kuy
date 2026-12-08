import 'package:flutter/material.dart';

import '../../models/recap.dart';
import '../../models/rider_state.dart';
import '../../widgets/recap_item_body.dart';
import 'checker_widgets.dart';

/// Rekap penjualan per item, per hari atau per bulan, untuk semua gerobak.
class CheckerRecapScreen extends StatelessWidget {
  const CheckerRecapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) => CheckerPage(
        title: 'Rekap per Item',
        subtitle: 'Semua gerobak · per hari / per bulan',
        tab: 0,
        child: RecapItemBody(days: checkerRecap(), menus: checkerRecapMenus),
      ),
    );
  }
}
