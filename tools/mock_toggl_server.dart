import 'dart:convert';
import 'dart:io';

/// Mock Toggl API server for testing without rate limits
/// Run with: dart run tools/mock_toggl_server.dart

const int port = 8080;

// Mock data
final mockUser = {
  'id': 12345678,
  'email': 'test@example.com',
  'fullname': 'Test User',
  'default_workspace_id': 1234567,
  'api_token': 'mock_api_token_12345',
  'timezone': 'Europe/Berlin',
  'image_url': 'https://example.com/avatar.png',
};

final mockWorkspaces = [
  {
    'id': 1234567,
    'name': 'My Workspace',
    'premium': false,
    'admin': true,
    'default_hourly_rate': null,
    'default_currency': 'EUR',
    'organization_id': 7654321,
  },
  {
    'id': 1234568,
    'name': 'Side Project',
    'premium': false,
    'admin': true,
    'default_hourly_rate': null,
    'default_currency': 'EUR',
    'organization_id': 7654321,
  },
];

final mockProjects = [
  {
    'id': 111111,
    'workspace_id': 1234567,
    'name': 'Website Redesign',
    'color': '#06aaf5',
    'active': true,
    'billable': true,
    'client_id': 222222,
  },
  {
    'id': 111112,
    'workspace_id': 1234567,
    'name': 'Mobile App',
    'color': '#e36a00',
    'active': true,
    'billable': false,
    'client_id': null,
  },
  {
    'id': 111113,
    'workspace_id': 1234567,
    'name': 'Internal Tools',
    'color': '#2da608',
    'active': true,
    'billable': false,
    'client_id': null,
  },
];

final mockClients = [
  {
    'id': 222222,
    'workspace_id': 1234567,
    'name': 'Acme Corp',
    'archived': false,
  },
  {
    'id': 222223,
    'workspace_id': 1234567,
    'name': 'Tech Startup Inc',
    'archived': false,
  },
];

// Generate mock time entries for the past week
List<Map<String, dynamic>> generateMockTimeEntries() {
  final entries = <Map<String, dynamic>>[];
  final now = DateTime.now().toUtc();

  final descriptions = [
    'Frontend development',
    'API integration',
    'Bug fixing',
    'Code review',
    'Meeting with client',
    'Documentation',
    'Testing',
    'Design review',
  ];

  var entryId = 3000000000;

  for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
    final day = now.subtract(Duration(days: dayOffset));
    final numEntries = dayOffset == 0 ? 2 : (dayOffset % 3) + 1;

    for (var i = 0; i < numEntries; i++) {
      final startHour = 9 + (i * 2);
      final duration = (60 + (i * 30)) * 60; // 1-2.5 hours in seconds

      final start = DateTime(day.year, day.month, day.day, startHour, 0, 0);
      final stop = start.add(Duration(seconds: duration));

      entries.add({
        'id': entryId++,
        'workspace_id': 1234567,
        'project_id': mockProjects[i % mockProjects.length]['id'],
        'description': descriptions[entryId % descriptions.length],
        'start': start.toIso8601String(),
        'stop': stop.toIso8601String(),
        'duration': duration,
        'tags': i % 2 == 0 ? ['development'] : ['meeting'],
        'billable': i % 2 == 0,
      });
    }
  }

  return entries;
}

Map<String, dynamic>? currentTimeEntry;

void main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  print('Mock Toggl API server running at http://localhost:$port');
  print('');
  print('Configure your app to use this base URL:');
  print('  http://localhost:$port/api/v9');
  print('');
  print('Use any API token to authenticate (e.g., "test")');
  print('');
  print('Press Ctrl+C to stop the server');
  print('');

  await for (HttpRequest request in server) {
    handleRequest(request);
  }
}

void handleRequest(HttpRequest request) {
  final path = request.uri.path;
  final method = request.method;

  print('${DateTime.now().toIso8601String()} $method $path');

  // Add CORS headers
  request.response.headers.add('Access-Control-Allow-Origin', '*');
  request.response.headers.add('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS');
  request.response.headers.add('Access-Control-Allow-Headers', 'Authorization, Content-Type');

  // Handle preflight
  if (method == 'OPTIONS') {
    request.response.statusCode = 200;
    request.response.close();
    return;
  }

  // Check authorization (accept any token)
  final authHeader = request.headers.value('Authorization');
  if (authHeader == null || !authHeader.startsWith('Basic ')) {
    sendError(request, 401, 'Unauthorized');
    return;
  }

  // Route requests
  try {
    if (path == '/api/v9/me' && method == 'GET') {
      sendJson(request, mockUser);
    } else if (path == '/api/v9/workspaces' && method == 'GET') {
      sendJson(request, mockWorkspaces);
    } else if (path == '/api/v9/me/time_entries/current' && method == 'GET') {
      sendJson(request, currentTimeEntry);
    } else if (path == '/api/v9/me/time_entries' && method == 'GET') {
      sendJson(request, generateMockTimeEntries());
    } else if (path.startsWith('/api/v9/workspaces/') && path.endsWith('/projects') && method == 'GET') {
      sendJson(request, mockProjects);
    } else if (path.startsWith('/api/v9/workspaces/') && path.endsWith('/clients') && method == 'GET') {
      sendJson(request, mockClients);
    } else if (path.startsWith('/api/v9/workspaces/') && path.contains('/time_entries') && method == 'POST') {
      handleCreateTimeEntry(request);
    } else if (path.startsWith('/api/v9/workspaces/') && path.contains('/time_entries/') && path.endsWith('/stop') && method == 'PATCH') {
      handleStopTimeEntry(request);
    } else if (path.startsWith('/api/v9/workspaces/') && path.contains('/time_entries/') && method == 'PUT') {
      handleUpdateTimeEntry(request);
    } else if (path.startsWith('/api/v9/workspaces/') && path.contains('/time_entries/') && method == 'DELETE') {
      handleDeleteTimeEntry(request);
    } else {
      sendError(request, 404, 'Not found: $path');
    }
  } catch (e) {
    print('Error handling request: $e');
    sendError(request, 500, 'Internal server error');
  }
}

Future<void> handleCreateTimeEntry(HttpRequest request) async {
  final body = await utf8.decoder.bind(request).join();
  final data = jsonDecode(body) as Map<String, dynamic>;

  final entry = {
    'id': DateTime.now().millisecondsSinceEpoch,
    'workspace_id': data['workspace_id'] ?? 1234567,
    'project_id': data['project_id'],
    'description': data['description'] ?? '',
    'start': data['start'],
    'stop': data['stop'],
    'duration': data['duration'] ?? -1,
    'tags': data['tags'] ?? [],
    'billable': data['billable'] ?? false,
  };

  // If duration is negative, this is a running entry
  if (entry['duration'] == -1) {
    currentTimeEntry = entry;
  }

  print('  Created time entry: ${entry['description']}');
  sendJson(request, entry, statusCode: 200);
}

Future<void> handleStopTimeEntry(HttpRequest request) async {
  if (currentTimeEntry != null) {
    final now = DateTime.now().toUtc();
    final start = DateTime.parse(currentTimeEntry!['start'] as String);
    final duration = now.difference(start).inSeconds;

    currentTimeEntry!['stop'] = now.toIso8601String();
    currentTimeEntry!['duration'] = duration;

    final stoppedEntry = Map<String, dynamic>.from(currentTimeEntry!);
    currentTimeEntry = null;

    print('  Stopped time entry');
    sendJson(request, stoppedEntry);
  } else {
    sendError(request, 404, 'No running time entry');
  }
}

Future<void> handleUpdateTimeEntry(HttpRequest request) async {
  final body = await utf8.decoder.bind(request).join();
  final data = jsonDecode(body) as Map<String, dynamic>;

  print('  Updated time entry');
  sendJson(request, data);
}

void handleDeleteTimeEntry(HttpRequest request) {
  print('  Deleted time entry');
  request.response.statusCode = 200;
  request.response.close();
}

void sendJson(HttpRequest request, dynamic data, {int statusCode = 200}) {
  request.response.statusCode = statusCode;
  request.response.headers.contentType = ContentType.json;
  request.response.write(jsonEncode(data));
  request.response.close();
}

void sendError(HttpRequest request, int statusCode, String message) {
  request.response.statusCode = statusCode;
  request.response.headers.contentType = ContentType.json;
  request.response.write(jsonEncode({'message': message}));
  request.response.close();
  print('  Error: $statusCode $message');
}
