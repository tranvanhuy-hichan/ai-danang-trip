// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => '智慧规划 · 更好出行';

  @override
  String get navHome => '首页';

  @override
  String get navExplore => '探索';

  @override
  String get navTrip => '行程';

  @override
  String get navChat => '聊天';

  @override
  String get navMe => '我的';

  @override
  String get logIn => '登录';

  @override
  String get signUp => '注册';

  @override
  String get email => '邮箱';

  @override
  String get password => '密码';

  @override
  String get continueWithGoogle => '使用 Google 继续';

  @override
  String get orDivider => '或';

  @override
  String get tryWithoutAccount => '无需账号体验';

  @override
  String get chooseLanguage => '选择语言';

  @override
  String get language => '语言';

  @override
  String get logout => '退出登录';

  @override
  String get newTrip => '新建行程';

  @override
  String get describeTrip => '描述您的行程';

  @override
  String get describeHint => '例如：2 位成人 + 1 位幼儿，3 天，预算 1500 万越南盾，喜欢海鲜和海滩';

  @override
  String get whoTravelling => '谁将出行？';

  @override
  String get adults => '成人';

  @override
  String get children => '儿童';

  @override
  String get stroller => '婴儿车';

  @override
  String get whenAndBudget => '时间与预算';

  @override
  String get startDate => '开始日期';

  @override
  String get endDate => '结束日期';

  @override
  String get budgetTotal => '总预算 (VND)';

  @override
  String get interests => '兴趣';

  @override
  String get pace => '节奏';

  @override
  String get paceRelaxed => '轻松';

  @override
  String get paceNormal => '适中';

  @override
  String get paceBusy => '紧凑';

  @override
  String get confirm => '确认';

  @override
  String get createPlan => '生成行程';

  @override
  String get next => '下一步';

  @override
  String get back => '返回';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get retry => '重试';

  @override
  String get loading => '加载中…';

  @override
  String get interestFood => '美食';

  @override
  String get interestBeach => '海滩';

  @override
  String get interestCulture => '文化';

  @override
  String get interestHistory => '历史';

  @override
  String get interestNature => '自然';

  @override
  String get interestNightlife => '夜生活';

  @override
  String get interestShopping => '购物';

  @override
  String get interestRelax => '休闲';

  @override
  String stepOf(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String dayN(int n) {
    return '第 $n 天';
  }

  @override
  String daysCount(int count) {
    return '$count 天';
  }

  @override
  String get yourTrips => '我的行程';

  @override
  String get noTrips => '还没有行程';

  @override
  String get suggestedForYou => '为您推荐';

  @override
  String get askGuideHint => '向当地向导提问…';

  @override
  String get send => '发送';

  @override
  String get localGuide => '当地向导';

  @override
  String get sponsored => '赞助';

  @override
  String get verifiedLocal => '认证本地商家';

  @override
  String get estimatedCost => '预计费用';

  @override
  String get whyThisPlace => '推荐理由';

  @override
  String get tripSummary => '行程概览';

  @override
  String get aiGeneratedNote => '行程由 AI 草拟，您可以随时修改。';

  @override
  String get guestMode => '游客模式';

  @override
  String get welcome => '欢迎';

  @override
  String get mockDataNote => '演示数据 – 尚未连接服务器';

  @override
  String get errorGeneric => '出错了';

  @override
  String get addToTrip => '加入行程';

  @override
  String get saved => '已保存';

  @override
  String get homeGreeting => '你好！';

  @override
  String get homeSubtitle => '一起探索岘港吧！';

  @override
  String get searchHint => '搜索地点…';

  @override
  String get seeMore => '查看更多';

  @override
  String get filterAll => '全部';

  @override
  String get photoCredits => '图片来源';

  @override
  String get fullName => '姓名';

  @override
  String get forgotPassword => '忘记密码？';

  @override
  String get iAmA => '我是…';

  @override
  String get roleTourist => '旅客';

  @override
  String get roleMerchant => '商家合作伙伴';

  @override
  String get createAccount => '创建账号';

  @override
  String get termsNote => '继续即表示您同意服务条款和隐私政策。';

  @override
  String get continueWithApple => '使用 Apple 继续';

  @override
  String get roleTouristHint => '规划行程与探索';

  @override
  String get roleMerchantHint => '登记您的店铺';

  @override
  String get errInvalidCredentials => '邮箱或密码不正确。';

  @override
  String get errEmailTaken => '该邮箱已注册账号。';

  @override
  String get errTooManyAttempts => '尝试次数过多，请几分钟后再试。';

  @override
  String get errNetwork => '无法连接服务器，请检查网络后重试。';

  @override
  String get errAccountLocked => '该账号已被锁定。';

  @override
  String get errEmailInvalid => '请输入有效的邮箱地址。';

  @override
  String get errPasswordShort => '密码至少需要 8 个字符。';

  @override
  String get errNameRequired => '请输入姓名。';

  @override
  String get errGoogleNotConfigured => '尚未配置 Google 登录。';

  @override
  String get errGoogleFailed => 'Google 登录失败，请重试。';
}
