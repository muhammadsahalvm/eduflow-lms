import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:eduflow_mobile/core/api_client.dart';
import 'package:eduflow_mobile/core/session.dart';
import 'package:eduflow_mobile/core/theme.dart';
import 'package:eduflow_mobile/screens/login_screen.dart';

void main() {
  testWidgets('password field receives focus while email is focused', (
    tester,
  ) async {
    final session = Session(ApiClient());
    await tester.pumpWidget(
      ChangeNotifierProvider<Session>.value(
        value: session,
        child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      ),
    );
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.tap(fields.at(0));
    await tester.pump();
    await tester.enterText(fields.at(0), 'admin@eduflow.app');
    await tester.pump();

    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(0))
          .focusNode
          .hasFocus,
      isTrue,
    );

    await tester.tap(fields.at(1));
    await tester.pump();

    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(1))
          .focusNode
          .hasFocus,
      isTrue,
    );
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(0))
          .focusNode
          .hasFocus,
      isFalse,
    );
  });
}
