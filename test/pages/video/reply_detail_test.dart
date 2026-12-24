import 'dart:io';

import 'package:PiliPlus/common/widgets/pendant_avatar.dart';
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/grpc/bilibili/main/community/reply/v1.pb.dart'
    show
        Content,
        CursorReply,
        DetailListReply,
        MemberV2,
        MemberV2_Basic,
        ReplyInfo;
import 'package:PiliPlus/grpc/grpc_req.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/reply/reply_tree_style.dart';
import 'package:PiliPlus/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:PiliPlus/pages/video/reply_reply/controller.dart';
import 'package:PiliPlus/pages/video/reply_reply/view.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:dio/dio.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' show GetMaterialApp;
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

  testWidgets('dark nested sheet reserves space for controls and replies', (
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
            dialog: Int64(21 + i),
            memberV2: MemberV2(basic: MemberV2_Basic(name: '回复作者 $i')),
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
    final outer = GlobalKey<ExtendedNestedScrollViewState>();
    final sheetHost = GlobalKey<MiniScaffoldState>();
    const rocketKey = ValueKey('right-edge-overlay');
    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Material(
          child: Stack(
            children: [
              ExtendedNestedScrollView(
                key: outer,
                onlyOneScrollInBody: true,
                pinnedHeaderSliverHeightBuilder: (_) => kToolbarHeight,
                headerSliverBuilder: (_, _) => const [
                  SliverAppBar(pinned: true, expandedHeight: 146),
                ],
                body: MiniScaffold(
                  key: sheetHost,
                  body: const CustomScrollView(
                    slivers: [SliverToBoxAdapter(child: SizedBox(height: 700))],
                  ),
                ),
              ),
              const Positioned(
                right: 0,
                top: kToolbarHeight,
                child: ColoredBox(
                  key: rocketKey,
                  color: Colors.orange,
                  child: SizedBox(width: 44, height: 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    outer.currentState!.outerController.jumpTo(
      outer.currentState!.outerController.position.maxScrollExtent,
    );
    sheetHost.currentState!.showBottomSheet(
      constraints: const BoxConstraints(),
      (_) => VideoReplyReplyPanel(
        enableSlide: false,
        oid: 1,
        rpid: root.id.toInt(),
        replyType: 1,
        firstFloor: root,
        isVideoDetail: true,
        isNested: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(detailRequests, 1);

    final panel = find.byType(VideoReplyReplyPanel);
    final scroll = find.descendant(
      of: panel,
      matching: find.byType(CustomScrollView),
    );
    final sort = find.widgetWithText(TextButton, '按时间');
    final firstReply = find.widgetWithText(ReplyItemGrpc, '回复作者 0');
    final avatar = find.descendant(
      of: firstReply,
      matching: find.byType(PendantAvatar),
    );
    final bodyTop = tester.getTopLeft(scroll).dy;
    final firstAvatarTop = tester.getTopLeft(avatar).dy;
    expect(tester.getBottomRight(sort).dy, lessThanOrEqualTo(bodyTop));
    expect(firstAvatarTop, greaterThan(bodyTop));
    expect(
      tester.getRect(find.text('相关回复共9条')).right,
      lessThan(tester.getRect(sort).left),
    );

    // Scroll into the first reply's header. No list content should be painted
    // in the fixed toolbar even when a row straddles the viewport edge.
    final scrollable = find.descendant(
      of: scroll,
      matching: find.byType(Scrollable),
    );
    tester
        .state<ScrollableState>(scrollable)
        .position
        .jumpTo(firstAvatarTop - bodyTop + 12);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(scroll).dy, bodyTop);
    expect(tester.getBottomRight(sort).dy, lessThanOrEqualTo(bodyTop));
    expect(sort.hitTestable(), findsOneWidget);
    await tester.tap(sort);
    await tester.pumpAndSettle();
    expect(detailRequests, 2);
    expect(find.widgetWithText(TextButton, '按热度'), findsOneWidget);

    await tester.runAsync(() async {
      await GStorage.setting.put(
        SettingBoxKey.replyTreeStyle,
        ReplyTreeStyle.upstream.index,
      );
    });
    addTearDown(() => GStorage.setting.delete(SettingBoxKey.replyTreeStyle));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.sort), findsNothing);
    expect(find.text('相关回复共9条'), findsOneWidget);
    expect(
      tester.getBottomRight(find.text('相关回复共9条')).dy,
      lessThanOrEqualTo(tester.getTopLeft(scroll).dy),
    );

    final close = find.byTooltip('关闭');
    expect(tester.getRect(close).top, greaterThanOrEqualTo(kToolbarHeight));
    expect(
      tester.getRect(close).overlaps(tester.getRect(find.byKey(rocketKey))),
      isFalse,
    );
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
  });
}
