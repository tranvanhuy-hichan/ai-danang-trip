// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'DanangTrip AI';

  @override
  String get slogan => 'Planifica con inteligencia – viaja mejor';

  @override
  String get navHome => 'Inicio';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navTrip => 'Viaje';

  @override
  String get navChat => 'Chat';

  @override
  String get navMe => 'Yo';

  @override
  String get logIn => 'Iniciar sesión';

  @override
  String get signUp => 'Registrarse';

  @override
  String get email => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get orDivider => 'o';

  @override
  String get tryWithoutAccount => 'Probar sin cuenta';

  @override
  String get chooseLanguage => 'Elegir idioma';

  @override
  String get language => 'Idioma';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get newTrip => 'Nuevo viaje';

  @override
  String get describeTrip => 'Describe tu viaje';

  @override
  String get describeHint =>
      'p. ej. 2 adultos + 1 niño pequeño, 3 días, 15 M VND, nos encantan el marisco y las playas';

  @override
  String get whoTravelling => '¿Quién viaja?';

  @override
  String get adults => 'Adultos';

  @override
  String get children => 'Niños';

  @override
  String get stroller => 'Cochecito';

  @override
  String get whenAndBudget => 'Fechas y presupuesto';

  @override
  String get startDate => 'Fecha de inicio';

  @override
  String get endDate => 'Fecha de fin';

  @override
  String get budgetTotal => 'Presupuesto total (VND)';

  @override
  String get interests => 'Intereses';

  @override
  String get pace => 'Ritmo';

  @override
  String get paceRelaxed => 'Tranquilo';

  @override
  String get paceNormal => 'Normal';

  @override
  String get paceBusy => 'Intenso';

  @override
  String get confirm => 'Confirmar';

  @override
  String get createPlan => 'Crear plan';

  @override
  String get next => 'Siguiente';

  @override
  String get back => 'Atrás';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get retry => 'Reintentar';

  @override
  String get loading => 'Cargando…';

  @override
  String get interestFood => 'Gastronomía';

  @override
  String get interestBeach => 'Playa';

  @override
  String get interestCulture => 'Cultura';

  @override
  String get interestHistory => 'Historia';

  @override
  String get interestNature => 'Naturaleza';

  @override
  String get interestNightlife => 'Vida nocturna';

  @override
  String get interestShopping => 'Compras';

  @override
  String get interestRelax => 'Relax';

  @override
  String stepOf(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String dayN(int n) {
    return 'Día $n';
  }

  @override
  String daysCount(int count) {
    return '$count días';
  }

  @override
  String get yourTrips => 'Tus viajes';

  @override
  String get noTrips => 'Aún no hay viajes';

  @override
  String get suggestedForYou => 'Sugerencias para ti';

  @override
  String get askGuideHint => 'Pregunta al guía local…';

  @override
  String get send => 'Enviar';

  @override
  String get localGuide => 'Guía local';

  @override
  String get sponsored => 'Patrocinado';

  @override
  String get verifiedLocal => 'Local verificado';

  @override
  String get estimatedCost => 'Costo estimado';

  @override
  String get whyThisPlace => 'Por qué este lugar';

  @override
  String get tripSummary => 'Resumen del viaje';

  @override
  String get aiGeneratedNote =>
      'Los planes los redacta la IA. Puedes editar todo.';

  @override
  String get guestMode => 'Modo invitado';

  @override
  String get welcome => 'Bienvenido';

  @override
  String get mockDataNote =>
      'Datos de demostración – aún sin conexión al servidor';

  @override
  String get errorGeneric => 'Algo salió mal';

  @override
  String get addToTrip => 'Añadir al viaje';

  @override
  String get saved => 'Guardado';

  @override
  String get homeGreeting => '¡Hola!';

  @override
  String get homeSubtitle => '¡Exploremos Da Nang juntos!';

  @override
  String get searchHint => 'Buscar lugares…';

  @override
  String get seeMore => 'Ver más';

  @override
  String get filterAll => 'Todo';

  @override
  String get photoCredits => 'Créditos de fotos';

  @override
  String get fullName => 'Nombre completo';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get iAmA => 'Soy…';

  @override
  String get roleTourist => 'Viajero';

  @override
  String get roleMerchant => 'Socio comercial';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get termsNote =>
      'Al continuar aceptas los Términos del servicio y la Política de privacidad.';

  @override
  String get continueWithApple => 'Continuar con Apple';

  @override
  String get roleTouristHint => 'Planifica y explora';

  @override
  String get roleMerchantHint => 'Registra tu negocio';

  @override
  String get errInvalidCredentials => 'Correo o contraseña incorrectos.';

  @override
  String get errEmailTaken => 'Ya existe una cuenta con este correo.';

  @override
  String get errTooManyAttempts =>
      'Demasiados intentos. Inténtalo de nuevo en unos minutos.';

  @override
  String get errNetwork =>
      'No se puede conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get errAccountLocked => 'Esta cuenta está bloqueada.';

  @override
  String get errEmailInvalid => 'Introduce un correo válido.';

  @override
  String get errPasswordShort =>
      'La contraseña debe tener al menos 8 caracteres.';

  @override
  String get errNameRequired => 'Introduce tu nombre.';

  @override
  String get errGoogleNotConfigured =>
      'El inicio de sesión con Google aún no está configurado.';

  @override
  String get errGoogleFailed =>
      'Error al iniciar sesión con Google. Inténtalo de nuevo.';
}
