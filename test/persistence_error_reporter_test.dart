import 'package:asbahani/data/persistence_error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows a save failure once until the next successful write', () async {
    final messages = <String>[];
    final reporter = PersistenceErrorReporter(show: messages.add);

    Future<void> fail() async => throw StateError('storage unavailable');

    expect(await reporter.run('page', 'failed to save', fail), isFalse);
    expect(await reporter.run('page', 'failed to save', fail), isFalse);
    expect(messages, ['failed to save']);

    expect(await reporter.run('page', 'failed to save', () async {}), isTrue);
    expect(await reporter.run('page', 'failed to save', fail), isFalse);
    expect(messages, ['failed to save', 'failed to save']);
  });

  test('tracks different save keys independently', () async {
    final messages = <String>[];
    final reporter = PersistenceErrorReporter(show: messages.add);

    await reporter.run('page', 'page failed', () async => throw StateError('x'));
    await reporter.run('tab', 'tab failed', () async => throw StateError('x'));

    expect(messages, ['page failed', 'tab failed']);
  });
}
