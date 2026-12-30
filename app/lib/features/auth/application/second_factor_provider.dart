import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final secondFactorProvider = Provider<SecondFactorRepository>(
  (ref) => throw StateError('Missing second factor repository'),
);
