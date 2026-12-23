import 'dart:io';

import 'package:PiliPlus/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Content, CursorReply, DetailListReply, ReplyInfo;
import 'package:PiliPlus/grpc/grpc_req.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:PiliPlus/pages/video/reply_reply/controller.dart';
import 'package:PiliPlus/pages/video/reply_reply/view.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:dio/dio.dart';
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

  testWidgets('sort remains separate from reply headers on a narrow panel', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(260, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final root = ReplyInfo(
      id: Int64(20),
      content: Content(message: '首评'),
      count: Int64(9),
      replies: [
        for (var i = 0; i < 9; i++)
          ReplyInfo(
            id: Int64(21 + i),
            parent: Int64(20),
            root: Int64(20),
            content: Content(message: '回复 $i'),
          ),
      ],
    );
    Request();
    var detailRequests = 0;
    final fixture = InterceptorsWrapper(
      onRequest: (options, handler) {
        if (!options.path.endsWith('/DetailList')) return handler.next(options);
        detailRequests++;
        final reply = DetailListReply(
          root: root,
          cursor: CursorReply(isEnd: true),
        );
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            headers: Headers.fromMap({
              'grpc-status': ['0'],
            }),
            data: GrpcReq.compressProtobuf(reply.writeToBuffer()),
          ),
        );
      },
    );
    Request.dio.interceptors.insert(0, fixture);
    addTearDown(() => Request.dio.interceptors.remove(fixture));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Material(
          child: VideoReplyReplyPanel(
            enableSlide: false,
            oid: 1,
            rpid: root.id.toInt(),
            replyType: 1,
            firstFloor: root,
            isVideoDetail: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(detailRequests, 1);

    final count = find.text('相关回复共9条');
    final sort = find.byIcon(Icons.sort);
    expect(tester.getRect(count).right, lessThan(tester.getRect(sort).left));
    expect(tester.getBottomRight(sort).dx, lessThan(260));

    final title = find.text('评论详情');
    final scroll = find.byType(CustomScrollView);
    await tester.drag(scroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(sort).dy,
      greaterThan(tester.getBottomLeft(title).dy),
    );
    expect(sort.hitTestable(), findsOneWidget);
  });
}
