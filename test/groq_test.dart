import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podcast_app/groq.dart';

/// A pretend Groq on this PC, answering what the test tells it to.
class FakeGroq {
  late final HttpServer _server;
  final requests = <({String path, String? key, List<int> body})>[];
  final answers = <(int, Object, Map<String, String>)>[];

  Future<Groq> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) async {
      final body = await request.expand((b) => b).toList();
      requests.add((
        path: request.uri.path,
        key: request.headers.value('authorization'),
        body: body,
      ));
      final (status, answer, headers) = answers.removeAt(0);
      request.response.statusCode = status;
      headers.forEach(request.response.headers.set);
      request.response.write(jsonEncode(answer));
      await request.response.close();
    });
    return Groq(
      'secret-key',
      address: Uri.parse('http://127.0.0.1:${_server.port}/v1/'),
    );
  }

  Future<void> stop() => _server.close(force: true);
}

void main() {
  late FakeGroq fake;
  late Groq groq;
  setUp(() async => groq = await (fake = FakeGroq()).start());
  tearDown(() => fake.stop());

  Object chat(String content) => {
    'choices': [
      {
        'message': {'content': content},
      },
    ],
  };

  test('sends only the part of the file asked for', () async {
    final folder = Directory.systemTemp.createTempSync('groq');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/a.mp3')
      ..writeAsStringSync('beforeTHE PARTafter');
    fake.answers.add((
      200,
      {
        'words': [
          {'word': 'Hi', 'start': 1, 'end': 1.5},
        ],
      },
      {},
    ));
    final words = await groq.transcribe(file, 6, 14, 'mp3');
    expect((words.single.text, words.single.end), ('Hi', 1.5));
    final request = fake.requests.single;
    expect(request.path, '/v1/audio/transcriptions');
    expect(request.key, 'Bearer secret-key');
    final body = utf8.decode(request.body);
    expect(body, contains('\r\n\r\nTHE PART\r\n--'));
    expect(body, isNot(contains('before')));
    expect(body, isNot(contains('after')));
    expect(body, contains(GroqModels.speech));
    expect(body, contains('name="timestamp_granularities[]"\r\n\r\nword'));
  });

  test('no words is an empty list', () async {
    final folder = Directory.systemTemp.createTempSync('groq');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/a.mp3')..writeAsStringSync('x');
    fake.answers.add((200, {'text': ''}, {}));
    expect(await groq.transcribe(file, 0, 1, 'mp3'), isEmpty);
  });

  test('asks for ads, and gives the answer back', () async {
    fake.answers.add((200, chat('{"ads":[]}'), {}));
    expect(await groq.findAds('1|Hello.'), '{"ads":[]}');
    final body = jsonDecode(utf8.decode(fake.requests.single.body)) as Map;
    expect(body['model'], GroqModels.ads);
    expect(body['reasoning_effort'], 'medium');
    expect(((body['messages'] as List).last as Map)['content'], '1|Hello.');
  });

  test('no room for an answer: asks again, thinking less', () async {
    fake.answers.add((
      400,
      {
        'error': {'code': 'json_validate_failed'},
      },
      {},
    ));
    fake.answers.add((200, chat('{"ads":[]}'), {}));
    await groq.findAds('1|Hello.');
    final second = jsonDecode(utf8.decode(fake.requests.last.body)) as Map;
    expect(second['reasoning_effort'], 'low');
  });

  test('a limit says how long to wait', () async {
    fake.answers.add((429, {}, {'retry-after': '6.2'}));
    await expectLater(
      groq.findAds('x'),
      throwsA(
        isA<GroqWait>().having(
          (e) => e.time,
          'time',
          const Duration(seconds: 8),
        ),
      ),
    );
    expect(waitFrom(null), const Duration(minutes: 1));
    expect(waitFrom('soon'), const Duration(minutes: 1));
    expect(waitFrom('999999').inHours, 24);
  });

  test('a refused key, and other errors, without the key in them', () async {
    fake.answers.add((401, {}, {}));
    await expectLater(groq.missingModels(), throwsA(isA<GroqKeyRefused>()));
    fake.answers.add((503, {}, {}));
    try {
      await groq.missingModels();
      fail('should throw');
    } on GroqError catch (e) {
      expect(e.status, 503);
      expect('$e', isNot(contains('secret-key')));
    }
  });

  test('says which models are gone', () async {
    fake.answers.add((
      200,
      {
        'data': [
          {'id': GroqModels.speech},
        ],
      },
      {},
    ));
    expect(await groq.missingModels(), [GroqModels.ads]);
  });
}
