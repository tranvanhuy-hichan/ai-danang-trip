// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => '賢く計画、もっと良い旅を';

  @override
  String get navHome => 'ホーム';

  @override
  String get navExplore => '探す';

  @override
  String get navTrip => '旅程';

  @override
  String get navChat => 'チャット';

  @override
  String get navMe => 'マイページ';

  @override
  String get logIn => 'ログイン';

  @override
  String get signUp => '新規登録';

  @override
  String get email => 'メールアドレス';

  @override
  String get password => 'パスワード';

  @override
  String get continueWithGoogle => 'Google で続ける';

  @override
  String get orDivider => 'または';

  @override
  String get tryWithoutAccount => 'アカウントなしで試す';

  @override
  String get chooseLanguage => '言語を選択';

  @override
  String get language => '言語';

  @override
  String get logout => 'ログアウト';

  @override
  String get newTrip => '新しい旅行';

  @override
  String get describeTrip => '旅行について教えてください';

  @override
  String get describeHint => '例：大人2人＋幼児1人、3日間、予算1,500万ドン、シーフードとビーチが好き';

  @override
  String get whoTravelling => '誰と旅行しますか？';

  @override
  String get adults => '大人';

  @override
  String get children => '子供';

  @override
  String get stroller => 'ベビーカー';

  @override
  String get whenAndBudget => '日程と予算';

  @override
  String get startDate => '開始日';

  @override
  String get endDate => '終了日';

  @override
  String get budgetTotal => '総予算 (VND)';

  @override
  String get interests => '興味';

  @override
  String get pace => 'ペース';

  @override
  String get paceRelaxed => 'ゆったり';

  @override
  String get paceNormal => '普通';

  @override
  String get paceBusy => 'ぎっしり';

  @override
  String get confirm => '確認';

  @override
  String get createPlan => 'プランを作成';

  @override
  String get next => '次へ';

  @override
  String get back => '戻る';

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String get retry => '再試行';

  @override
  String get loading => '読み込み中…';

  @override
  String get interestFood => 'グルメ';

  @override
  String get interestBeach => 'ビーチ';

  @override
  String get interestCulture => '文化';

  @override
  String get interestHistory => '歴史';

  @override
  String get interestNature => '自然';

  @override
  String get interestNightlife => 'ナイトライフ';

  @override
  String get interestShopping => 'ショッピング';

  @override
  String get interestRelax => 'リラックス';

  @override
  String stepOf(int current, int total) {
    return 'ステップ $current/$total';
  }

  @override
  String dayN(int n) {
    return '$n日目';
  }

  @override
  String daysCount(int count) {
    return '$count日間';
  }

  @override
  String get yourTrips => 'あなたの旅行';

  @override
  String get noTrips => '旅行はまだありません';

  @override
  String get suggestedForYou => 'おすすめ';

  @override
  String get askGuideHint => '現地ガイドに聞く…';

  @override
  String get send => '送信';

  @override
  String get localGuide => '現地ガイド';

  @override
  String get sponsored => '広告';

  @override
  String get verifiedLocal => '認証済みローカル';

  @override
  String get estimatedCost => '概算費用';

  @override
  String get whyThisPlace => 'おすすめの理由';

  @override
  String get tripSummary => '旅行の概要';

  @override
  String get aiGeneratedNote => 'プランはAIが下書きしました。自由に編集できます。';

  @override
  String get guestMode => 'ゲストモード';

  @override
  String get welcome => 'ようこそ';

  @override
  String get mockDataNote => 'デモデータ – サーバー未接続';

  @override
  String get errorGeneric => '問題が発生しました';

  @override
  String get addToTrip => '旅程に追加';

  @override
  String get saved => '保存済み';

  @override
  String get homeGreeting => 'こんにちは！';

  @override
  String get homeSubtitle => '一緒にダナンを探検しましょう！';

  @override
  String get searchHint => '場所を検索…';

  @override
  String get seeMore => 'もっと見る';

  @override
  String get filterAll => 'すべて';

  @override
  String get photoCredits => '写真クレジット';

  @override
  String get fullName => '氏名';

  @override
  String get forgotPassword => 'パスワードをお忘れですか？';

  @override
  String get iAmA => '私は…';

  @override
  String get roleTourist => '旅行者';

  @override
  String get roleMerchant => 'ビジネスパートナー';

  @override
  String get createAccount => 'アカウント作成';

  @override
  String get termsNote => '続行すると、利用規約とプライバシーポリシーに同意したことになります。';

  @override
  String get continueWithApple => 'Apple で続ける';

  @override
  String get roleTouristHint => '旅行を計画して探索';

  @override
  String get roleMerchantHint => 'お店・施設を登録';

  @override
  String get errInvalidCredentials => 'メールアドレスまたはパスワードが正しくありません。';

  @override
  String get errEmailTaken => 'このメールアドレスは既に登録されています。';

  @override
  String get errTooManyAttempts => '試行回数が多すぎます。しばらくしてからもう一度お試しください。';

  @override
  String get errNetwork => 'サーバーに接続できません。接続を確認してもう一度お試しください。';

  @override
  String get errAccountLocked => 'このアカウントはロックされています。';

  @override
  String get errEmailInvalid => '有効なメールアドレスを入力してください。';

  @override
  String get errPasswordShort => 'パスワードは8文字以上にしてください。';

  @override
  String get errNameRequired => 'お名前を入力してください。';

  @override
  String get errGoogleNotConfigured => 'Google ログインはまだ設定されていません。';

  @override
  String get errGoogleFailed => 'Google ログインに失敗しました。もう一度お試しください。';
}
