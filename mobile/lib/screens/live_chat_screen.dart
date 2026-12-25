import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/live_chat_service.dart';
import '../utils/nepali_date_helper.dart';

class _ChatConversation {
  final String key;
  final String name;
  final String channelType; // 'WA' | 'FB_MSG' | 'FB_COMMENT'
  final List<CommunicationLogModel> messages;
  final bool needsReply;
  final bool botPaused;

  const _ChatConversation({
    required this.key,
    required this.name,
    required this.channelType,
    required this.messages,
    required this.needsReply,
    required this.botPaused,
  });

  CommunicationLogModel get latest => messages.last;
}

class LiveChatScreen extends StatefulWidget {
  final AppSettings settings;
  final void Function(int unreadCount)? onUnreadCountChanged;

  const LiveChatScreen({
    super.key,
    required this.settings,
    this.onUnreadCountChanged,
  });

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  bool _loading = true;
  bool _syncingFb = false;
  bool _savingMode = false;
  String _replyMode = 'ai'; // 'ai' | 'bot' | 'manual'
  String? _error;
  List<_ChatConversation> _conversations = [];
  List<CourseModel> _courses = [];
  String _search = '';
  String _filter = 'All';
  Timer? _pollTimer;

  static const _filters = [
    'All',
    'Needs Reply',
    'WhatsApp',
    'FB Messenger',
    'FB Comment'
  ];

  static const _ignoredChannels = {
    'WA_Config_Sync',
    'AAKASH_SMS_CONFIG',
  };

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await Future.wait([
        widget.settings.api.fetchCommunicationLogs(limit: 400),
        if (_courses.isEmpty)
          widget.settings.api.fetchCourses()
        else
          Future.value(_courses),
        LiveChatService.fetchGlobalReplyMode(widget.settings),
      ]);
      final logs = res[0] as List<CommunicationLogModel>;
      final courses = res[1] as List<CourseModel>;
      final modeTuple = res[2] as (String, Map<String, dynamic>);
      final convs = _groupConversations(logs);
      final unread = convs.where((c) => c.needsReply).length;
      widget.onUnreadCountChanged?.call(unread);

      if (!mounted) return;
      setState(() {
        _conversations = convs;
        _courses = courses;
        if (!_savingMode) _replyMode = modeTuple.$1;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  List<_ChatConversation> _groupConversations(
      List<CommunicationLogModel> rawLogs) {
    final byKey = <String, List<CommunicationLogModel>>{};
    final pausedState = <String, bool>{};

    // rawLogs arrives newest-first; iterate oldest-first for thread ordering
    for (final log in rawLogs.reversed) {
      if (_ignoredChannels.contains(log.channel)) continue;
      final key = log.recipientPhone.trim();
      if (key.isEmpty) continue;

      if (log.channel == 'WhatsApp_Bot_Pause') {
        pausedState[key] = true;
        continue;
      }
      if (log.channel == 'WhatsApp_Bot_Resume') {
        pausedState[key] = false;
        continue;
      }

      byKey.putIfAbsent(key, () => []).add(log);
    }

    final list = <_ChatConversation>[];
    for (final entry in byKey.entries) {
      final msgs = entry.value;
      if (msgs.isEmpty) continue;
      final latest = msgs.last;
      final displayName = msgs
          .lastWhere(
            (m) =>
                m.recipientName.trim().isNotEmpty &&
                m.recipientName != 'Visitor',
            orElse: () => latest,
          )
          .recipientName;

      String type = 'WA';
      if (msgs.any((m) => m.isFbComment)) {
        type = 'FB_COMMENT';
      } else if (msgs.any((m) => m.isFacebook)) {
        type = 'FB_MSG';
      }

      list.add(_ChatConversation(
        key: entry.key,
        name: displayName.isEmpty ? entry.key : displayName,
        channelType: type,
        messages: msgs,
        needsReply: latest.isInbound,
        botPaused: pausedState[entry.key] ?? false,
      ));
    }

    list.sort((a, b) => b.latest.sentAt.compareTo(a.latest.sentAt));
    return list;
  }

  Future<void> _changeReplyMode(String nextMode) async {
    if (nextMode == _replyMode || _savingMode) return;
    final prev = _replyMode;
    setState(() {
      _replyMode = nextMode;
      _savingMode = true;
    });
    try {
      await LiveChatService.saveGlobalReplyMode(
        settings: widget.settings,
        nextMode: nextMode,
      );
      if (mounted) {
        final label = nextMode == 'ai'
            ? 'AI Mode active (2-way AI Counselor ON)'
            : nextMode == 'bot'
                ? 'Bot Mode active (Menu Bot ON, AI OFF)'
                : 'Manual Mode active (Auto-replies OFF)';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(label)));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _replyMode = prev);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Mode sync failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingMode = false);
    }
  }

  Widget _buildModePill({
    required String value,
    required String label,
    required IconData icon,
    required Color activeColor,
  }) {
    final active = _replyMode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _changeReplyMode(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: active ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 15,
                  color: active ? Colors.white : const Color(0xFFCBD5E1)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : const Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _fbCatchUp() async {
    setState(() => _syncingFb = true);
    try {
      final msg = await LiveChatService.triggerFacebookCatchUp(widget.settings);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('FB Sync error: $e')));
      }
    } finally {
      if (mounted) setState(() => _syncingFb = false);
    }
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = _conversations.where((c) {
      if (_filter == 'Needs Reply' && !c.needsReply) return false;
      if (_filter == 'WhatsApp' && c.channelType != 'WA') return false;
      if (_filter == 'FB Messenger' && c.channelType != 'FB_MSG') return false;
      if (_filter == 'FB Comment' && c.channelType != 'FB_COMMENT') {
        return false;
      }
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return c.name.toLowerCase().contains(q) ||
            c.key.toLowerCase().contains(q) ||
            c.latest.message.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Live Chat & Lead Hub',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            Text('WhatsApp • FB Messenger • FB Comments',
                style: TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _syncingFb ? null : _fbCatchUp,
            icon: _syncingFb
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, size: 18),
            label: const Text('FB Sync'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _load(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Executive Navy 3-Way Global Reply Mode Pill Switcher (AI | Bot | Manual)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F2547),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: const Color(0xFF334155).withValues(alpha: 0.8)),
            ),
            child: Row(
              children: [
                _buildModePill(
                  value: 'ai',
                  label: 'AI Mode',
                  icon: Icons.auto_awesome_rounded,
                  activeColor: const Color(0xFF6366F1),
                ),
                _buildModePill(
                  value: 'bot',
                  label: 'Bot Mode',
                  icon: Icons.smart_toy_rounded,
                  activeColor: const Color(0xFF0284C7),
                ),
                _buildModePill(
                  value: 'manual',
                  label: 'Manual',
                  icon: Icons.person_rounded,
                  activeColor: const Color(0xFFD97706),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search visitor name, phone, message...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = _filters[i];
                return FilterChip(
                  selected: _filter == f,
                  label: Text(f),
                  onSelected: (_) => setState(() => _filter = f),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : filtered.isEmpty
                          ? const Center(
                              child: Text('No live conversations found.'))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final c = filtered[i];
                                final badgeColor = c.channelType == 'WA'
                                    ? const Color(0xFF16A34A)
                                    : c.channelType == 'FB_MSG'
                                        ? const Color(0xFF2563EB)
                                        : const Color(0xFFDB2777);
                                final badgeLabel = c.channelType == 'WA'
                                    ? 'WhatsApp'
                                    : c.channelType == 'FB_MSG'
                                        ? 'FB Messenger'
                                        : 'FB Comment';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: Badge(
                                      isLabelVisible: c.needsReply,
                                      backgroundColor: const Color(0xFF16A34A),
                                      child: CircleAvatar(
                                        backgroundColor:
                                            badgeColor.withValues(alpha: 0.14),
                                        child: Text(
                                          c.name.isNotEmpty
                                              ? c.name[0].toUpperCase()
                                              : 'V',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: badgeColor),
                                        ),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(c.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w800)),
                                        ),
                                        Text(
                                          _formatTime(c.latest.sentAt),
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: c.needsReply
                                                  ? const Color(0xFF16A34A)
                                                  : cs.outline,
                                              fontWeight: c.needsReply
                                                  ? FontWeight.w800
                                                  : FontWeight.normal),
                                        ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 2),
                                        Text(
                                          c.latest.message,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: badgeColor.withValues(
                                                    alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                badgeLabel,
                                                style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: badgeColor),
                                              ),
                                            ),
                                            if (c.needsReply) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.amber
                                                      .withValues(alpha: 0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'Needs Reply',
                                                  style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFFB45309)),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => _ChatThreadScreen(
                                            settings: widget.settings,
                                            conversation: c,
                                            courses: _courses,
                                          ),
                                        ),
                                      );
                                      _load(silent: true);
                                    },
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatThreadScreen extends StatefulWidget {
  final AppSettings settings;
  final _ChatConversation conversation;
  final List<CourseModel> courses;

  const _ChatThreadScreen({
    required this.settings,
    required this.conversation,
    required this.courses,
  });

  @override
  State<_ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<_ChatThreadScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late List<CommunicationLogModel> _messages;
  late bool _botPaused;
  String _composeMode = 'REPLY'; // 'REPLY' | 'SMS' | 'NOTE'
  bool _sending = false;
  bool _aiDrafting = false;
  Timer? _pollTimer;

  static const _quickReplies = [
    (
      'Location',
      'हाम्रो ठेगाना: Prabidhik School / Global Era Technical School, जोरपाटी (Jorpati), काठमाडौँ। फोन: 9803614574'
    ),
    (
      'Fee Info',
      'नमस्ते! कोर्स अनुसार शुल्क र छात्रवृत्ति/छुट सुविधा उपलब्ध छ। कृपया तपाईंलाई कुन तालिममा रुचि छ र तपाईंको फोन नम्बर पठाउनुहोस्।'
    ),
    (
      'Batch Timing',
      'हाम्रो नयाँ ब्याच बिहान ७ बजे, दिउँसो ११ बजे र दिउँसो २ बजेको सिफ्टमा सञ्चालन हुन्छ। सिट सुरक्षित गर्न आफ्नो नाम र नम्बर पठाउनुहोस्।'
    ),
    (
      'Brochure',
      'हामीकहाँ CTEVT मान्यता प्राप्त Caregiver, Tailoring, Beautician, Barista, Bakery र Technical तालिमहरू १००% प्रयोगात्मक रूपमा सञ्चालन हुन्छन्।'
    ),
  ];

  @override
  void initState() {
    super.initState();
    _messages = List.of(widget.conversation.messages);
    _botPaused = widget.conversation.botPaused;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 7),
      (_) => _refreshThread(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshThread() async {
    try {
      final logs = await widget.settings.api.fetchCommunicationLogs(limit: 250);
      final key = widget.conversation.key;
      final filtered = logs.reversed
          .where((l) =>
              l.recipientPhone.trim() == key &&
              l.channel != 'WhatsApp_Bot_Pause' &&
              l.channel != 'WhatsApp_Bot_Resume')
          .toList();
      if (mounted && filtered.isNotEmpty) {
        setState(() => _messages = filtered);
      }
    } catch (_) {}
  }

  Future<void> _toggleBot() async {
    final next = !_botPaused;
    setState(() => _botPaused = next);
    try {
      await widget.settings.api.insertCommunicationLog(
        CommunicationLogModel(
          id: 'BOT-${DateTime.now().millisecondsSinceEpoch}',
          channel: next ? 'WhatsApp_Bot_Pause' : 'WhatsApp_Bot_Resume',
          recipientName: widget.conversation.name,
          recipientPhone: widget.conversation.key,
          message: next ? 'AI Bot Paused by Admin' : 'AI Bot Resumed by Admin',
          status: 'active',
          sentAt: DateTime.now().toIso8601String(),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(next ? 'AI Bot paused for this chat.' : 'AI Bot resumed.')),
        );
      }
    } catch (_) {}
  }

  Future<void> _aiSuggest({bool autoSend = false}) async {
    if (_aiDrafting || _sending) return;
    setState(() => _aiDrafting = true);
    try {
      final lastInbound = _messages
          .lastWhere((m) => m.isInbound, orElse: () => _messages.last)
          .message;
      final suggestion = await LiveChatService.generateAiReplySuggestion(
        settings: widget.settings,
        visitorName: widget.conversation.name,
        lastUserMessage: lastInbound,
      );
      if (!mounted) return;
      _msgCtrl.text = suggestion;
      setState(() => _aiDrafting = false);
      if (autoSend) {
        await _send();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _aiDrafting = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('AI Suggest error: $e')));
      }
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      if (_composeMode == 'NOTE') {
        await widget.settings.api.insertCommunicationLog(
          CommunicationLogModel(
            id: 'NOTE-${DateTime.now().millisecondsSinceEpoch}',
            channel: 'Internal_Note',
            recipientName: widget.conversation.name,
            recipientPhone: widget.conversation.key,
            message: text,
            status: 'note',
            sentAt: DateTime.now().toIso8601String(),
          ),
        );
      } else if (_composeMode == 'SMS') {
        await LiveChatService.sendAakashSms(
          settings: widget.settings,
          to: widget.conversation.key,
          text: text,
          recipientName: widget.conversation.name,
        );
      } else {
        if (widget.conversation.channelType == 'WA') {
          await LiveChatService.sendWhatsAppReply(
            settings: widget.settings,
            phone: widget.conversation.key,
            recipientName: widget.conversation.name,
            text: text,
          );
        } else {
          await LiveChatService.sendFacebookReply(
            settings: widget.settings,
            targetId: widget.conversation.key,
            targetName: widget.conversation.name,
            text: text,
            isComment: widget.conversation.channelType == 'FB_COMMENT',
          );
        }
      }
      _msgCtrl.clear();
      await _refreshThread();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Send error: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openLeadAndCallSheet() async {
    final nameCtrl = TextEditingController(text: widget.conversation.name);
    final phoneCtrl = TextEditingController(text: widget.conversation.key);
    final callNoteCtrl = TextEditingController();
    String? selectedCourseId =
        widget.courses.isNotEmpty ? widget.courses.first.id : null;
    String callOutcome = 'Connected';
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Save Visitor as Lead & Log Call',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Visitor Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'Phone / Contact'),
                ),
                const SizedBox(height: 10),
                if (widget.courses.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: selectedCourseId,
                    decoration:
                        const InputDecoration(labelText: 'Course Interest'),
                    items: widget.courses
                        .map((c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.title,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setSheet(() => selectedCourseId = v),
                  ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          setSheet(() => busy = true);
                          try {
                            await widget.settings.api.upsertLead(
                              LeadModel(
                                id: 'LEAD-${DateTime.now().millisecondsSinceEpoch}',
                                name: nameCtrl.text.trim().isEmpty
                                    ? 'Visitor'
                                    : nameCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                courseId: selectedCourseId,
                                source: widget.conversation.channelType == 'WA'
                                    ? 'WhatsApp'
                                    : 'Facebook',
                                status: 'New',
                                priority: 'High',
                                notes: 'Saved from Mobile Live Chat Hub',
                              ),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Saved as New Lead in CRM!')),
                              );
                            }
                          } catch (e) {
                            setSheet(() => busy = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')));
                            }
                          }
                        },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Save as New Lead'),
                ),
                const Divider(height: 28),
                const Text('Phone Call Outcome Log',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    'Connected',
                    'No Answer',
                    'Busy',
                    'Call Back Later'
                  ]
                      .map((o) => ChoiceChip(
                            label: Text(o),
                            selected: callOutcome == o,
                            onSelected: (_) =>
                                setSheet(() => callOutcome = o),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: callNoteCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Call summary note...'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          setSheet(() => busy = true);
                          await widget.settings.api.insertCommunicationLog(
                            CommunicationLogModel(
                              id: 'CALL-${DateTime.now().millisecondsSinceEpoch}',
                              channel: 'Phone_Call_Log',
                              recipientName: widget.conversation.name,
                              recipientPhone: widget.conversation.key,
                              message:
                                  '[$callOutcome] ${callNoteCtrl.text.trim()}',
                              status: callOutcome,
                              sentAt: DateTime.now().toIso8601String(),
                            ),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _refreshThread();
                        },
                  icon: const Icon(Icons.call_end_rounded),
                  label: const Text('Log Phone Call'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final canCall =
        widget.conversation.key.replaceAll(RegExp(r'[^0-9]'), '').length <= 13;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.conversation.name,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(
              _botPaused ? 'Manual Mode (AI Paused)' : 'AI Bot Active',
              style: TextStyle(
                  fontSize: 11,
                  color: _botPaused ? Colors.orange : const Color(0xFF16A34A)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _botPaused ? 'Resume AI Bot' : 'Pause AI Bot',
            icon: Icon(_botPaused
                ? Icons.smart_toy_outlined
                : Icons.auto_awesome_rounded),
            onPressed: _toggleBot,
          ),
          if (canCall)
            IconButton(
              tooltip: 'Call',
              icon: const Icon(Icons.call_rounded, color: Colors.green),
              onPressed: () => QuickActions.call(widget.conversation.key),
            ),
          IconButton(
            tooltip: 'Save Lead / Log Call',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: _openLeadAndCallSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(14),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isInbound = m.isInbound;
                final isNote = m.isInternalNote || m.isCallLog;
                Color bg;
                if (isNote) {
                  bg = Colors.amber.withValues(alpha: 0.22);
                } else if (isInbound) {
                  bg = cs.surfaceContainerHighest;
                } else {
                  bg = const Color(0xFFDCFCE7);
                }

                return Align(
                  alignment: isNote
                      ? Alignment.center
                      : isInbound
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                  child: Container(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.8),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.message,
                          style: TextStyle(
                            color: (!isInbound && !isNote)
                                ? const Color(0xFF0F172A)
                                : null,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${m.channel} • ${m.sentAt.length >= 16 ? m.sentAt.substring(11, 16) : ''}',
                          style: TextStyle(
                            fontSize: 10,
                            color: (!isInbound && !isNote)
                                ? const Color(0xFF475569)
                                : cs.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Quick Reply & AI Suggest Chips
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    avatar: _aiDrafting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded,
                            size: 15, color: Color(0xFF6366F1)),
                    label: const Text('AI Suggest',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    visualDensity: VisualDensity.compact,
                    onPressed: _aiDrafting ? null : () => _aiSuggest(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    avatar: const Icon(Icons.bolt_rounded,
                        size: 15, color: Color(0xFF059669)),
                    label: const Text('AI Reply & Send',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                    visualDensity: VisualDensity.compact,
                    onPressed:
                        _aiDrafting ? null : () => _aiSuggest(autoSend: true),
                  ),
                ),
                ..._quickReplies.map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(q.$1, style: const TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _msgCtrl.text = q.$2),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Composer Bar (WA/FB | SMS | Note)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text(widget.conversation.channelType == 'WA'
                            ? 'WhatsApp'
                            : 'FB Reply'),
                        selected: _composeMode == 'REPLY',
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _composeMode = 'REPLY'),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('SMS'),
                        selected: _composeMode == 'SMS',
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _composeMode = 'SMS'),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Note'),
                        selected: _composeMode == 'NOTE',
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _composeMode = 'NOTE'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _msgCtrl,
                          minLines: 1,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: _composeMode == 'NOTE'
                                ? 'Write internal staff note...'
                                : _composeMode == 'SMS'
                                    ? 'Type Aakash SMS message...'
                                    : 'Type reply...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
