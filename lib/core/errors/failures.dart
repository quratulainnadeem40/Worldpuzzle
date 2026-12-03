sealed class AppFailure {
  final String message;
  final String? code;

  const AppFailure(this.message, {this.code});
}

final class LocalStorageFailure extends AppFailure {
  const LocalStorageFailure(super.message, {super.code});
}

final class PuzzleStateFailure extends AppFailure {
  const PuzzleStateFailure(super.message, {super.code});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code});
}