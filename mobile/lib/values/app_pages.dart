import 'package:get/get.dart';

import '../presentation/screen_admin/admin_screens.dart';
import '../presentation/screen_biz/biz_screens.dart';
import '../presentation/screen_explore/explore_screens.dart';
import '../presentation/screen_me/me_screens.dart';
import '../presentation/screen_review/review_screens.dart';
import '../presentation/screens_onboarding/onboarding_screens.dart';
import 'route_name.dart';

class AppPages {
  AppPages._();

  static List<GetPage<dynamic>> pages(Future<void> Function() startup) => [
        GetPage(name: RouteName.splash, page: () => SplashScreen(startup: startup)),
        GetPage(name: RouteName.intro, page: () => const IntroScreen()),
        GetPage(name: RouteName.welcome, page: () => const WelcomeScreen()),
        GetPage(name: RouteName.phone, page: () => const PhoneScreen()),
        GetPage(name: RouteName.otp, page: () => const OtpScreen()),
        GetPage(name: RouteName.login, page: () => const LoginScreen()),
        GetPage(name: RouteName.location, page: () => const LocationScreen()),
        GetPage(name: RouteName.home, page: () => const HomeScreen()),
        GetPage(name: RouteName.map, page: () => const MapScreen()),
        GetPage(name: RouteName.filter, page: () => const FilterScreen()),
        GetPage(name: RouteName.add, page: () => const AddPlaceScreen()),
        GetPage(name: RouteName.detail, page: () => const DetailScreen()),
        GetPage(name: RouteName.route, page: () => const RouteScreen()),
        GetPage(name: RouteName.post, page: () => const PostScreen()),
        GetPage(name: RouteName.mine, page: () => const MineScreen()),
        GetPage(name: RouteName.feed, page: () => const FeedScreen()),
        GetPage(name: RouteName.comment, page: () => const CommentScreen()),
        GetPage(name: RouteName.saved, page: () => const SavedScreen()),
        GetPage(name: RouteName.later, page: () => const LaterScreen()),
        GetPage(name: RouteName.alerts, page: () => const AlertsScreen()),
        GetPage(name: RouteName.me, page: () => const MeScreen()),
        GetPage(name: RouteName.kyc, page: () => const KycScreen()),
        GetPage(name: RouteName.face, page: () => const FaceScreen()),
        GetPage(name: RouteName.privacy, page: () => const PrivacyScreen()),
        GetPage(name: RouteName.biz, page: () => const BizScreen()),
        GetPage(name: RouteName.kyb, page: () => const KybScreen()),
        GetPage(name: RouteName.edit, page: () => const EditScreen()),
        GetPage(name: RouteName.manage, page: () => const ManageScreen()),
        GetPage(name: RouteName.qr, page: () => const QrScreen()),
        GetPage(name: RouteName.scan, page: () => const ScanScreen()),
        GetPage(name: RouteName.product, page: () => const ProductScreen()),
        GetPage(name: RouteName.score, page: () => const ScoreScreen()),
        GetPage(name: RouteName.ai, page: () => const AiScreen()),
        GetPage(name: RouteName.report, page: () => const ReportScreen()),
        GetPage(name: RouteName.cases, page: () => const CasesScreen()),
        GetPage(name: RouteName.plans, page: () => const PlansScreen()),
        GetPage(name: RouteName.pay, page: () => const PayScreen()),
        GetPage(name: RouteName.admin, page: () => const AdminScreen()),
        GetPage(name: RouteName.category, page: () => const CategoryScreen()),
        GetPage(name: RouteName.mod, page: () => const ModScreen()),
        GetPage(name: RouteName.logs, page: () => const LogsScreen()),
      ];
}
