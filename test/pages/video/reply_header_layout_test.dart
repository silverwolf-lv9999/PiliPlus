import 'package:PiliPlus/pages/video/reply/widgets/reply_header_layout.dart';
import 'package:PiliPlus/pages/video/reply/widgets/reply_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('reply header keeps decoration and author details in bounds', (
    tester,
  ) async {
    const avatarKey = ValueKey('avatar');
    const nameKey = ValueKey('name');
    const timeKey = ValueKey('time');
    const garbKey = ValueKey('garb');
    const numberKey = ValueKey('fan number');
    const messageKey = ValueKey('message');

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 216,
              child: ReplyLayout(
                header: ReplyHeaderLayout(
                  avatar: const SizedBox(key: avatarKey),
                  uname: const Text(
                    'Author with a very long name',
                    key: nameKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  ctime: const Text('Yesterday', key: timeKey, maxLines: 1),
                  garb: const SizedBox(key: garbKey, width: 180, height: 38),
                  fanNum: const Text('01234', key: numberKey),
                  toUserPage: () {},
                ),
                vote: null,
                message: const Text('Reply body', key: messageKey),
                pictures: null,
                actions: null,
                replies: null,
                divider: null,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final header = tester.getRect(find.byType(ReplyHeaderLayout));
    final garb = tester.getRect(find.byKey(garbKey));
    final fanNumber = tester.getRect(find.byKey(numberKey));
    final name = tester.getRect(find.byKey(nameKey));
    final time = tester.getRect(find.byKey(timeKey));
    expect(garb.left, greaterThanOrEqualTo(name.right));
    expect(tester.getRect(find.byKey(avatarKey)).overlaps(garb), isFalse);
    expect(fanNumber.left, greaterThanOrEqualTo(garb.left));
    expect(fanNumber.right, lessThanOrEqualTo(garb.right));
    expect(name.top, greaterThanOrEqualTo(header.top));
    expect(garb.top, greaterThanOrEqualTo(header.top));
    expect(time.bottom, lessThanOrEqualTo(header.bottom));
    expect(time.bottom, lessThan(tester.getTopLeft(find.byKey(messageKey)).dy));
  });
}
