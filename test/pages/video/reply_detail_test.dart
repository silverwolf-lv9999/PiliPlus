import 'dart:io';

import 'package:PiliPlus/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Content, ReplyInfo;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:PiliPlus/pages/video/reply_reply/controller.dart';
import 'package:PiliPlus/pages/video/reply_reply/view.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late Directory dataDir;
  setUpAll(() async {
    dataDir = await Directory.systemTemp.createTemp('piliplus-reply-test-');
    Hive.init(dataDir.path);
    GStorage.setting = await Hive.openBox('setting');
    GStorage.localCache = await Hive.openBox('localCache');
    await GStorage.setting.putAll({
      SettingBoxKey.replyTreeEnabled: true,
      SettingBoxKey.horizontalScreen: false,
    });
  });

  tearDownAll(() async {
    await Hive.close();
    await dataDir.delete(recursive: true);
  });

  testWidgets('comment detail renders a supplied root and its replies', (
    tester,
  ) async {
    final root = ReplyInfo(
      id: Int64(10),
      content: Content(message: '首评'),
    );
    final reply = ReplyInfo(
      id: Int64(11),
      root: root.id,
      parent: root.id,
      content: Content(message: '楼中楼回复'),
    );
    // A child panel reads the parent controller's state without a network call.
    final owner =
        VideoReplyReplyController(
            hasRoot: true,
            id: null,
            oid: 1,
            rpid: 1,
            dialog: null,
            replyType: 1,
          )
          ..isEnd = true
          ..count.value = 1
          ..loadingState.value = Success<List<ReplyInfo>?>([reply]);
    addTearDown(owner.onClose);

    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: VideoReplyReplyPanel(
            enableSlide: false,
            oid: 1,
            rpid: root.id.toInt(),
            replyType: 1,
            firstFloor: root,
            owner: owner,
            isVideoDetail: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('评论详情'), findsOneWidget);
    final renderedReplies = tester
        .widgetList<ReplyItemGrpc>(find.byType(ReplyItemGrpc))
        .map((widget) => widget.replyItem.id);
    expect(renderedReplies, orderedEquals([root.id, reply.id]));
  });
}
