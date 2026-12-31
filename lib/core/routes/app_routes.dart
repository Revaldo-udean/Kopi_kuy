import 'protected_route_gate.dart';
import 'package:flutter/material.dart';

import '../../screens/auth/login_screen.dart';
import '../../screens/auth/signup_screen.dart';
import '../../screens/group/group_refund_screen.dart';
import '../../screens/group/room_screen.dart';
import '../../screens/group/split_bill_screen.dart';
import '../../screens/tracking/cancelled_screen.dart';
import '../../screens/tracking/chat_screen.dart';
import '../../screens/tracking/live_map_screen.dart';
import '../../screens/tracking/order_detail_screen.dart';
import '../../screens/tracking/rating_screen.dart';
import '../../screens/tracking/tracking_screen.dart';
import '../../screens/main/main_shell.dart';
import '../../screens/profile/edit_profile_screen.dart';
import '../../screens/order/cart_screen.dart';
import '../../screens/order/payment_method_screen.dart';
import '../../screens/order/payment_status_screen.dart';
import '../../screens/order/qris_screen.dart';
import '../../screens/menu/menu_gerobak_screen.dart';
import '../../screens/menu/pilih_gerobak_screen.dart';
import '../../screens/onboarding/splash_screen.dart';
import '../../screens/checker/checker_shell.dart';
import '../../screens/master/master_shell.dart';
import '../../screens/rider/rider_shell.dart';
import '../../screens/onboarding/welcome_screen.dart';
import '../../screens/onboarding/petugas_open_screen.dart';

/// Daftar nama halaman (route). Setiap layar baru didaftarkan di sini.
class AppRoutes {
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String menu = '/menu';
  static const String pilihGerobak = '/pilih-gerobak';
  static const String cart = '/cart';
  static const String payment = '/payment';
  static const String qris = '/qris';
  static const String status = '/status';
  static const String editProfile = '/edit-profile';
  static const String live = '/live';
  static const String cancelled = '/cancelled';
  static const String orderDetail = '/order-detail';
  static const String orderDetailDone = '/order-detail-done';
  static const String tracking = '/tracking';
  static const String chat = '/chat';
  static const String rating = '/rating';
  static const String room = '/room';
  static const String split = '/split';
  static const String members = '/members';
  static const String groupRefund = '/group-refund';
  static const String groupRefundDone = '/group-refund-done';
  static const String rider = '/rider';
  static const String checker = '/checker';
  static const String master = '/master';
  static const String petugas = '/petugas';

  static Map<String, WidgetBuilder> get pages => {
        splash: (_) => const SplashScreen(),
        welcome: (_) => const WelcomeScreen(),
        login: (_) => const LoginScreen(),
        signup: (_) => const SignupScreen(),
        home: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const MainShell(),
            ),
        menu: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const MenuGerobakScreen(),
            ),
        pilihGerobak: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const PilihGerobakScreen(),
            ),
        cart: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const CartScreen(),
            ),
        payment: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const PaymentMethodScreen(),
            ),
        qris: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const QrisScreen(),
            ),
        status: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const PaymentStatusScreen(),
            ),
        editProfile: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const EditProfileScreen(),
            ),
        live: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const LiveMapScreen(),
            ),
        cancelled: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const CancelledScreen(),
            ),
        orderDetail: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const OrderDetailScreen(),
            ),
        orderDetailDone: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const OrderDetailScreen(refunded: true),
            ),
        tracking: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const TrackingScreen(),
            ),
        chat: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const ChatScreen(),
            ),
        rating: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const RatingScreen(),
            ),
        room: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const RoomScreen(),
            ),
        split: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const SplitBillScreen(),
            ),
        members: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const ManageMembersScreen(),
            ),
        groupRefund: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const GroupRefundScreen(),
            ),
        groupRefundDone: (_) => ProtectedRouteGate(
              requiredRole: 'CUSTOMER',
              builder: (_) => const GroupRefundScreen(refunded: true),
            ),
        rider: (_) => ProtectedRouteGate(
              requiredRole: 'RIDER',
              builder: (_) => const RiderShell(),
            ),
        checker: (_) => ProtectedRouteGate(
              requiredRole: 'CHECKER',
              builder: (_) => const CheckerShell(),
            ),
        master: (_) => ProtectedRouteGate(
              requiredRole: 'ADMIN',
              builder: (_) => const MasterShell(),
            ),
        petugas: (_) => const PetugasOpenScreen(),
      };
}
