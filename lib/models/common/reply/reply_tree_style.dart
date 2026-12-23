import 'package:PiliPlus/models/common/enum_with_label.dart';

enum ReplyTreeStyle implements EnumWithLabel {
  fork('我的评论树'),
  upstream('上游线程化'),
  ;

  @override
  final String label;
  const ReplyTreeStyle(this.label);
}
