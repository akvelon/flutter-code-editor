import 'package:flutter/services.dart';

import '../code/code.dart';
import '../util/value_equality.dart';

class CodeHistoryRecord with ValueEquality {
  final Code code;
  final TextSelection selection;

  const CodeHistoryRecord({
    required this.code,
    required this.selection,
  });

  @override
  List<Object> get props => [
        code,
        selection,
      ];
}
