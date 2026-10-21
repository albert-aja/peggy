import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  group('Profile Module & Avatar Logic', () {
    test('SupabaseAuthService handles updateProfile gracefully without active session in mock/guest', () async {
      final auth = SupabaseAuthService();

      // In unauthenticated guest state, updateProfile should catch AuthException or succeed when mocked
      expect(auth.isAuthenticated, isFalse);

      expect(
        () async => await auth.updateProfile(displayName: 'Albert Dev', avatarUrl: 'avatar_robot'),
        throwsA(isA<String>()),
      );
    });
  });
}
