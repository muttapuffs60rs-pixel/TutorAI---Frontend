import '../services/chat_image_access.dart';
import '../widgets/learning_mascot.dart';
import '../widgets/question_photo_review.dart';
import '../widgets/question_photo_crop.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
// INTEGRATED: Crop functionality core engine
import '../main.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/subject_picker_sheet.dart';
import '../widgets/tamil_keyboard.dart';
import 'subscription_screen.dart';
import '../theme/tailwind_theme.dart';
import '../services/profile_service.dart';
import '../services/answer_library_service.dart';
import '../services/chat_transport.dart';
import '../widgets/tuition_feedback.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final String? imageUrl;
  final String? answerCacheId;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.imageUrl,
    this.answerCacheId,
  });
}

class ChatScreen extends StatefulWidget {
  final String initialBoard;
  final String? initialSubject;
  final int? initialGradeLevel;
  final String? initialSessionId;
  const ChatScreen({super.key, this.initialBoard = "tn", this.initialSubject, this.initialGradeLevel, this.initialSessionId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  List<ChatMessage> messages = [];
  bool isLoading = false;
  bool _serverSessionLimitReached = false;
  final Set<String> _reportedAnswers = {};
  final Set<String> _reportingAnswers = {};
  String? _pendingImageUrl; 
  
  late String _selectedBoard;
  int _selectedGrade = 10;
  bool _gradeResolved = false;
  late String _selectedSubject;
  int _usageRevision = 0;
  String _subscriptionTier = 'free';
  String? _subscriptionStartDate;
  String? _subscriptionExpiresAt;
  String? _currentSessionId;

  @override
  void initState() {
    super.initState();
    _selectedBoard = widget.initialBoard;
    _selectedGrade = widget.initialGradeLevel ?? 10;
    _gradeResolved = widget.initialGradeLevel != null;
    _selectedSubject = widget.initialSubject ?? 'Science'; 

    messages = [
      ChatMessage(text: "Vanakkam! Iniku enna padikalam? 😊", isUser: false),
    ];

    if (widget.initialSessionId != null) {
      // Defer loading until after initial build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadChatHistory(widget.initialSessionId!);
      });
    }

    _loadProfileData();
    if (widget.initialSessionId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialChat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, String> _imageHeaders(String url) => privateChatImageHeaders(
    url: url,
    storageUrl: supabase.storage.from('chat-images').getPublicUrl(''),
    accessToken: supabase.auth.currentSession?.accessToken,
  );

  void _showFullScreenImage(String url) {
    showDialog(
      context: context,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          color: Colors.black,
          child: InteractiveViewer(
            child: Image.network(url, headers: _imageHeaders(url), fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Logout"),
          content: const Text("Are you sure you want to log out?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                await supabase.auth.signOut();
                if (mounted) {
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                }
              },
              child: const Text("Logout", style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadInitialChat() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    // ADDED: If the user explicitly picked a subject from the home screen, start a fresh chat automatically!
    if (widget.initialSubject != null) {
      await _startNewChat();
      return;
    }

    try {
      final sessionData = await supabase
          .from('chat_sessions')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(1);
      if (sessionData.isNotEmpty) {
        await _loadChatHistory(sessionData[0]['id']);
      } else {
        await _startNewChat();
      }
    } catch (e) {
      debugPrint("Error loading initial chat: $e");
    }
  }

  Future<void> _startNewChat() async {
    if (isLoading) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final newSession = await supabase.from('chat_sessions').insert({
        'user_id': user.id,
        'title': 'New Chat',
        'board': _selectedBoard,
        'grade_level': _selectedGrade,
        'subject': _selectedSubject,
      }).select();
      if (!mounted) return;
      setState(() {
        _currentSessionId = newSession[0]['id'];
        _serverSessionLimitReached = false;
        messages = [
          ChatMessage(text: "Vanakkam! Iniku enna padikalam? 😊", isUser: false),
        ];
      });
    } catch (e) {
      debugPrint("Error creating new session: $e");
    }
  }

  Future<void> _loadChatHistory(String sessionId) async {
    if (isLoading) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final curriculum = await supabase.from('chat_sessions').select('board,grade_level,subject').eq('id', sessionId).eq('user_id', user.id).single();
      final data = await supabase
          .from('chat_messages')
          .select()
          .eq('session_id', sessionId)
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        _selectedBoard = curriculum['board'] ?? 'tn';
        _selectedGrade = curriculum['grade_level'] ?? 10;
        _gradeResolved = true;
        _selectedSubject = curriculum['subject'] ?? 'Science';
        _currentSessionId = sessionId;
        _serverSessionLimitReached = false;
        messages = List<ChatMessage>.from(
          (data as List).map((row) => ChatMessage(
            text: row['message'] ?? '',
            isUser: row['is_user'] ?? false,
            imageUrl: row['image_url'],
            answerCacheId: row['answer_cache_id'],
          )),
        );

        if (messages.isEmpty) {
          messages = [
            ChatMessage(text: "Vanakkam! Iniku enna padikalam? 😊", isUser: false),
          ];
        }
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint("Error loading history: $e");
    }
  }

  Future<void> _saveMessage(String text, bool isUser, {String? answerCacheId}) async {
    final user = supabase.auth.currentUser;
    if (user == null || _currentSessionId == null) return;

    try {
      await supabase.from('chat_messages').insert({
        'user_id': user.id,
        'session_id': _currentSessionId,
        'message': text,
        'is_user': isUser,
        'answer_cache_id': answerCacheId,
      });
      final session = await supabase
          .from('chat_sessions')
          .select('title')
          .eq('id', _currentSessionId!)
          .single();
      if (isUser && session['title'] == 'New Chat') {
        String shortTitle = text.length > 25 ?
        "${text.substring(0, 25)}..." : text;
        await supabase.from('chat_sessions').update({'title': shortTitle}).eq('id', _currentSessionId!);
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint("Error saving message: $e");
    }
  }

  Future<void> _saveMessageWithImage(String text, bool isUser, String imageUrl) async {
    final user = supabase.auth.currentUser;
    if (user == null || _currentSessionId == null) return;

    try {
      await supabase.from('chat_messages').insert({
        'user_id': user.id,
        'session_id': _currentSessionId,
        'message': text,
        'is_user': isUser,
        'image_url': imageUrl,
      });
    } catch (e) {
      debugPrint("Error saving image message: $e");
    }
  }

  Future<CroppedFile?> _cropImage(XFile imageFile) async {
    return await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      compressFormat: ImageCompressFormat.jpg,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Your Question',
          toolbarColor: Tailwind.indigo600, 
          toolbarWidgetColor: Tailwind.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
        ),
        IOSUiSettings(
          title: 'Crop Your Question',
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
        ),
      ],
   );
  }

  Future<void> _pickImage() async {
    if (isLoading) return;
    final pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
      maxWidth: 2400,
    );
    if (pickedFile == null) return;

    try {
      if (mounted) setState(() => isLoading = true);
      Uint8List bytes = await pickedFile.readAsBytes();
      if (!mounted) return;
      final choice = await showDialog<QuestionPhotoChoice>(context: context,
          builder: (_) => QuestionPhotoReview(bytes: bytes));
      if (choice == null) return;
      if (choice == QuestionPhotoChoice.crop) {
        if (!mounted) return;
        if (kIsWeb) {
          final croppedBytes = await showDialog<Uint8List>(
              context: context, barrierDismissible: false,
              builder: (_) => QuestionPhotoCrop(bytes: bytes));
          if (croppedBytes == null) return;
          bytes = croppedBytes;
        } else {
          final croppedFile = await _cropImage(pickedFile);
          if (croppedFile == null) return;
          bytes = await croppedFile.readAsBytes();
        }
      }
      final imageUrl = await _uploadImageToSupabase(bytes);
      if (imageUrl == null || imageUrl.isEmpty) {
        throw Exception("Upload failed");
      }

      if (mounted) {
        setState(() {
          _pendingImageUrl = imageUrl;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to upload image")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<String?> _uploadImageToSupabase(Uint8List bytes) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null || bytes.length > 5 * 1024 * 1024) return null;
      final isPng = bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80 &&
          bytes[2] == 78 && bytes[3] == 71;
      final path = newChatImagePath(userId, extension: isPng ? 'png' : 'jpg');
      await supabase.storage.from('chat-images').uploadBinary(
        path, bytes, fileOptions: FileOptions(contentType: isPng ? 'image/png' : 'image/jpeg'),
      );
      
      return supabase.storage.from('chat-images').getPublicUrl(path).replaceFirst('/object/public/', '/object/authenticated/');
    } catch (e) {
      debugPrint("Image upload failed: $e");
      return null;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // --- ENHANCEMENT: ERROR-HANDLING + VISION ---
  Future<void> sendMessage({String? text, String? imageUrl}) async {
    final finalImageUrl = imageUrl ?? _pendingImageUrl;
    final msg = text?.trim() ?? _controller.text.trim();

    if ((msg.isEmpty && (finalImageUrl == null || finalImageUrl.isEmpty)) || isLoading) {
      return;
    }

    if (_serverSessionLimitReached) {
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) return;

    if (_currentSessionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please wait for the conversation to load.')));
      return;
    }
    if (msg.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please keep your question within 2,000 characters.')));
      return;
    }
    final String originalText = _controller.text;

    // Build lightweight history map BEFORE appending the new user message to prevent loop duplication
    final recentMessages = messages.length > 6 ? messages.sublist(messages.length - 6) : messages;
    final List<Map<String, String>> historyPayload = recentMessages.map((m) {
      return {
        'role': m.isUser ? 'user' : 'assistant',
        'content': m.text.isNotEmpty ? m.text : '[Image attachment]'
      };
    }).toList();

    // Now safely add the current message to the UI
    setState(() {
      messages.add(ChatMessage(text: msg, isUser: true, imageUrl: finalImageUrl));
      _controller.clear();
      _pendingImageUrl = null; 
      isLoading = true; 
    });
    _scrollToBottom();

    final client = http.Client();
    try {
      if (finalImageUrl != null && finalImageUrl.isNotEmpty) {
        await _saveMessageWithImage(msg, true, finalImageUrl);
      } else {
        await _saveMessage(msg, true);
      }

      // Create a placeholder bot message for the incoming stream
      final botMessageIndex = messages.length;
      setState(() {
        messages.add(ChatMessage(text: "Waiting for the tutor… Busy requests may wait briefly.", isUser: false));
      });

      final session = supabase.auth.currentSession;
      final String token = session?.accessToken ?? '';

      final payload = <String, dynamic>{
        'client_request_id': newChatRequestId(),
        'session_id': _currentSessionId,
        'question': msg.isEmpty ? "Explain this image." : msg,
        'image_url': finalImageUrl,
        'grade_level': _selectedGrade,
        'subject': _selectedSubject,
        'board': _selectedBoard,
        'history': historyPayload, 
      };
      final streamedResponse = await sendChatWithRetry(client: client,
          endpoint: Uri.parse('https://akka-tutor-backend.onrender.com/ask'),
          token: token, payload: payload);

      if (streamedResponse.statusCode == 200) {
        _serverSessionLimitReached = (int.tryParse(streamedResponse.headers['x-chat-turns-used'] ?? '') ?? 0) >= 10;
        final answerCacheId = streamedResponse.headers['x-answer-source'] == 'cache'
            ? streamedResponse.headers['x-answer-id'] : null;
        String fullAnswer = "";
        bool showPaywall = false;

        // Listen to the byte stream in real-time
        await for (final chunkString in readTutorReply(streamedResponse.stream)) {
          
          if (chunkString.contains("__PAYWALL__")) {
             showPaywall = true;
             fullAnswer += chunkString.replaceAll("__PAYWALL__", "");
          } else {
             fullAnswer += chunkString;
          }

          if (!mounted) return;
          setState(() {
            // Update the existing message in real-time for the "typing" effect
            messages[botMessageIndex] = ChatMessage(text: fullAnswer + (showPaywall ? " [PAYWALL]" : ""), isUser: false, answerCacheId: answerCacheId);
          });
          _scrollToBottom();
        }

        // Save the final completed message
        await _saveMessage(fullAnswer + (showPaywall ? " [PAYWALL]" : ""), false, answerCacheId: answerCacheId);
        await _loadProfileData();

        if (mounted && _serverSessionLimitReached) {
          FocusScope.of(context).unfocus();
        }
        if (mounted && !showPaywall && fullAnswer.trim().isNotEmpty &&
            !fullAnswer.contains('[The reply could not be completed. Please try again.]')) {
          _offerFeedback(user.id, payload['client_request_id'] as String);
        }
      } else {
        final rawBody = await streamedResponse.stream.bytesToString();
        dynamic detail;
        try { detail = jsonDecode(rawBody)['detail']; } catch (_) {
          detail = 'The tutor is temporarily unavailable. Please try again shortly.';
        }
        if (!mounted) return;
        setState(() {
          _serverSessionLimitReached = streamedResponse.headers['x-chat-error'] == 'conversation_limit';
          messages[botMessageIndex] = ChatMessage(
            text: detail is String ? detail : 'Please check your question and try again.', isUser: false);
        });
        await _loadProfileData();
      }
    } catch (e) {
      debugPrint("Send message error: $e");
      _controller.text = originalText;
      if (!mounted) return;
      setState(() {
        if (messages.isNotEmpty && messages.last.text.startsWith('Waiting for the tutor')) {
          messages[messages.length - 1] = ChatMessage(text: 'Connection Error! Please try again.', isUser: false);
        } else {
          messages.add(ChatMessage(text: 'Connection Error! Please try again.', isUser: false));
        }
      });
    } finally {
      client.close();
      if (mounted) setState(() => isLoading = false);
      _scrollToBottom();
    }
  }

  Future<void> _offerFeedback(String uid, String requestId) async {
    if (supabase.auth.currentUser?.id != uid) return;
    await offerTuitionFeedback(context, eligible: () async {
      final due = await supabase.rpc('tuition_feedback_due', params: {'request_key': requestId});
      return due == true && mounted && !isLoading && supabase.auth.currentUser?.id == uid;
    }, save: (rating, comment) async {
      if (supabase.auth.currentUser?.id != uid) throw StateError('Account changed');
      await supabase.rpc('record_tuition_feedback', params: {'stars': rating, 'notes': comment});
    });
  }

  Future<void> _loadProfileData() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final profile = await fetchDailyProfile();
      String subTier = profile['subscription_tier'] ?? 'free';

      if (mounted) {
        setState(() {
          _usageRevision++;
          _subscriptionTier = subTier;
          _subscriptionStartDate = profile['subscription_start_date'];
          _subscriptionExpiresAt = profile['subscription_expires_at'];
          // Resolve the profile grade once; never overwrite an explicit selection.
          final grade = profile['grade_level'];
          if (!_gradeResolved && grade is int && grade >= 6 && grade <= 12) {
            _selectedGrade = grade;
            _gradeResolved = true;
          }
        });
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Tailwind.slate50,
      appBar: AppBar(
        backgroundColor: Tailwind.white,
        title: const Text('Arivora', style: TextStyle(fontWeight: FontWeight.bold, color: Tailwind.slate800)),
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Tailwind.slate800),
        actions: [
          IconButton(tooltip: 'New chat', icon: const Icon(Icons.add_comment, color: Tailwind.indigo600), onPressed: _startNewChat),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout, color: Tailwind.slate500),
            onPressed: _showLogoutConfirmation,
          )
        ],
      ),
      onDrawerChanged: (open) {
        if (open) setState(() => _usageRevision++);
      },
      drawer: CustomDrawer(
        key: ValueKey<int>(_usageRevision),
        subscriptionTier: _subscriptionTier,
        subscriptionStartDate: _subscriptionStartDate,
        subscriptionExpiresAt: _subscriptionExpiresAt,
        onSessionSelected: (sessionId) {
          Navigator.pop(context);
          _loadChatHistory(sessionId);
        },
        onSessionDeleted: (sessionId) {
          if (_currentSessionId == sessionId) {
            Navigator.pop(context); // Close the drawer on active session deletion
            _startNewChat();
          }
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: Tailwind.white,
                boxShadow: Tailwind.shadowSm,
              ),
              child: GestureDetector(
                onTap: _gradeResolved ? _showSubjectPicker : null,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Tailwind.indigo50, shape: BoxShape.circle),
                      child: const Icon(Icons.school, size: 20, color: Tailwind.indigo600),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_gradeResolved ? '${_selectedBoard == 'cbse' ? 'CBSE' : 'State Board'} · Class $_selectedGrade' : 'Loading conversation…', style: const TextStyle(color: Tailwind.slate500, fontSize: 12, fontWeight: FontWeight.bold)),
                          Text(_gradeResolved ? _selectedSubject : '', style: const TextStyle(color: Tailwind.slate800, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, color: Tailwind.slate400),
                  ],
                ),
              ),
            ),
            Expanded(
              child: messages.isEmpty ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [LearningMascot(size: 110), SizedBox(height: 12), Text("Ready when you are. Ask Preethi a question!", textAlign: TextAlign.center)])) : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, index) => _buildChatBubble(messages[index]),
              ),
            ),
            _buildInputArea(Tailwind.white),
          ],
        ),
      ),
    );
  }

  void _showSubjectPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SubjectPickerSheet(
          initialGrade: _selectedGrade,
          board: _selectedBoard,
          onSubjectSelected: (grade, subject) {
            setState(() {
              _selectedGrade = grade;
              _gradeResolved = true;
              _selectedSubject = subject;
            });
            _startNewChat();
          },
        );
      },
    );
  }

  Future<void> _reportAnswer(String id) async {
    if (_reportedAnswers.contains(id) || _reportingAnswers.contains(id)) return;
    setState(() => _reportingAnswers.add(id));
    try {
      await AnswerLibraryService().report(id);
      if (!mounted) return;
      setState(() => _reportedAnswers.add(id));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you. This answer has been sent for review.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not report the answer. Please try again.')));
    } finally {
      if (mounted) setState(() => _reportingAnswers.remove(id));
    }
  }

  Widget _buildChatBubble(ChatMessage message) {
    final isPaywall = message.text.contains('[PAYWALL]');
    final displayText = message.text.replaceFirst('[PAYWALL]', '');
    return Column(
      crossAxisAlignment: message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (message.imageUrl != null)
          GestureDetector(
            onTap: () => _showFullScreenImage(message.imageUrl!), 
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              constraints: const BoxConstraints(maxWidth: 250),
              child: ClipRRect(
                borderRadius: Tailwind.roundedXl,
                child: Image.network(message.imageUrl!, headers: _imageHeaders(message.imageUrl!), fit: BoxFit.cover),
              ),
            ),
          ),
        if (displayText.isNotEmpty)
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutExpo,
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: message.isUser ? Tailwind.indigo600 : Tailwind.white,
                borderRadius: Tailwind.rounded2Xl.copyWith(
                  bottomRight: message.isUser ? const Radius.circular(4) : const Radius.circular(16),
                  bottomLeft: message.isUser ? const Radius.circular(16) : const Radius.circular(4),
                ),
                boxShadow: Tailwind.shadowSm,
                border: message.isUser ? null : Border.all(color: Tailwind.slate200),
              ),
              child: displayText == "Tutor is thinking..."
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Tailwind.indigo500),
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          "Tutor is thinking...",
                          style: TextStyle(
                            color: Tailwind.slate500,
                            fontSize: 15,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    )
                  : MarkdownBody(
                      data: displayText,
                      styleSheet: MarkdownStyleSheet( 
                        p: TextStyle(color: message.isUser ? Tailwind.white : Tailwind.slate800, fontSize: 16, height: 1.5),
                        h1: TextStyle(color: message.isUser ? Tailwind.white : Tailwind.slate900, fontSize: 20, fontWeight: FontWeight.bold),
                        strong: TextStyle(fontWeight: FontWeight.bold, color: message.isUser ? Tailwind.indigo50 : Tailwind.indigo600),
                        listBullet: TextStyle(color: message.isUser ? Tailwind.white : Tailwind.slate800, fontSize: 16),
                        code: TextStyle(backgroundColor: Tailwind.slate100, color: Tailwind.rose500, fontFamily: 'monospace', fontSize: 14),
                        blockquoteDecoration: BoxDecoration(
                          color: Tailwind.slate50,
                          borderRadius: Tailwind.roundedMd,
                          border: const Border(left: BorderSide(color: Tailwind.indigo500, width: 4)),
                        ),
                        blockquote: const TextStyle(color: Tailwind.slate700, fontSize: 15, fontStyle: FontStyle.italic),
                      ),
                    ),
            ),
          ),
        if (!message.isUser && message.answerCacheId != null)
          Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Reviewed answer', style: TextStyle(color: Tailwind.slate500, fontSize: 12)),
            TextButton.icon(
              onPressed: _reportedAnswers.contains(message.answerCacheId) || _reportingAnswers.contains(message.answerCacheId)
                ? null : () => _reportAnswer(message.answerCacheId!),
              icon: const Icon(Icons.flag_outlined, size: 16),
              label: Text(_reportedAnswers.contains(message.answerCacheId) ? 'Reported' : 'Report answer'),
            ),
          ]),
        if (isPaywall)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen())),
              icon: const Icon(Icons.star, color: Tailwind.white, size: 18),
              label: const Text('Upgrade to Arivora Pro', style: TextStyle(color: Tailwind.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Tailwind.amber500,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: Tailwind.roundedXl)
              ),
            ),
          )
        else
          const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildInputArea(Color fillColor) {
    final bool isSessionLimitReached = _serverSessionLimitReached;
    
    final bool blockInput = isSessionLimitReached;

    return Column(
      children: [
        if (!isLoading && !blockInput && messages.length > 2 && !messages.last.isUser)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Choose a follow-up, then tap Send.', style: TextStyle(fontSize: 12, color: Tailwind.slate500)),
              Wrap(spacing: 8, children: [
                for (final action in const {
                  'Hint': 'Give me just one small hint for the last practice question. Do not reveal the answer.',
                  'Short explanation': 'Explain your last answer in at most three short sentences. Focus on the main idea or my mistake.',
                  'Full solution': 'Explain the last question with a full step-by-step solution and check the answer.',
                }.entries)
                  ActionChip(label: Text(action.key), onPressed: () {
                    if (_controller.text.trim().isNotEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Send or clear your current question before choosing a follow-up.')));
                      return;
                    }
                    _controller.text = action.value;
                    _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
                  }),
              ]),
            ]),
          ),
        if (_pendingImageUrl != null && !blockInput)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      height: 80,
                      width: 80,
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        borderRadius: Tailwind.roundedXl,
                        boxShadow: Tailwind.shadowSm,
                        image: DecorationImage(
                          image: NetworkImage(_pendingImageUrl!, headers: _imageHeaders(_pendingImageUrl!)),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      right: -4,
                      top: -4,
                      child: GestureDetector(
                        onTap: () => setState(() => _pendingImageUrl = null),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Tailwind.rose500, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 14, color: Tailwind.white),
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(width: 12),
                const Text("Image ready to send", style: TextStyle(color: Tailwind.slate500, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: blockInput
                ? Container(
                    key: const ValueKey("SessionLimitCTA"),
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Tailwind.amber500,
                        foregroundColor: Tailwind.slate900,
                        shape: RoundedRectangleBorder(
                          borderRadius: Tailwind.roundedFull,
                        ),
                        elevation: 0,
                      ),
                      onPressed: _startNewChat,
                      icon: const Icon(Icons.refresh),
                      label: const Text(
                        "Start a new chat to continue",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  )
                : Container(
                    key: const ValueKey("StandardChatField"),
                    decoration: BoxDecoration(
                      color: fillColor, 
                      borderRadius: Tailwind.roundedFull,
                      boxShadow: Tailwind.shadowSm,
                      border: Border.all(color: Tailwind.slate200),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Attach a question photo',
                          icon: const Icon(Icons.add_a_photo, color: Tailwind.indigo500), 
                          onPressed: isLoading ? null : () {
                            if (_subscriptionTier == 'free') {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: Tailwind.white,
                                  shape: RoundedRectangleBorder(borderRadius: Tailwind.roundedXl),
                                  title: const Text("Premium Feature", style: TextStyle(color: Tailwind.slate800, fontWeight: FontWeight.bold)),
                                  content: const Text("Upgrade to use the feature. Image analysis unlocks homework scanning and instant solutions!", style: TextStyle(color: Tailwind.slate600)),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("Cancel", style: TextStyle(color: Tailwind.slate500)),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Tailwind.indigo600, foregroundColor: Tailwind.white, shape: RoundedRectangleBorder(borderRadius: Tailwind.roundedLg)),
                                      onPressed: () {
                                        Navigator.pop(context);
                                        Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
                                      },
                                      child: const Text("Upgrade", style: TextStyle(fontWeight: FontWeight.bold)),
                                    )
                                  ],
                                ),
                              );
                              return;
                            }
                            _pickImage();
                          },
                        ),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            enabled: !isLoading,
                            style: const TextStyle(color: Tailwind.slate800),
                            decoration: const InputDecoration(
                              hintText: 'Ask Preethi a question...',
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: Tailwind.slate400),
                              contentPadding: EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onSubmitted: (val) => sendMessage(text: val),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tamil keyboard / தமிழ் விசைப்பலகை',
                          icon: const Text('அ', style: TextStyle(fontSize: 22, color: Tailwind.indigo600, fontWeight: FontWeight.bold)),
                          onPressed: isLoading ? null : () {
                            FocusScope.of(context).unfocus();
                            showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              builder: (sheetContext) => FractionallySizedBox(
                                heightFactor: 0.85,
                                child: SafeArea(child: TamilKeyboard(
                                  controller: _controller,
                                  onDone: () => Navigator.pop(sheetContext),
                                )),
                              ),
                            );
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: isLoading 
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(color: Tailwind.indigo600, strokeWidth: 2.5),
                                ),
                              )
                            : Container(
                                margin: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Tailwind.indigo600,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  tooltip: 'Send question',
                                  icon: const Icon(Icons.send, color: Tailwind.white, size: 18),
                                  onPressed: () => sendMessage(), 
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
