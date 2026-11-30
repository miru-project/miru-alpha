import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:grpc/protos.dart' show DebugInfo;
import 'package:miru_alpha/miru_core/grpc_failure.dart';

// Regression coverage for the "everything is Unknown / code 4" reports: the
// server now names the failing operation and carries a Go stack, and the UI has
// to surface both instead of showing a bare message.

void main() {
  group('GrpcFailure', () {
    test('keeps the code and prefers the server message as headline', () {
      final f = GrpcFailure.from(
        const GrpcError.internal(
          '/miru.ExtensionService/Detail: extension code 500: no extension '
          'runtime found for package "foo.bar"',
        ),
      );

      expect(f.code, StatusCode.internal);
      expect(f.codeName, 'INTERNAL');
      expect(f.title, 'INTERNAL (13)');
      expect(f.headline, contains('no extension runtime found'));
      expect(f.headline, contains('foo.bar'));
    });

    test('flattens DebugInfo details into details and stack', () {
      final f = GrpcFailure.from(
        GrpcError.custom(
          StatusCode.internal,
          '/miru.ExtensionService/Search: handler panicked: boom',
          [
            DebugInfo(
              detail: '/miru.ExtensionService/Search: handler panicked: boom',
              stackEntries: ['pkg/grpc.(*MiruCoreServer).Search', '/x.go:16'],
            ),
          ],
        ),
      );

      expect(f.headline, contains('handler panicked'));
      expect(f.stackLines, contains('/x.go:16'));
      // The detail duplicates the headline, so it is not repeated in the body.
      expect(f.details, isNot(contains('handler panicked')));
    });

    test('falls back to the parser stack for non-gRPC errors', () {
      final f = GrpcFailure.from(
        StateError('isolate died'),
        StackTrace.fromString('#0 main (file:///a.dart:1:1)'),
      );

      expect(f.codeName, 'non-grpc');
      expect(f.headline, contains('isolate died'));
      expect(f.stackLines, isNotEmpty);
    });

    test('fullReport carries code, headline and stack for a bug report', () {
      final f = GrpcFailure.from(
        GrpcError.custom(StatusCode.notFound, 'detail nonexistent.ext', [
          DebugInfo(
            detail: 'detail nonexistent.ext',
            stackEntries: ['pkg/grpc.(*MiruCoreServer).Detail'],
          ),
        ]),
      );

      final report = f.fullReport;
      expect(report, contains('gRPC 5 (NOT_FOUND)'));
      expect(report, contains('detail nonexistent.ext'));
      expect(report, contains('MiruCoreServer).Detail'));
    });
  });
}
