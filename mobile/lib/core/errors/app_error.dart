import '../enums/error_key.dart';

abstract class AppError implements Exception {
  final ErrorKey key;
  final String? rawMessage;
  const AppError(this.key, {this.rawMessage});
}

// 🔐 Auth
class EmailAlreadyExistsError extends AppError {
  const EmailAlreadyExistsError() : super(ErrorKey.emailAlreadyExists);
}

class InvalidCredentialsError extends AppError {
  const InvalidCredentialsError() : super(ErrorKey.invalidCredentials);
}

// 🗄️ Database
class DatabaseError extends AppError {
  const DatabaseError(super.message);
}

// 🌐 API
class NetworkError extends AppError {
  const NetworkError() : super(ErrorKey.networkError);
}

class ServerError extends AppError {
  const ServerError() : super(ErrorKey.serverError);
}

// ❓ Fallback
class UnknownError extends AppError {
  const UnknownError({String? rawMessage})
      : super(ErrorKey.unknown, rawMessage: rawMessage);
}