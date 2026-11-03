// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'Планируйте с умом – путешествуйте лучше';

  @override
  String get navHome => 'Главная';

  @override
  String get navExplore => 'Обзор';

  @override
  String get navTrip => 'Поездка';

  @override
  String get navChat => 'Чат';

  @override
  String get navMe => 'Профиль';

  @override
  String get logIn => 'Войти';

  @override
  String get signUp => 'Регистрация';

  @override
  String get email => 'Эл. почта';

  @override
  String get password => 'Пароль';

  @override
  String get continueWithGoogle => 'Продолжить через Google';

  @override
  String get orDivider => 'или';

  @override
  String get tryWithoutAccount => 'Попробовать без аккаунта';

  @override
  String get chooseLanguage => 'Выберите язык';

  @override
  String get language => 'Язык';

  @override
  String get logout => 'Выйти';

  @override
  String get newTrip => 'Новая поездка';

  @override
  String get describeTrip => 'Опишите вашу поездку';

  @override
  String get describeHint =>
      'напр. 2 взрослых + 1 малыш, 3 дня, 15 млн донгов, любим морепродукты и пляжи';

  @override
  String get whoTravelling => 'Кто едет?';

  @override
  String get adults => 'Взрослые';

  @override
  String get children => 'Дети';

  @override
  String get stroller => 'Коляска';

  @override
  String get whenAndBudget => 'Даты и бюджет';

  @override
  String get startDate => 'Дата начала';

  @override
  String get endDate => 'Дата окончания';

  @override
  String get budgetTotal => 'Общий бюджет (VND)';

  @override
  String get interests => 'Интересы';

  @override
  String get pace => 'Темп';

  @override
  String get paceRelaxed => 'Спокойный';

  @override
  String get paceNormal => 'Средний';

  @override
  String get paceBusy => 'Насыщенный';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get createPlan => 'Составить план';

  @override
  String get next => 'Далее';

  @override
  String get back => 'Назад';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get retry => 'Повторить';

  @override
  String get loading => 'Загрузка…';

  @override
  String get interestFood => 'Еда';

  @override
  String get interestBeach => 'Пляж';

  @override
  String get interestCulture => 'Культура';

  @override
  String get interestHistory => 'История';

  @override
  String get interestNature => 'Природа';

  @override
  String get interestNightlife => 'Ночная жизнь';

  @override
  String get interestShopping => 'Шопинг';

  @override
  String get interestRelax => 'Отдых';

  @override
  String stepOf(int current, int total) {
    return 'Шаг $current из $total';
  }

  @override
  String dayN(int n) {
    return 'День $n';
  }

  @override
  String daysCount(int count) {
    return '$count дн.';
  }

  @override
  String get yourTrips => 'Ваши поездки';

  @override
  String get noTrips => 'Поездок пока нет';

  @override
  String get suggestedForYou => 'Для вас';

  @override
  String get askGuideHint => 'Спросите местного гида…';

  @override
  String get send => 'Отправить';

  @override
  String get localGuide => 'Местный гид';

  @override
  String get sponsored => 'Реклама';

  @override
  String get verifiedLocal => 'Проверенное местное';

  @override
  String get estimatedCost => 'Ориентировочная стоимость';

  @override
  String get whyThisPlace => 'Почему это место';

  @override
  String get tripSummary => 'Сводка поездки';

  @override
  String get aiGeneratedNote => 'План составлен ИИ. Вы можете изменить всё.';

  @override
  String get guestMode => 'Гостевой режим';

  @override
  String get welcome => 'Добро пожаловать';

  @override
  String get mockDataNote => 'Демо-данные – сервер пока не подключён';

  @override
  String get errorGeneric => 'Что-то пошло не так';

  @override
  String get addToTrip => 'Добавить в поездку';

  @override
  String get saved => 'Сохранено';

  @override
  String get homeGreeting => 'Привет!';

  @override
  String get homeSubtitle => 'Давайте исследовать Дананг вместе!';

  @override
  String get searchHint => 'Поиск мест…';

  @override
  String get seeMore => 'Ещё';

  @override
  String get filterAll => 'Все';

  @override
  String get photoCredits => 'Источники фото';

  @override
  String get fullName => 'Имя и фамилия';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get iAmA => 'Я…';

  @override
  String get roleTourist => 'Путешественник';

  @override
  String get roleMerchant => 'Бизнес-партнёр';

  @override
  String get createAccount => 'Создать аккаунт';

  @override
  String get termsNote =>
      'Продолжая, вы принимаете Условия использования и Политику конфиденциальности.';

  @override
  String get continueWithApple => 'Продолжить через Apple';

  @override
  String get roleTouristHint => 'Планируйте поездки';

  @override
  String get roleMerchantHint => 'Разместите своё заведение';

  @override
  String get errInvalidCredentials => 'Неверный адрес эл. почты или пароль.';

  @override
  String get errEmailTaken => 'Аккаунт с этой почтой уже существует.';

  @override
  String get errTooManyAttempts =>
      'Слишком много попыток. Повторите через несколько минут.';

  @override
  String get errNetwork =>
      'Нет связи с сервером. Проверьте подключение и повторите.';

  @override
  String get errAccountLocked => 'Этот аккаунт заблокирован.';

  @override
  String get errEmailInvalid => 'Введите корректный адрес эл. почты.';

  @override
  String get errPasswordShort => 'Пароль должен содержать не менее 8 символов.';

  @override
  String get errNameRequired => 'Введите имя.';

  @override
  String get errGoogleNotConfigured => 'Вход через Google ещё не настроен.';

  @override
  String get errGoogleFailed =>
      'Не удалось войти через Google. Повторите попытку.';
}
