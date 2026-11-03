// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'Planifiez malin – voyagez mieux';

  @override
  String get navHome => 'Accueil';

  @override
  String get navExplore => 'Explorer';

  @override
  String get navTrip => 'Voyage';

  @override
  String get navChat => 'Chat';

  @override
  String get navMe => 'Moi';

  @override
  String get logIn => 'Se connecter';

  @override
  String get signUp => 'S\'inscrire';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get orDivider => 'ou';

  @override
  String get tryWithoutAccount => 'Essayer sans compte';

  @override
  String get chooseLanguage => 'Choisir la langue';

  @override
  String get language => 'Langue';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get newTrip => 'Nouveau voyage';

  @override
  String get describeTrip => 'Décrivez votre voyage';

  @override
  String get describeHint =>
      'p. ex. 2 adultes + 1 tout-petit, 3 jours, 15 M VND, on adore les fruits de mer et les plages';

  @override
  String get whoTravelling => 'Qui voyage ?';

  @override
  String get adults => 'Adultes';

  @override
  String get children => 'Enfants';

  @override
  String get stroller => 'Poussette';

  @override
  String get whenAndBudget => 'Dates et budget';

  @override
  String get startDate => 'Date de début';

  @override
  String get endDate => 'Date de fin';

  @override
  String get budgetTotal => 'Budget total (VND)';

  @override
  String get interests => 'Centres d\'intérêt';

  @override
  String get pace => 'Rythme';

  @override
  String get paceRelaxed => 'Détendu';

  @override
  String get paceNormal => 'Normal';

  @override
  String get paceBusy => 'Intense';

  @override
  String get confirm => 'Confirmer';

  @override
  String get createPlan => 'Créer le programme';

  @override
  String get next => 'Suivant';

  @override
  String get back => 'Retour';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get retry => 'Réessayer';

  @override
  String get loading => 'Chargement…';

  @override
  String get interestFood => 'Gastronomie';

  @override
  String get interestBeach => 'Plage';

  @override
  String get interestCulture => 'Culture';

  @override
  String get interestHistory => 'Histoire';

  @override
  String get interestNature => 'Nature';

  @override
  String get interestNightlife => 'Vie nocturne';

  @override
  String get interestShopping => 'Shopping';

  @override
  String get interestRelax => 'Détente';

  @override
  String stepOf(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String dayN(int n) {
    return 'Jour $n';
  }

  @override
  String daysCount(int count) {
    return '$count jours';
  }

  @override
  String get yourTrips => 'Vos voyages';

  @override
  String get noTrips => 'Aucun voyage pour l\'instant';

  @override
  String get suggestedForYou => 'Suggestions pour vous';

  @override
  String get askGuideHint => 'Demandez au guide local…';

  @override
  String get send => 'Envoyer';

  @override
  String get localGuide => 'Guide local';

  @override
  String get sponsored => 'Sponsorisé';

  @override
  String get verifiedLocal => 'Local vérifié';

  @override
  String get estimatedCost => 'Coût estimé';

  @override
  String get whyThisPlace => 'Pourquoi ce lieu';

  @override
  String get tripSummary => 'Résumé du voyage';

  @override
  String get aiGeneratedNote =>
      'Le programme est rédigé par l\'IA. Vous pouvez tout modifier.';

  @override
  String get guestMode => 'Mode invité';

  @override
  String get welcome => 'Bienvenue';

  @override
  String get mockDataNote => 'Données de démo – pas encore connecté au serveur';

  @override
  String get errorGeneric => 'Une erreur s\'est produite';

  @override
  String get addToTrip => 'Ajouter au voyage';

  @override
  String get saved => 'Enregistré';

  @override
  String get homeGreeting => 'Bonjour !';

  @override
  String get homeSubtitle => 'Explorons Da Nang ensemble !';

  @override
  String get searchHint => 'Rechercher un lieu…';

  @override
  String get seeMore => 'Voir plus';

  @override
  String get filterAll => 'Tout';

  @override
  String get photoCredits => 'Crédits photo';

  @override
  String get fullName => 'Nom complet';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get iAmA => 'Je suis…';

  @override
  String get roleTourist => 'Voyageur';

  @override
  String get roleMerchant => 'Partenaire professionnel';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get termsNote =>
      'En continuant, vous acceptez nos Conditions d\'utilisation et notre Politique de confidentialité.';

  @override
  String get continueWithApple => 'Continuer avec Apple';

  @override
  String get roleTouristHint => 'Planifiez et explorez';

  @override
  String get roleMerchantHint => 'Référencez votre établissement';

  @override
  String get errInvalidCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get errEmailTaken => 'Un compte existe déjà avec cet e-mail.';

  @override
  String get errTooManyAttempts =>
      'Trop de tentatives. Réessayez dans quelques minutes.';

  @override
  String get errNetwork =>
      'Impossible de joindre le serveur. Vérifiez votre connexion et réessayez.';

  @override
  String get errAccountLocked => 'Ce compte est verrouillé.';

  @override
  String get errEmailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get errPasswordShort =>
      'Le mot de passe doit contenir au moins 8 caractères.';

  @override
  String get errNameRequired => 'Veuillez saisir votre nom.';

  @override
  String get errGoogleNotConfigured =>
      'La connexion Google n\'est pas encore configurée.';

  @override
  String get errGoogleFailed =>
      'Échec de la connexion Google. Veuillez réessayer.';
}
