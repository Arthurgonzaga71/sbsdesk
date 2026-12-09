import 'dart:convert';

import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/models/chat_model.dart';

const int sbsChatWindowType = 900;
const String sbsChatEvent = 'sbs_chat_event';

class _ChatWindowBinding {
  _ChatWindowBinding(this.model, this.key, this.windowId);
  final ChatModel model;
  final MessageKey key;
  final int windowId;
  bool ended = false;
  bool ready = false;
  int revision = 0;
  late VoidCallback listener;
}

class SbsChatWindowBridge {
  static final Map<int, _ChatWindowBinding> _windows = {};
  static final Set<String> _opening = {};
  static final Set<String> _dismissed = {};
  static String _identity(ChatModel model, MessageKey key) =>
      '${model.sessionId}:${key.peerId}:${key.connId}';

  static Future<void> open(ChatModel model, MessageKey key, {required int parentWindowId, bool activate = false}) async {
    final identity = _identity(model, key);
    if (!activate && _dismissed.contains(identity)) return;
    if (activate) _dismissed.remove(identity);
    for (final existing in _windows.values) {
      if (identical(existing.model, model) && existing.key == key && !existing.ended) {
        if (activate) {
          final window = WindowController.fromWindowId(existing.windowId);
          await window.show();
          await window.focus();
        }
        return;
      }
    }
    if (_opening.contains(identity)) return;
    _opening.add(identity);
    try {
      final window = await DesktopMultiWindow.createWindow(jsonEncode({
        'type': sbsChatWindowType, 'peerId': key.peerId, 'parentId': parentWindowId,
      }));
      final session = model.parent.target;
      if (session == null || session.closed || (model.isConnManager &&
          !session.serverModel.clients.any((c) => c.id == key.connId && c.authorized && !c.disconnected))) {
        await window.close();
        return;
      }
      final binding = _ChatWindowBinding(model, key, window.windowId);
      binding.listener = () => _publish(binding);
      _windows[window.windowId] = binding;
      model.addListener(binding.listener);
      await window.setFrame(const Offset(0, 0) & const Size(336, 605));
      await window.center();
      await window.setTitle('SBS Desk | Atendimento');
      await window.show();
    } catch (error) {
      debugPrint('Falha ao abrir janela de chat: $error');
    } finally {
      _opening.remove(identity);
    }
  }

  static Future<dynamic> handle(MethodCall call, int fromWindowId) async {
    if (call.method != sbsChatEvent) return null;
    final binding = _windows[fromWindowId];
    if (binding == null || call.arguments is! Map) return false;
    final data = Map<dynamic, dynamic>.from(call.arguments as Map);
    switch (data['action']) {
      case 'ready':
        binding.ready = true;
        await _publish(binding);
        return true;
      case 'send':
        final text = data['text'];
        final session = binding.model.parent.target;
        if (binding.ended || session == null || session.closed || text is! String ||
            text.trim().isEmpty || text.trim().length > 4096) return false;
        if (binding.model.isConnManager) {
          final clients = session.serverModel.clients.where((c) => c.id == binding.key.connId);
          if (clients.isEmpty || !clients.first.authorized || clients.first.disconnected) return false;
        }
        binding.model.changeCurrentKey(binding.key);
        binding.model.send(ChatMessage(text: text, user: binding.model.me, createdAt: DateTime.now()));
        return true;
      case 'closed':
        _dismissed.add(_identity(binding.model, binding.key));
        binding.model.removeListener(binding.listener);
        _windows.remove(fromWindowId);
        return true;
    }
    return false;
  }

  static Future<void> _publish(_ChatWindowBinding binding) async {
    if (!binding.ready) return;
    final revision = ++binding.revision;
    final messages = binding.model.messages[binding.key]?.chatMessages ?? [];
    try {
      await DesktopMultiWindow.invokeMethod(binding.windowId, sbsChatEvent, {
        'ended': binding.ended,
        'revision': revision,
        'messages': messages.map((m) => {
          'text': m.text, 'own': m.user.id == binding.model.me.id,
          'time': m.createdAt.toIso8601String(),
        }).toList(),
      });
    } catch (error) {
      debugPrint('Falha ao atualizar janela de chat: $error');
    }
  }

  static bool manages(ChatModel model, MessageKey key) => _dismissed.contains(_identity(model, key)) || _opening.contains(_identity(model, key)) ||
      _windows.values.any((w) => identical(w.model, model) && w.key == key && !w.ended);

  static void end(ChatModel model, [MessageKey? key]) {
    if (key != null) {
      _dismissed.remove(_identity(model, key));
    } else {
      _dismissed.removeWhere((identity) => identity.startsWith('${model.sessionId}:'));
    }
    for (final binding in _windows.values.where((w) =>
        identical(w.model, model) && (key == null || w.key == key))) {
      binding.ended = true;
      _publish(binding);
    }
  }
}

class SbsChatWindow extends StatefulWidget {
  const SbsChatWindow({super.key, required this.windowId, required this.parentId, required this.peerId});
  final int windowId;
  final int parentId;
  final String peerId;
  @override
  State<SbsChatWindow> createState() => _SbsChatWindowState();
}

class _SbsChatWindowState extends State<SbsChatWindow> {
  final TextEditingController _input = TextEditingController();
  List<dynamic> _messages = [];
  bool _ended = false;
  bool _connected = false;
  bool _sending = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    DesktopMultiWindow.setMethodHandler((call, from) async {
      if (from != widget.parentId || call.method != sbsChatEvent || call.arguments is! Map) return false;
      final data = Map<dynamic, dynamic>.from(call.arguments as Map);
      final revision = data['revision'] as int? ?? 0;
      if (revision <= _revision) return true;
      if (mounted) setState(() {
        _revision = revision;
        _connected = true;
        _ended = data['ended'] == true;
        _messages = List<dynamic>.from(data['messages'] ?? []);
      });
      return true;
    });
    _connect();
  }

  Future<void> _connect() async {
    for (var attempt = 0; attempt < 20 && mounted; attempt++) {
      try {
        if (await DesktopMultiWindow.invokeMethod(widget.parentId, sbsChatEvent, {'action': 'ready'}) == true) return;
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 250));
    }
    if (mounted) setState(() => _ended = true);
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (!_connected || _ended || _sending || text.isEmpty || text.length > 4096) return;
    setState(() => _sending = true);
    try {
      final sent = await DesktopMultiWindow.invokeMethod(widget.parentId, sbsChatEvent, {'action': 'send', 'text': text});
      if (sent == true && mounted) _input.clear();
      if (sent != true && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível enviar a mensagem.')));
    } catch (_) {
      if (mounted) setState(() => _ended = true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _close() async {
    try { await DesktopMultiWindow.invokeMethod(widget.parentId, sbsChatEvent, {'action': 'closed'}); } catch (_) {}
    await WindowController.fromWindowId(widget.windowId).close();
  }

  @override
  void dispose() { _input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final window = WindowController.fromWindowId(widget.windowId);
    return Scaffold(backgroundColor: const Color(0xFF121417), body: SafeArea(child: Column(children: [
      GestureDetector(onPanStart: (_) => window.startDragging(), child: Container(
        color: const Color(0xFFD71936), height: 42, child: Row(children: [
          const Expanded(child: Padding(padding: EdgeInsets.only(left: 12), child: Text('SBS Desk | Atendimento', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          IconButton(tooltip: 'Minimizar', onPressed: window.minimize, icon: const Icon(Icons.remove, color: Colors.white, size: 18)),
          IconButton(tooltip: 'Fechar', onPressed: _close, icon: const Icon(Icons.close, color: Colors.white, size: 18)),
        ]))),
      ListTile(title: Text(widget.peerId, style: const TextStyle(color: Colors.white)),
        subtitle: Text(_ended ? 'Atendimento encerrado' : _connected ? 'Atendimento em andamento' : 'Conectando...', style: const TextStyle(color: Colors.white70))),
      Expanded(child: ListView.builder(reverse: true, padding: const EdgeInsets.all(12), itemCount: _messages.length,
        itemBuilder: (context, index) {
          final m = Map<dynamic, dynamic>.from(_messages[index] as Map);
          final own = m['own'] == true;
          final time = DateTime.tryParse(m['time']?.toString() ?? '');
          return Align(alignment: own ? Alignment.centerRight : Alignment.centerLeft, child: Container(
            constraints: const BoxConstraints(maxWidth: 260), margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: own ? const Color(0xFFD71936) : const Color(0xFF30343B), borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(m['text']?.toString() ?? '', style: const TextStyle(color: Colors.white)),
              if (time != null) Text('${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ])));
        })),
      Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        PopupMenuButton<String>(tooltip: 'Mensagens rápidas', enabled: _connected && !_ended,
          icon: const Icon(Icons.chat_outlined, color: Colors.white70),
          onSelected: (text) {
            _input.text = text;
            _input.selection = TextSelection.collapsed(offset: text.length);
          },
          itemBuilder: (context) => const [
            'Olá! Sou do suporte de TI.', 'Qual problema você está enfrentando?',
            'Estou verificando o problema.', 'Por favor, aguarde um momento.',
            'Preciso reiniciar seu computador.', 'Pode realizar um teste, por favor?',
            'O problema foi resolvido?', 'Atendimento finalizado. Obrigado!',
          ].map((text) => PopupMenuItem(value: text, child: Text(text))).toList()),
        Expanded(child: CallbackShortcuts(bindings: {const SingleActivator(LogicalKeyboardKey.enter): _send},
          child: TextField(controller: _input, enabled: _connected && !_ended, maxLength: 4096, minLines: 1, maxLines: 4,
          style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Digite sua mensagem...', hintStyle: TextStyle(color: Colors.white54), counterText: '')))),
        IconButton(tooltip: 'Enviar', onPressed: !_connected || _ended || _sending ? null : _send, icon: const Icon(Icons.send, color: Color(0xFFD71936))),
      ])),
    ])));
  }
}
