// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'Plan Smart – Travel Better';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navTrip => 'Trip';

  @override
  String get navChat => 'Chat';

  @override
  String get navMe => 'Me';

  @override
  String get logIn => 'Log in';

  @override
  String get signUp => 'Sign up';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get tryWithoutAccount => 'Try without account';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get language => 'Language';

  @override
  String get logout => 'Log out';

  @override
  String get newTrip => 'New trip';

  @override
  String get describeTrip => 'Describe your trip';

  @override
  String get describeHint =>
      'e.g. 2 adults + 1 toddler, 3 days, 15M VND, love seafood and beaches';

  @override
  String get whoTravelling => 'Who\'s travelling?';

  @override
  String get adults => 'Adults';

  @override
  String get children => 'Children';

  @override
  String get stroller => 'Stroller';

  @override
  String get whenAndBudget => 'When & budget';

  @override
  String get startDate => 'Start date';

  @override
  String get endDate => 'End date';

  @override
  String get budgetTotal => 'Total budget (VND)';

  @override
  String get interests => 'Interests';

  @override
  String get pace => 'Pace';

  @override
  String get paceRelaxed => 'Relaxed';

  @override
  String get paceNormal => 'Normal';

  @override
  String get paceBusy => 'Busy';

  @override
  String get confirm => 'Confirm';

  @override
  String get createPlan => 'Create plan';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading…';

  @override
  String get interestFood => 'Food';

  @override
  String get interestBeach => 'Beach';

  @override
  String get interestCulture => 'Culture';

  @override
  String get interestHistory => 'History';

  @override
  String get interestNature => 'Nature';

  @override
  String get interestNightlife => 'Nightlife';

  @override
  String get interestShopping => 'Shopping';

  @override
  String get interestRelax => 'Relaxation';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String dayN(int n) {
    return 'Day $n';
  }

  @override
  String daysCount(int count) {
    return '$count days';
  }

  @override
  String get yourTrips => 'Your trips';

  @override
  String get noTrips => 'No trips yet';

  @override
  String get suggestedForYou => 'Suggested for you';

  @override
  String get askGuideHint => 'Ask the local guide…';

  @override
  String get send => 'Send';

  @override
  String get localGuide => 'Local guide';

  @override
  String get sponsored => 'Sponsored';

  @override
  String get verifiedLocal => 'Verified local';

  @override
  String get estimatedCost => 'Estimated cost';

  @override
  String get whyThisPlace => 'Why this place';

  @override
  String get tripSummary => 'Trip summary';

  @override
  String get aiGeneratedNote =>
      'Plans are drafted by AI. You can edit anything.';

  @override
  String get guestMode => 'Guest mode';

  @override
  String get welcome => 'Welcome';

  @override
  String get mockDataNote => 'Demo data – not connected to the server yet';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get addToTrip => 'Add to trip';

  @override
  String get saved => 'Saved';

  @override
  String get homeGreeting => 'Hello!';

  @override
  String get homeSubtitle => 'Let\'s explore Da Nang together!';

  @override
  String get searchHint => 'Search places…';

  @override
  String get seeMore => 'See more';

  @override
  String get filterAll => 'All';

  @override
  String get photoCredits => 'Photo credits';

  @override
  String get fullName => 'Full name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get iAmA => 'I am a…';

  @override
  String get roleTourist => 'Traveler';

  @override
  String get roleMerchant => 'Business partner';

  @override
  String get createAccount => 'Create account';

  @override
  String get termsNote =>
      'By continuing you agree to our Terms of Service and Privacy Policy.';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get roleTouristHint => 'Plan trips and explore';

  @override
  String get roleMerchantHint => 'List your place';

  @override
  String get errInvalidCredentials => 'Incorrect email or password.';

  @override
  String get errEmailTaken => 'An account with this email already exists.';

  @override
  String get errTooManyAttempts =>
      'Too many attempts. Please try again in a few minutes.';

  @override
  String get errNetwork =>
      'Can\'t reach the server. Check your connection and try again.';

  @override
  String get errAccountLocked => 'This account has been locked.';

  @override
  String get errEmailInvalid => 'Enter a valid email address.';

  @override
  String get errPasswordShort => 'Password must be at least 8 characters.';

  @override
  String get errNameRequired => 'Please enter your name.';

  @override
  String get errGoogleNotConfigured => 'Google sign-in isn\'t set up yet.';

  @override
  String get errGoogleFailed => 'Google sign-in failed. Please try again.';
}
