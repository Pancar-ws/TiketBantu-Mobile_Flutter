import 'package:flutter_test/flutter_test.dart';
import 'package:tiketbantu_flutter/core/constants/role.dart';
import 'package:tiketbantu_flutter/core/router/app_router.dart';

void main() {
  group('guardRoute', () {
    test('redirects unauthenticated user to /login for protected routes', () {
      expect(
        guardRoute(
          isLoggedIn: false,
          role: Role.pelapor,
          location: AppRoutes.feed,
        ),
        AppRoutes.login,
      );
      expect(
        guardRoute(
          isLoggedIn: false,
          role: Role.admin,
          location: AppRoutes.monitoring,
        ),
        AppRoutes.login,
      );
    });

    test('allows unauthenticated user to stay on /login and /register', () {
      expect(
        guardRoute(
          isLoggedIn: false,
          role: Role.pelapor,
          location: AppRoutes.login,
        ),
        isNull,
      );
      expect(
        guardRoute(
          isLoggedIn: false,
          role: Role.pelapor,
          location: AppRoutes.register,
        ),
        isNull,
      );
    });

    test('redirects authenticated user away from /login and /register', () {
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.pelapor,
          location: AppRoutes.login,
        ),
        AppRoutes.feed,
      );
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.agen,
          location: AppRoutes.register,
        ),
        AppRoutes.feed,
      );
    });

    test('blocks non-admin roles from admin routes', () {
      for (final role in [Role.pelapor, Role.agen]) {
        expect(
          guardRoute(
            isLoggedIn: true,
            role: role,
            location: AppRoutes.monitoring,
          ),
          AppRoutes.feed,
        );
        expect(
          guardRoute(
            isLoggedIn: true,
            role: role,
            location: AppRoutes.userManagement,
          ),
          AppRoutes.feed,
        );
      }
    });

    test('allows admin role to access admin routes', () {
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.admin,
          location: AppRoutes.monitoring,
        ),
        isNull,
      );
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.admin,
          location: AppRoutes.userManagement,
        ),
        isNull,
      );
    });

    test('blocks agen from /create-ticket but allows pelapor and admin', () {
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.agen,
          location: AppRoutes.createTicket,
        ),
        AppRoutes.feed,
      );
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.pelapor,
          location: AppRoutes.createTicket,
        ),
        isNull,
      );
      expect(
        guardRoute(
          isLoggedIn: true,
          role: Role.admin,
          location: AppRoutes.createTicket,
        ),
        isNull,
      );
    });

    test('formats ticketDetailPath properly', () {
      expect(AppRoutes.ticketDetailPath(42), '/ticket/42');
    });
  });
}
