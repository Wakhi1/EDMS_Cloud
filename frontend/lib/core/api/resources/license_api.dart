import '../../models/license_status.dart';
import '../api_client.dart';
import '../endpoints.dart';

/// Mirrors backend/routes/license.routes.js. The license is a signed file
/// from Docsecure, verified by the server itself; the server checks in with
/// Docsecure in the background and works offline in between.
///
/// status is public. install / activate / check are public while the
/// deployment is locked and need a System Administrator while it is usable
/// (the client sends the session token whenever there is one).
class LicenseApi {
  LicenseApi(this._client);

  final ApiClient _client;

  LicenseStatus _parse(dynamic data) => LicenseStatus.fromJson(data as Map<String, dynamic>);

  Future<LicenseStatus> status() async {
    final response = await _client.get(Endpoints.licenseStatus);
    return _client.unwrap(response, _parse);
  }

  /// Activation by key: the server downloads and installs the signed file.
  Future<LicenseStatus> activate(String licenseKey) async {
    final response = await _client.post(Endpoints.licenseActivate, data: {'licenseKey': licenseKey});
    return _client.unwrap(response, _parse);
  }

  /// Installs a license file's text (.lic, .json or .txt).
  Future<LicenseStatus> install(String content) async {
    final response = await _client.post(Endpoints.licenseInstall, data: {'content': content});
    return _client.unwrap(response, _parse);
  }

  /// Checks in with Docsecure now.
  Future<LicenseStatus> checkNow() async {
    final response = await _client.post(Endpoints.licenseCheck);
    return _client.unwrap(response, _parse);
  }
}
