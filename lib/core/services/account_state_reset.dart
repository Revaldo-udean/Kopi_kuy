import '../../services/catalog_service.dart';
import '../../models/cart.dart';
import '../../models/gerobak_state.dart';
import '../../models/nav_state.dart';
import '../../models/user.dart';
import '../../models/rider_state.dart';
import '../../models/checker_state.dart';
import '../../models/master_state.dart';
import '../../screens/rider/rider_widgets.dart' show riderTab;
import '../../screens/checker/checker_widgets.dart' show checkerTab;
import '../../screens/master/master_widgets.dart' show masterTab;
import 'auth_service.dart';
import 'customer_auth_service.dart';
import '../../services/kuy_bareng_service.dart';

class AccountStateReset {
  AccountStateReset._();

  static void run() {
    sharedCatalogState.invalidateSession();
    Cart.instance.resetAccountState();
    UserProfile.instance.resetAccountState();
    GerobakState.instance.resetAccountState();
    KuyBarengService.activeRoomCode = null;
    RiderState.instance.resetAccountState();
    CheckerState.instance.resetAccountState();
    MasterState.instance.resetAccountState();

    mainTab.value = 0;
    riderTab.value = 0;
    checkerTab.value = 0;
    masterTab.value = 0;
  }

  static void hydrateCustomer(CustomerIdentity identity) {
    final name = identity.fullName?.trim();

    UserProfile.instance.update(
      newName: name == null || name.isEmpty ? identity.email : name,
      newPhone: identity.phone,
    );
  }

  static void hydrateStaff(StaffIdentity identity) {
    if (identity.roles.length != 1) {
      throw const FormatException('Invalid staff identity role');
    }

    final name = identity.fullName.trim().isEmpty
        ? identity.email
        : identity.fullName.trim();

    switch (identity.roles.single) {
      case 'RIDER':
        final state = RiderState.instance;
        state.update(() {
          state.name = name;
        });
        break;
      case 'CHECKER':
        final state = CheckerState.instance;
        state.update(() {
          state.name = name;
        });
        break;
      case 'ADMIN':
        final state = MasterState.instance;
        state.update(() {
          state.name = name;
        });
        break;
      default:
        throw const FormatException('Unsupported staff identity role');
    }
  }
}
