import 'package:flutter_code_editor/flutter_code_editor.dart';

// Converts json to Issue object for the DartAnalyzer.
Issue issueFromJson(Map<String, dynamic> json) {
  final type = mapIssueType(json['kind'] as String);
  return Issue(
    line: (json['line'] as int) - 1,
    message: json['message'] as String,
    suggestion: json['correction'] as String?,
    type: type,
    url: json['url'] as String?,
  );
}

IssueType mapIssueType(String type) {
  switch (type) {
    case 'error':
      return IssueType.error;
    case 'warning':
      return IssueType.warning;
    case 'info':
      return IssueType.info;
    default:
      return IssueType.warning;
  }
}
