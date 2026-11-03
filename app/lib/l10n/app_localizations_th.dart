// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'วางแผนอย่างชาญฉลาด เที่ยวให้ดียิ่งขึ้น';

  @override
  String get navHome => 'หน้าหลัก';

  @override
  String get navExplore => 'สำรวจ';

  @override
  String get navTrip => 'ทริป';

  @override
  String get navChat => 'แชท';

  @override
  String get navMe => 'ฉัน';

  @override
  String get logIn => 'เข้าสู่ระบบ';

  @override
  String get signUp => 'ลงทะเบียน';

  @override
  String get email => 'อีเมล';

  @override
  String get password => 'รหัสผ่าน';

  @override
  String get continueWithGoogle => 'ดำเนินการต่อด้วย Google';

  @override
  String get orDivider => 'หรือ';

  @override
  String get tryWithoutAccount => 'ลองใช้โดยไม่ต้องมีบัญชี';

  @override
  String get chooseLanguage => 'เลือกภาษา';

  @override
  String get language => 'ภาษา';

  @override
  String get logout => 'ออกจากระบบ';

  @override
  String get newTrip => 'ทริปใหม่';

  @override
  String get describeTrip => 'อธิบายทริปของคุณ';

  @override
  String get describeHint =>
      'เช่น ผู้ใหญ่ 2 คน + เด็กเล็ก 1 คน 3 วัน งบ 15 ล้านดอง ชอบอาหารทะเลและชายหาด';

  @override
  String get whoTravelling => 'ใครเดินทางบ้าง?';

  @override
  String get adults => 'ผู้ใหญ่';

  @override
  String get children => 'เด็ก';

  @override
  String get stroller => 'รถเข็นเด็ก';

  @override
  String get whenAndBudget => 'วันที่และงบประมาณ';

  @override
  String get startDate => 'วันเริ่มต้น';

  @override
  String get endDate => 'วันสิ้นสุด';

  @override
  String get budgetTotal => 'งบประมาณรวม (VND)';

  @override
  String get interests => 'ความสนใจ';

  @override
  String get pace => 'จังหวะการเที่ยว';

  @override
  String get paceRelaxed => 'สบายๆ';

  @override
  String get paceNormal => 'ปานกลาง';

  @override
  String get paceBusy => 'แน่นเอี๊ยด';

  @override
  String get confirm => 'ยืนยัน';

  @override
  String get createPlan => 'สร้างแผน';

  @override
  String get next => 'ถัดไป';

  @override
  String get back => 'ย้อนกลับ';

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get save => 'บันทึก';

  @override
  String get retry => 'ลองอีกครั้ง';

  @override
  String get loading => 'กำลังโหลด…';

  @override
  String get interestFood => 'อาหาร';

  @override
  String get interestBeach => 'ชายหาด';

  @override
  String get interestCulture => 'วัฒนธรรม';

  @override
  String get interestHistory => 'ประวัติศาสตร์';

  @override
  String get interestNature => 'ธรรมชาติ';

  @override
  String get interestNightlife => 'ไนต์ไลฟ์';

  @override
  String get interestShopping => 'ช้อปปิ้ง';

  @override
  String get interestRelax => 'พักผ่อน';

  @override
  String stepOf(int current, int total) {
    return 'ขั้นตอนที่ $current จาก $total';
  }

  @override
  String dayN(int n) {
    return 'วันที่ $n';
  }

  @override
  String daysCount(int count) {
    return '$count วัน';
  }

  @override
  String get yourTrips => 'ทริปของคุณ';

  @override
  String get noTrips => 'ยังไม่มีทริป';

  @override
  String get suggestedForYou => 'แนะนำสำหรับคุณ';

  @override
  String get askGuideHint => 'ถามไกด์ท้องถิ่น…';

  @override
  String get send => 'ส่ง';

  @override
  String get localGuide => 'ไกด์ท้องถิ่น';

  @override
  String get sponsored => 'สปอนเซอร์';

  @override
  String get verifiedLocal => 'ผู้ประกอบการท้องถิ่นที่ยืนยันแล้ว';

  @override
  String get estimatedCost => 'ค่าใช้จ่ายโดยประมาณ';

  @override
  String get whyThisPlace => 'เหตุผลที่แนะนำ';

  @override
  String get tripSummary => 'สรุปทริป';

  @override
  String get aiGeneratedNote => 'แผนถูกร่างโดย AI คุณสามารถแก้ไขได้ทุกอย่าง';

  @override
  String get guestMode => 'โหมดผู้เยี่ยมชม';

  @override
  String get welcome => 'ยินดีต้อนรับ';

  @override
  String get mockDataNote => 'ข้อมูลตัวอย่าง – ยังไม่ได้เชื่อมต่อเซิร์ฟเวอร์';

  @override
  String get errorGeneric => 'เกิดข้อผิดพลาด';

  @override
  String get addToTrip => 'เพิ่มในทริป';

  @override
  String get saved => 'บันทึกแล้ว';

  @override
  String get homeGreeting => 'สวัสดี!';

  @override
  String get homeSubtitle => 'มาสำรวจดานังด้วยกันเถอะ!';

  @override
  String get searchHint => 'ค้นหาสถานที่…';

  @override
  String get seeMore => 'ดูเพิ่มเติม';

  @override
  String get filterAll => 'ทั้งหมด';

  @override
  String get photoCredits => 'เครดิตภาพ';

  @override
  String get fullName => 'ชื่อ-นามสกุล';

  @override
  String get forgotPassword => 'ลืมรหัสผ่าน?';

  @override
  String get iAmA => 'ฉันคือ…';

  @override
  String get roleTourist => 'นักท่องเที่ยว';

  @override
  String get roleMerchant => 'พันธมิตรธุรกิจ';

  @override
  String get createAccount => 'สร้างบัญชี';

  @override
  String get termsNote =>
      'การดำเนินการต่อแสดงว่าคุณยอมรับข้อกำหนดการให้บริการและนโยบายความเป็นส่วนตัว';

  @override
  String get continueWithApple => 'ดำเนินการต่อด้วย Apple';

  @override
  String get roleTouristHint => 'วางแผนและสำรวจ';

  @override
  String get roleMerchantHint => 'ลงทะเบียนสถานที่ของคุณ';

  @override
  String get errInvalidCredentials => 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';

  @override
  String get errEmailTaken => 'มีบัญชีที่ใช้อีเมลนี้อยู่แล้ว';

  @override
  String get errTooManyAttempts => 'ลองมากเกินไป โปรดลองใหม่ในอีกสักครู่';

  @override
  String get errNetwork =>
      'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ตรวจสอบการเชื่อมต่อแล้วลองใหม่';

  @override
  String get errAccountLocked => 'บัญชีนี้ถูกล็อก';

  @override
  String get errEmailInvalid => 'โปรดกรอกอีเมลที่ถูกต้อง';

  @override
  String get errPasswordShort => 'รหัสผ่านต้องมีอย่างน้อย 8 ตัวอักษร';

  @override
  String get errNameRequired => 'โปรดกรอกชื่อ';

  @override
  String get errGoogleNotConfigured =>
      'ยังไม่ได้ตั้งค่าการเข้าสู่ระบบด้วย Google';

  @override
  String get errGoogleFailed =>
      'เข้าสู่ระบบด้วย Google ไม่สำเร็จ โปรดลองอีกครั้ง';
}
