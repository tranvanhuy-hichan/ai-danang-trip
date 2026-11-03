// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'Klug planen – besser reisen';

  @override
  String get navHome => 'Start';

  @override
  String get navExplore => 'Entdecken';

  @override
  String get navTrip => 'Reise';

  @override
  String get navChat => 'Chat';

  @override
  String get navMe => 'Ich';

  @override
  String get logIn => 'Anmelden';

  @override
  String get signUp => 'Registrieren';

  @override
  String get email => 'E-Mail';

  @override
  String get password => 'Passwort';

  @override
  String get continueWithGoogle => 'Weiter mit Google';

  @override
  String get orDivider => 'oder';

  @override
  String get tryWithoutAccount => 'Ohne Konto testen';

  @override
  String get chooseLanguage => 'Sprache wählen';

  @override
  String get language => 'Sprache';

  @override
  String get logout => 'Abmelden';

  @override
  String get newTrip => 'Neue Reise';

  @override
  String get describeTrip => 'Beschreiben Sie Ihre Reise';

  @override
  String get describeHint =>
      'z. B. 2 Erwachsene + 1 Kleinkind, 3 Tage, 15 Mio. VND, lieben Meeresfrüchte und Strände';

  @override
  String get whoTravelling => 'Wer reist?';

  @override
  String get adults => 'Erwachsene';

  @override
  String get children => 'Kinder';

  @override
  String get stroller => 'Kinderwagen';

  @override
  String get whenAndBudget => 'Zeitraum & Budget';

  @override
  String get startDate => 'Startdatum';

  @override
  String get endDate => 'Enddatum';

  @override
  String get budgetTotal => 'Gesamtbudget (VND)';

  @override
  String get interests => 'Interessen';

  @override
  String get pace => 'Tempo';

  @override
  String get paceRelaxed => 'Entspannt';

  @override
  String get paceNormal => 'Normal';

  @override
  String get paceBusy => 'Straff';

  @override
  String get confirm => 'Bestätigen';

  @override
  String get createPlan => 'Plan erstellen';

  @override
  String get next => 'Weiter';

  @override
  String get back => 'Zurück';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get loading => 'Wird geladen…';

  @override
  String get interestFood => 'Essen';

  @override
  String get interestBeach => 'Strand';

  @override
  String get interestCulture => 'Kultur';

  @override
  String get interestHistory => 'Geschichte';

  @override
  String get interestNature => 'Natur';

  @override
  String get interestNightlife => 'Nachtleben';

  @override
  String get interestShopping => 'Shopping';

  @override
  String get interestRelax => 'Entspannung';

  @override
  String stepOf(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String dayN(int n) {
    return 'Tag $n';
  }

  @override
  String daysCount(int count) {
    return '$count Tage';
  }

  @override
  String get yourTrips => 'Ihre Reisen';

  @override
  String get noTrips => 'Noch keine Reisen';

  @override
  String get suggestedForYou => 'Für Sie vorgeschlagen';

  @override
  String get askGuideHint => 'Fragen Sie den lokalen Guide…';

  @override
  String get send => 'Senden';

  @override
  String get localGuide => 'Lokaler Guide';

  @override
  String get sponsored => 'Gesponsert';

  @override
  String get verifiedLocal => 'Geprüfter Anbieter';

  @override
  String get estimatedCost => 'Geschätzte Kosten';

  @override
  String get whyThisPlace => 'Warum dieser Ort';

  @override
  String get tripSummary => 'Reiseübersicht';

  @override
  String get aiGeneratedNote =>
      'Pläne werden von der KI entworfen. Sie können alles ändern.';

  @override
  String get guestMode => 'Gastmodus';

  @override
  String get welcome => 'Willkommen';

  @override
  String get mockDataNote => 'Demodaten – noch nicht mit dem Server verbunden';

  @override
  String get errorGeneric => 'Etwas ist schiefgelaufen';

  @override
  String get addToTrip => 'Zur Reise hinzufügen';

  @override
  String get saved => 'Gespeichert';

  @override
  String get homeGreeting => 'Hallo!';

  @override
  String get homeSubtitle => 'Entdecken wir gemeinsam Da Nang!';

  @override
  String get searchHint => 'Orte suchen…';

  @override
  String get seeMore => 'Mehr anzeigen';

  @override
  String get filterAll => 'Alle';

  @override
  String get photoCredits => 'Bildnachweise';

  @override
  String get fullName => 'Vollständiger Name';

  @override
  String get forgotPassword => 'Passwort vergessen?';

  @override
  String get iAmA => 'Ich bin…';

  @override
  String get roleTourist => 'Reisender';

  @override
  String get roleMerchant => 'Geschäftspartner';

  @override
  String get createAccount => 'Konto erstellen';

  @override
  String get termsNote =>
      'Mit dem Fortfahren stimmen Sie den Nutzungsbedingungen und der Datenschutzerklärung zu.';

  @override
  String get continueWithApple => 'Weiter mit Apple';

  @override
  String get roleTouristHint => 'Reisen planen & entdecken';

  @override
  String get roleMerchantHint => 'Ihren Betrieb eintragen';

  @override
  String get errInvalidCredentials => 'E-Mail oder Passwort ist falsch.';

  @override
  String get errEmailTaken => 'Mit dieser E-Mail existiert bereits ein Konto.';

  @override
  String get errTooManyAttempts =>
      'Zu viele Versuche. Bitte in einigen Minuten erneut versuchen.';

  @override
  String get errNetwork =>
      'Server nicht erreichbar. Verbindung prüfen und erneut versuchen.';

  @override
  String get errAccountLocked => 'Dieses Konto ist gesperrt.';

  @override
  String get errEmailInvalid => 'Bitte eine gültige E-Mail-Adresse eingeben.';

  @override
  String get errPasswordShort =>
      'Das Passwort muss mindestens 8 Zeichen lang sein.';

  @override
  String get errNameRequired => 'Bitte Namen eingeben.';

  @override
  String get errGoogleNotConfigured =>
      'Google-Anmeldung ist noch nicht eingerichtet.';

  @override
  String get errGoogleFailed =>
      'Google-Anmeldung fehlgeschlagen. Bitte erneut versuchen.';
}
