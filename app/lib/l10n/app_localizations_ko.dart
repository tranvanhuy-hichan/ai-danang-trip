// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => '스마트하게 계획하고, 더 좋은 여행을';

  @override
  String get navHome => '홈';

  @override
  String get navExplore => '탐색';

  @override
  String get navTrip => '여행';

  @override
  String get navChat => '채팅';

  @override
  String get navMe => '내 정보';

  @override
  String get logIn => '로그인';

  @override
  String get signUp => '회원가입';

  @override
  String get email => '이메일';

  @override
  String get password => '비밀번호';

  @override
  String get continueWithGoogle => 'Google로 계속하기';

  @override
  String get orDivider => '또는';

  @override
  String get tryWithoutAccount => '계정 없이 체험하기';

  @override
  String get chooseLanguage => '언어 선택';

  @override
  String get language => '언어';

  @override
  String get logout => '로그아웃';

  @override
  String get newTrip => '새 여행';

  @override
  String get describeTrip => '여행을 설명해 주세요';

  @override
  String get describeHint => '예: 성인 2명 + 유아 1명, 3일, 1,500만 동, 해산물과 해변 좋아함';

  @override
  String get whoTravelling => '누가 여행하나요?';

  @override
  String get adults => '성인';

  @override
  String get children => '어린이';

  @override
  String get stroller => '유모차';

  @override
  String get whenAndBudget => '일정 및 예산';

  @override
  String get startDate => '시작일';

  @override
  String get endDate => '종료일';

  @override
  String get budgetTotal => '총 예산 (VND)';

  @override
  String get interests => '관심사';

  @override
  String get pace => '여행 속도';

  @override
  String get paceRelaxed => '여유롭게';

  @override
  String get paceNormal => '보통';

  @override
  String get paceBusy => '빡빡하게';

  @override
  String get confirm => '확인';

  @override
  String get createPlan => '일정 만들기';

  @override
  String get next => '다음';

  @override
  String get back => '뒤로';

  @override
  String get cancel => '취소';

  @override
  String get save => '저장';

  @override
  String get retry => '다시 시도';

  @override
  String get loading => '로딩 중…';

  @override
  String get interestFood => '음식';

  @override
  String get interestBeach => '해변';

  @override
  String get interestCulture => '문화';

  @override
  String get interestHistory => '역사';

  @override
  String get interestNature => '자연';

  @override
  String get interestNightlife => '나이트라이프';

  @override
  String get interestShopping => '쇼핑';

  @override
  String get interestRelax => '휴식';

  @override
  String stepOf(int current, int total) {
    return '$total단계 중 $current단계';
  }

  @override
  String dayN(int n) {
    return '$n일차';
  }

  @override
  String daysCount(int count) {
    return '$count일';
  }

  @override
  String get yourTrips => '내 여행';

  @override
  String get noTrips => '아직 여행이 없어요';

  @override
  String get suggestedForYou => '추천';

  @override
  String get askGuideHint => '현지 가이드에게 물어보세요…';

  @override
  String get send => '보내기';

  @override
  String get localGuide => '현지 가이드';

  @override
  String get sponsored => '광고';

  @override
  String get verifiedLocal => '인증된 현지 업체';

  @override
  String get estimatedCost => '예상 비용';

  @override
  String get whyThisPlace => '이 장소를 추천하는 이유';

  @override
  String get tripSummary => '여행 요약';

  @override
  String get aiGeneratedNote => '일정은 AI가 초안을 작성합니다. 모든 것을 수정할 수 있습니다.';

  @override
  String get guestMode => '게스트 모드';

  @override
  String get welcome => '환영합니다';

  @override
  String get mockDataNote => '데모 데이터 – 아직 서버에 연결되지 않았습니다';

  @override
  String get errorGeneric => '문제가 발생했습니다';

  @override
  String get addToTrip => '여행에 추가';

  @override
  String get saved => '저장됨';

  @override
  String get homeGreeting => '안녕하세요!';

  @override
  String get homeSubtitle => '다낭을 함께 탐험해요!';

  @override
  String get searchHint => '장소 검색…';

  @override
  String get seeMore => '더 보기';

  @override
  String get filterAll => '전체';

  @override
  String get photoCredits => '사진 출처';

  @override
  String get fullName => '이름';

  @override
  String get forgotPassword => '비밀번호를 잊으셨나요?';

  @override
  String get iAmA => '저는…';

  @override
  String get roleTourist => '여행자';

  @override
  String get roleMerchant => '비즈니스 파트너';

  @override
  String get createAccount => '계정 만들기';

  @override
  String get termsNote => '계속하면 서비스 약관 및 개인정보 처리방침에 동의하는 것으로 간주됩니다.';

  @override
  String get continueWithApple => 'Apple로 계속하기';

  @override
  String get roleTouristHint => '여행 계획 및 탐색';

  @override
  String get roleMerchantHint => '내 장소 등록';

  @override
  String get errInvalidCredentials => '이메일 또는 비밀번호가 올바르지 않습니다.';

  @override
  String get errEmailTaken => '이미 이 이메일로 가입된 계정이 있습니다.';

  @override
  String get errTooManyAttempts => '시도 횟수가 너무 많습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get errNetwork => '서버에 연결할 수 없습니다. 연결을 확인하고 다시 시도하세요.';

  @override
  String get errAccountLocked => '이 계정은 잠겨 있습니다.';

  @override
  String get errEmailInvalid => '올바른 이메일을 입력하세요.';

  @override
  String get errPasswordShort => '비밀번호는 8자 이상이어야 합니다.';

  @override
  String get errNameRequired => '이름을 입력하세요.';

  @override
  String get errGoogleNotConfigured => 'Google 로그인이 아직 설정되지 않았습니다.';

  @override
  String get errGoogleFailed => 'Google 로그인에 실패했습니다. 다시 시도해 주세요.';
}
