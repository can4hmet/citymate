import 'package:citymate/features/auth/domain/auth_failure.dart';

/// The only place a failure becomes a sentence a person reads.
///
/// Centralised so the enumeration-safety rule cannot be undone by one
/// screen being helpful. [InvalidCredentialsFailure] must read the same
/// whether the address exists or not, so the wording names neither field:
/// "e-posta veya şifre hatalı", never "şifre hatalı".
///
/// [UnexpectedFailure] carries a short code for support to quote. The code
/// is ours, never the server's message — §1.7 keeps server detail and
/// personal data out of anything a user or a log can see.
String authFailureMessage(AuthFailure failure) => switch (failure) {
  InvalidCredentialsFailure() =>
    'E-posta veya şifre hatalı. Lütfen kontrol edip tekrar deneyin.',
  EmailNotConfirmedFailure() =>
    'Bu e-posta adresi henüz doğrulanmamış. Size gönderdiğimiz kodu girin.',
  InvalidCodeFailure() =>
    'Kod hatalı ya da süresi dolmuş. Yeni bir kod isteyebilirsiniz.',
  // The advice names the one method that always works. An earlier version
  // offered "e-posta veya telefon", which on the phone screen recommended
  // the thing that had just failed.
  ProviderUnavailableFailure(:final provider) =>
    '$provider ile giriş şu anda kullanılamıyor. E-posta ve şifrenizle '
        'devam edebilirsiniz.',
  EmailAlreadyRegisteredFailure() =>
    'Bu e-posta adresiyle bir hesap zaten var. Giriş yapabilir ya da '
        'şifrenizi sıfırlayabilirsiniz.',
  InvalidEmailFailure() =>
    'Bu e-posta adresi geçerli görünmüyor. Yazdığınızı kontrol edin.',
  WeakPasswordFailure() =>
    'Bu şifre yeterince güçlü değil. Aşağıdaki kuralların hepsini '
        'karşıladığından emin olun.',
  RateLimitedFailure(:final retryAfter) =>
    retryAfter == null
        ? 'Çok fazla deneme yapıldı. Lütfen bir süre sonra tekrar deneyin.'
        : 'Çok fazla deneme yapıldı. ${_humanize(retryAfter)} sonra tekrar '
              'deneyebilirsiniz.',
  NetworkFailure() =>
    'İnternet bağlantısı kurulamadı. Bağlantınızı kontrol edip tekrar '
        'deneyin.',
  UnexpectedFailure(:final detail) =>
    'Beklenmeyen bir sorun oluştu. Sorun sürerse destek ekibine şu kodu '
        'iletin: $detail',
};

String _humanize(Duration duration) {
  if (duration.inMinutes >= 1) return '${duration.inMinutes} dakika';
  return '${duration.inSeconds} saniye';
}
