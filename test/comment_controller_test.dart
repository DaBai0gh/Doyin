import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:douying/data/api/douyin_api.dart';
import 'package:douying/data/models/comment.dart';
import 'package:douying/data/models/paged.dart';
import 'package:douying/data/models/user.dart';
import 'package:douying/state/comment_controller.dart';

final _user = const User(uid: 'u', nickname: '测试', avatar: '');
Comment _comment(String id) => Comment(
    id: id, awemeId: 'v', text: id, user: _user, createTime: DateTime(2020));

class _Api extends Fake implements DouyinApi {
  final calls = <String?>[];
  bool failPage = false;
  bool failSend = false;
  Completer<Comment>? pendingSend;

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) async {
    calls.add(cursor);
    if (cursor != null && failPage) throw StateError('network');
    return cursor == null
        ? PageResult(items: [_comment('one')], cursor: 'next', hasMore: true)
        : PageResult(
            items: [_comment('one'), _comment('two')],
            cursor: null,
            hasMore: false);
  }

  @override
  Future<Comment> postComment(String awemeId, String text,
      {String? replyToCid}) async {
    if (failSend) throw StateError('network');
    if (pendingSend != null) return pendingSend!.future;
    return _comment('sent');
  }
}

void main() {
  test('paging failures can retry without losing cursor or duplicating items',
      () async {
    final api = _Api();
    final c = CommentController(api: api, awemeId: 'v');
    addTearDown(c.dispose);
    await c.load();
    api.failPage = true;
    await c.loadMore();
    expect(c.error, isNotNull);
    expect(c.hasMore, isTrue);
    api.failPage = false;
    await c.loadMore();
    expect(api.calls, [null, 'next', 'next']);
    expect(c.comments.map((e) => e.id), ['one', 'two']);
    expect(c.hasMore, isFalse);
  });

  test('failed reply retains reply target and reports failure', () async {
    final api = _Api()..failSend = true;
    final c = CommentController(api: api, awemeId: 'v');
    addTearDown(c.dispose);
    await c.load();
    c.setReplyTarget(c.comments.first);
    expect(await c.send('hello'), isFalse);
    expect(c.replyTarget?.id, 'one');
    expect(c.comments.map((e) => e.id), ['one']);
  });

  test('duplicate sends are not dispatched', () async {
    final api = _Api()..pendingSend = Completer<Comment>();
    final c = CommentController(api: api, awemeId: 'v');
    addTearDown(c.dispose);
    final first = c.send('hello');
    expect(await c.send('hello'), isFalse);
    api.pendingSend!.complete(_comment('sent'));
    expect(await first, isTrue);
    expect(c.comments.length, 1);
  });
}
