import 'package:http/http.dart' as http;
import 'package:score/config.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score_api/score_api.dart' show ProblemDetails;

ApiClientFactory testClientFactory({Future<String> Function()? authToken}) =>
    ApiClientFactory(
      config: ApiConfig(baseUrl: Uri.parse('http://nowhere/')),
      inner: http.Client(),
      authToken: authToken ?? () async => 'a-token',
    );

ProblemDetails testProblem(
  ErrorCode errorCode, {
  required int status,
  String detail = '',
  String? entryId,
}) => ProblemDetails(
  $type: 'about:blank',
  title: '',
  status: status,
  detail: detail,
  instance: 'urn:uuid:00000000-0000-0000-0000-000000000000',
  errorCode: errorCode,
  entryId: entryId,
);
