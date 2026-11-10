import '../api_client.dart';
import '../endpoints.dart';

/// One live suggestion from GET /api/search/quick.
typedef QuickRecord = ({int id, String recordNo, String title, String status, String documentType, String folderPath, String matchedOn});
typedef QuickFolder = ({int id, String name, String path, int documents});
typedef QuickResults = ({String q, List<QuickRecord> records, List<QuickFolder> folders});

/// Mirrors backend/routes/search.routes.js — the header search's typeahead.
class SearchApi {
  SearchApi(this._client);

  final ApiClient _client;

  Future<QuickResults> quick(String q) async {
    // silent403: a typeahead must never bounce the user to Access Denied.
    final response = await _client.get(Endpoints.searchQuick, queryParameters: {'q': q}, silent403: true);
    return _client.unwrap(response, (data) {
      final map = data as Map<String, dynamic>;
      return (
        q: '${map['q'] ?? q}',
        records: [
          for (final r in (map['records'] as List? ?? const []).cast<Map<String, dynamic>>())
            (
              id: (r['id'] as num).toInt(),
              recordNo: '${r['recordNo'] ?? ''}',
              title: '${r['title'] ?? ''}',
              status: '${r['status'] ?? ''}',
              documentType: '${r['documentType'] ?? ''}',
              folderPath: '${r['folderPath'] ?? ''}',
              matchedOn: '${r['matchedOn'] ?? ''}',
            ),
        ],
        folders: [
          for (final f in (map['folders'] as List? ?? const []).cast<Map<String, dynamic>>())
            (id: (f['id'] as num).toInt(), name: '${f['name'] ?? ''}', path: '${f['path'] ?? ''}', documents: (f['documents'] as num? ?? 0).toInt()),
        ],
      );
    });
  }
}
