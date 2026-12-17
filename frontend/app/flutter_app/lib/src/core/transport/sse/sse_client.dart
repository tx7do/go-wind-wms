import 'dart:async';
import 'dart:convert' show LineSplitter, Utf8Decoder;

import 'package:http/http.dart' as http;

/// 轻量 SSE（Server-Sent Events）客户端。
///
/// 与 admin 前端 `sse_client.ts` 语义对齐：
/// - GET `url` + `Authorization: Bearer <token>` 头与 `?token=<token>` 双通道
///   鉴权（tx7do/kratos-transport sse 框架两者都认）；
/// - `event:`/`id:`/`data:` 行协议解析，空行派发，注释行（`:`开头）忽略；
/// - 断线自动重连：固定基础延迟 × 指数退避（默认 5s 起，封顶 60s），
///   连接成功后重置退避；
/// - [on]/[off] 按事件名订阅；未命名事件派发到 `message` 通道。
///
/// 后端现状（2026-11）：app 服务 SSE 端点 `/events`（:6791），鉴权校验
/// access token；业务事件 `approval`（W6 接线后）与 `notification`。
class SseClient {
  final String Function() urlOf;
  final String? Function() tokenOf;
  final Duration baseRetryDelay;
  final Duration maxRetryDelay;

  http.Client? _client;
  StreamSubscription<String>? _subscription;
  Timer? _retryTimer;
  int _attempt = 0;
  bool _manuallyClosed = false;
  final _handlers = <String, List<void Function(String data)>>{};

  SseClient({
    required this.urlOf,
    required this.tokenOf,
    this.baseRetryDelay = const Duration(seconds: 5),
    this.maxRetryDelay = const Duration(seconds: 60),
  });

  bool _connected = false;

  /// 当前是否处于已建立（未断开）的连接。
  bool get isConnected => _connected;

  /// 订阅事件；同一事件可多个 handler。
  void on(String event, void Function(String data) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
  }

  void off(String event, void Function(String data) handler) {
    _handlers[event]?.remove(handler);
  }

  /// 建立连接（已连接时先断开重连：用于 token 刷新后换新凭证）。
  Future<void> reconnect() async {
    _manuallyClosed = false;
    await close(broadcastOff: false);
    _connect();
  }

  /// 关闭连接并停止重连（登出时调用）。
  Future<void> close({bool broadcastOff = true}) async {
    _manuallyClosed = true;
    _retryTimer?.cancel();
    _retryTimer = null;
    _connected = false;
    await _subscription?.cancel();
    _subscription = null;
    _client?.close();
    _client = null;
    if (broadcastOff) {
      _handlers.clear();
    }
  }

  void _connect() {
    final url = urlOf();
    final token = tokenOf();
    if (url.isEmpty || token == null || token.isEmpty) return;

    _attempt = 0;
    _open(url, token);
  }

  Future<void> _open(String url, String token) async {
    try {
      final uri = Uri.parse(url).replace(
        queryParameters: {
          ...Uri.parse(url).queryParameters,
          'token': token,
        },
      );
      final client = _client ??= http.Client();
      final request = http.Request('GET', uri)
        ..headers['Accept'] = 'text/event-stream'
        ..headers['Cache-Control'] = 'no-cache'
        ..headers['Authorization'] = 'Bearer $token';
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw SseConnectException('SSE connect failed: ${response.statusCode}');
      }
      _connected = true;
      _attempt = 0;
      _subscription = response.stream
          .transform(const Utf8Decoder())
          .transform(const LineSplitter())
          .listen(
            _onLine,
            onDone: () => _scheduleRetry(url, token),
            onError: (_) => _scheduleRetry(url, token),
          );
    } on Exception {
      _connected = false;
      _scheduleRetry(url, token);
    }
  }

  void _scheduleRetry(String url, String token) {
    _connected = false;
    if (_manuallyClosed) return;
    _retryTimer?.cancel();
    final delay = baseRetryDelay * (1 << _attempt.clamp(0, 8));
    final effective =
        delay > maxRetryDelay ? maxRetryDelay : delay;
    _attempt += 1;
    _retryTimer = Timer(effective, () => _open(url, token));
  }

  // ---------- SSE 行协议解析 ----------

  String _eventName = 'message';
  String _dataBuffer = '';

  void _onLine(String line) {
    if (line.isEmpty) {
      _dispatch();
      return;
    }
    if (line.startsWith(':')) return; // 注释/心跳
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'event':
        _eventName = value.isEmpty ? 'message' : value;
      case 'data':
        _dataBuffer = _dataBuffer.isEmpty ? value : '$_dataBuffer\n$value';
      case 'id':
      case 'retry':
        break; // 暂不使用 last-event-id / retry 协商
    }
  }

  void _dispatch() {
    if (_dataBuffer.isEmpty) {
      _eventName = 'message';
      return;
    }
    final handlers = [
      ...?_handlers[_eventName],
      // 未按名订阅的事件也进通用通道，便于调试/兜底。
      if (_eventName != 'message') ...?_handlers['message'],
    ];
    final data = _dataBuffer;
    _eventName = 'message';
    _dataBuffer = '';
    for (final handler in handlers) {
      try {
        handler(data);
      } catch (_) {
        // 单个 handler 异常不影响连接与其他 handler。
      }
    }
  }
}

/// SSE 连接级异常（内部使用；避免与 dart:io HttpException 撞名）。
class SseConnectException implements Exception {
  final String message;

  const SseConnectException(this.message);

  @override
  String toString() => message;
}
