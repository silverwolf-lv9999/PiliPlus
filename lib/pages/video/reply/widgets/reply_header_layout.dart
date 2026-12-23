/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

// ignore_for_file: library_private_types_in_public_api

import 'dart:math' as math;

import 'package:PiliPlus/common/widgets/slotted_helper.dart';
import 'package:flutter/gestures.dart'
    show HitTestEntry, HitTestTarget, TapGestureRecognizer;
import 'package:flutter/rendering.dart' show BoxHitTestResult;
import 'package:flutter/widgets.dart';

enum _HeaderLayoutType { avatar, uname, ctime, fanNum, garb }

const kReplyAvatarSize = 34.0;
const _kReplyAvatarC = BoxConstraints.tightFor(
  width: kReplyAvatarSize,
  height: kReplyAvatarSize,
);
const _kReplyAvatarSpacing = 12.0;
const _kReplyUnameDx = kReplyAvatarSize + _kReplyAvatarSpacing;
const kReplyGarbHeight = 38.0;
const _kReplyGarbWidth = 80.0;

class ReplyHeaderLayout
    extends SlottedMultiChildRenderObjectWidget<_HeaderLayoutType, RenderBox> {
  const ReplyHeaderLayout({
    super.key,
    required this.avatar,
    required this.uname,
    required this.ctime,
    required this.fanNum,
    required this.garb,
    required this.toUserPage,
  });

  final Widget avatar;
  final Widget uname;
  final Widget ctime;
  final Widget? fanNum;
  final Widget? garb;
  final GestureTapCallback toUserPage;

  @override
  Iterable<_HeaderLayoutType> get slots => _HeaderLayoutType.values;

  @override
  Widget? childForSlot(slot) => switch (slot) {
    .avatar => avatar,
    .uname => uname,
    .ctime => ctime,
    .fanNum => fanNum,
    .garb => garb,
  };

  @override
  _RenderReplyHeaderLayout createRenderObject(BuildContext context) {
    return _RenderReplyHeaderLayout(toUserPage: toUserPage);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReplyHeaderLayout renderObject,
  ) {
    renderObject.toUserPage = toUserPage;
  }
}

class _RenderReplyHeaderLayout extends RenderBox
    with SlottedContainerRenderObjectMixin<_HeaderLayoutType, RenderBox> {
  RenderBox get avatar => childForSlot(.avatar)!;
  RenderBox get uname => childForSlot(.uname)!;
  RenderBox get ctime => childForSlot(.ctime)!;
  RenderBox? get fanNum => childForSlot(.fanNum);
  RenderBox? get garb => childForSlot(.garb);

  _RenderReplyHeaderLayout({
    required GestureTapCallback toUserPage,
  }) {
    _tapGestureRecognizer = TapGestureRecognizer()..onTap = toUserPage;
  }

  double _userInfoWidth = 0.0;

  @override
  void performLayout() {
    final constraints = this.constraints;
    final maxWidth = constraints.maxWidth;
    final avatar = this.avatar..layout(_kReplyAvatarC);

    final garb = this.garb;
    final garbMaxWidth = math.min(
      _kReplyGarbWidth,
      math.max(0.0, maxWidth - _kReplyUnameDx),
    );
    final garbSize = garb == null
        ? Size.zero
        : (garb..layout(
                BoxConstraints(
                  maxWidth: garbMaxWidth,
                  maxHeight: kReplyGarbHeight,
                ),
                parentUsesSize: true,
              ))
              .size;
    final fanNum = garb == null ? null : this.fanNum;
    final fanNumSize = fanNum == null
        ? Size.zero
        : (fanNum..layout(
                BoxConstraints.loose(garbSize),
                parentUsesSize: true,
              ))
              .size;

    final uname = this.uname;
    final ctime = this.ctime;
    final userInfoConstraints = BoxConstraints(
      maxWidth: math.max(0.0, maxWidth - _kReplyUnameDx - garbSize.width),
    );
    final unameSize =
        (uname..layout(userInfoConstraints, parentUsesSize: true)).size;
    final ctimeSize =
        (ctime..layout(userInfoConstraints, parentUsesSize: true)).size;
    final userInfoHeight = unameSize.height + ctimeSize.height;
    final headerHeight = math.max(
      math.max(kReplyAvatarSize, garbSize.height),
      userInfoHeight,
    );
    size = constraints.constrainDimensions(maxWidth, headerHeight);

    // Keep the avatar top-aligned with the fork tree's guide line.
    setOffset(avatar, Offset.zero);
    final userInfoTop = (headerHeight - userInfoHeight) / 2;
    setOffset(uname, Offset(_kReplyUnameDx, userInfoTop));
    setOffset(ctime, Offset(_kReplyUnameDx, userInfoTop + unameSize.height));
    _userInfoWidth =
        _kReplyUnameDx + math.max(unameSize.width, ctimeSize.width);

    if (garb != null) {
      setOffset(
        garb,
        Offset(maxWidth - garbSize.width, (headerHeight - garbSize.height) / 2),
      );
    }
    if (fanNum != null) {
      setOffset(
        fanNum,
        Offset(
          maxWidth - fanNumSize.width,
          (headerHeight - fanNumSize.height) / 2,
        ),
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    void doPaint(RenderBox? child) {
      if (child != null) {
        context.paintChild(child, getOffset(child) + offset);
      }
    }

    doPaint(avatar);
    doPaint(uname);
    doPaint(ctime);
    doPaint(garb);
    if (garb != null) doPaint(fanNum);
  }

  set toUserPage(GestureTapCallback? value) {
    if (_tapGestureRecognizer.onTap == value) return;
    _tapGestureRecognizer.onTap = value;
  }

  late final TapGestureRecognizer _tapGestureRecognizer;

  @override
  void dispose() {
    _tapGestureRecognizer
      ..onTap = null
      ..dispose();
    super.dispose();
  }

  @override
  void handleEvent(PointerEvent event, HitTestEntry<HitTestTarget> entry) {
    if (event is PointerDownEvent) {
      _tapGestureRecognizer.addPointer(event);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (position.dx < _userInfoWidth) {
      return true;
    }
    return false;
  }
}
