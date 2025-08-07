import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'premium.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class ChatBotPage extends StatefulWidget {
  final String userId;

  const ChatBotPage({super.key, required this.userId});

  @override
  State<ChatBotPage> createState() => _ChatBotPageState();
}

class _ChatBotPageState extends State<ChatBotPage>
    with TickerProviderStateMixin {
  // Live API Configuration
  static const String LOCAL_API_URL =
      "https://chatbot-2-386m.onrender.com/chat";

  // Controllers and state
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  // User profile data
  Map<String, dynamic>? _userProfile;
  String _userName = 'User';

  // Credit system
  int _freeMessagesRemaining = 2;
  bool _isPremium = false;
  bool _isLoadingPremiumStatus = true;

  // Animation controllers
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUserProfileAndWelcome(); // Changed this line
    _checkPremiumStatus(); // Add premium status check
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfileAndWelcome() async {
    try {
      final url = 'https://login-10-r5e6.onrender.com/profile/${widget.userId}';
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        final profile = data['user'];
        if (mounted) {
          setState(() {
            _userName = profile['name'] ?? 'User';
            _userProfile = profile;
          });
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
    }
    if (mounted) {
      _addWelcomeMessage(); // Add welcome message after profile is loaded
    }
  }

  void _addWelcomeMessage() {
    String profileInfo = "";
    if (_userProfile != null) {
      profileInfo =
          "\n\n📊 **Your Profile:**\n• Age: ${_userProfile!['age']} years\n• Weight: ${_userProfile!['weight']} kg\n• Goal: ${_userProfile!['goal']}\n• Gender: ${_userProfile!['gender']}\n\nI'll use this information to give you personalized nutrition advice!";
    }

    String creditInfo = "";
    if (!_isPremium) {
      creditInfo =
          "\n\n💬 **Free Messages:** You have $_freeMessagesRemaining free messages remaining. Subscribe for unlimited access!";
    } else {
      creditInfo =
          "\n\n✨ **Premium User:** You have unlimited access to AI Chatbot!";
    }

    final welcomeMessage = ChatMessage(
      text:
          "Hi $_userName! 🥗 I'm your AI Nutrition Assistant.\n\nI can help you with:\n• Personalized nutrition advice based on your profile\n• Meal planning for your specific goals\n• Calorie counting and macro tracking\n• Healthy recipe suggestions\n• Diet recommendations\n• Food analysis and nutrition facts$profileInfo$creditInfo\n\nWhat would you like to know about nutrition today?",
      isUser: false,
      timestamp: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _messages.add(welcomeMessage);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          children: [
            Expanded(
              child: _buildMessagesList(),
            ),
            _buildTypingIndicator(),
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF84C840),
      elevation: 0,
      automaticallyImplyLeading: false, // Remove back arrow
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.smart_toy,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Nutrition Assistant',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Powered by Local AI',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        if (!_isPremium && !_isLoadingPremiumStatus)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.message,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  '$_freeMessagesRemaining free',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else if (_isPremium && !_isLoadingPremiumStatus)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  'Premium',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _clearChat,
        ),
      ],
    );
  }

  Widget _buildMessagesList() {
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        return _buildMessageBubble(_messages[_messages.length - 1 - index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        final clampedValue = value.clamp(0.0, 1.0);
        return Transform.scale(
          scale: clampedValue,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - clampedValue)),
            child: Opacity(
              opacity: clampedValue,
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                child: Row(
                  mainAxisAlignment: message.isUser
                      ? MainAxisAlignment.end
                      : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!message.isUser) ...[
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.elasticOut,
                        builder: (context, avatarValue, child) {
                          final clampedAvatarValue =
                              avatarValue.clamp(0.0, 1.0);
                          return Transform.scale(
                            scale: clampedAvatarValue,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF84C840),
                                    const Color(0xFF4A7C23),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF84C840)
                                        .withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.smart_toy,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                    ],
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: message.isUser
                              ? LinearGradient(
                                  colors: [
                                    const Color(0xFF8B5CF6),
                                    const Color(0xFF7C3AED),
                                  ],
                                )
                              : null,
                          color: message.isUser ? null : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft:
                                Radius.circular(message.isUser ? 20 : 4),
                            bottomRight:
                                Radius.circular(message.isUser ? 4 : 20),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: message.isUser
                                  ? const Color(0xFF8B5CF6)
                                      .withValues(alpha: 0.3)
                                  : Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: message.isUser
                                ? Colors.white
                                : const Color(0xFF1F2937),
                            fontSize: 16,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    if (message.isUser) ...[
                      const SizedBox(width: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.elasticOut,
                        builder: (context, avatarValue, child) {
                          final clampedUserAvatarValue =
                              avatarValue.clamp(0.0, 1.0);
                          return Transform.scale(
                            scale: clampedUserAvatarValue,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.grey[300]!,
                                    Colors.grey[400]!,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.person,
                                color: Colors.grey[700],
                                size: 20,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypingIndicator() {
    if (!_isTyping) return const SizedBox.shrink();

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        final clampedValue = value.clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(0, 20 * (1 - clampedValue)),
          child: Opacity(
            opacity: clampedValue,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF84C840),
                          const Color(0xFF4A7C23),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF84C840).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.smart_toy,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: const Radius.circular(4),
                        bottomRight: const Radius.circular(20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTypingDot(0),
                        const SizedBox(width: 6),
                        _buildTypingDot(1),
                        const SizedBox(width: 6),
                        _buildTypingDot(2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypingDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 800 + (index * 200)),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        final animationValue = (value * 2 - 1).abs().clamp(0.0, 1.0);
        final alphaValue = (0.6 + (0.4 * animationValue)).clamp(0.0, 1.0);
        final shadowAlpha = (0.3 * animationValue).clamp(0.0, 1.0);

        return Transform.translate(
          offset: Offset(0, -6 * animationValue),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF84C840).withOpacity(alphaValue),
                  const Color(0xFF4A7C23).withOpacity(alphaValue),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF84C840).withOpacity(shadowAlpha),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.grey[200]!,
                  width: 1,
                ),
              ),
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: "Ask me about nutrition...",
                  hintStyle: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 16,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  prefixIcon: Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.grey[400],
                    size: 20,
                  ),
                ),
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1F2937),
                ),
                onSubmitted: _sendMessage,
                textInputAction: TextInputAction.send,
              ),
            ),
          ),
          const SizedBox(width: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 1.0, end: 1.0),
            duration: const Duration(milliseconds: 200),
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF84C840),
                        const Color(0xFF4A7C23),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF84C840).withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: () => _sendMessage(_messageController.text),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;

    // Check if user has credits or is premium
    if (!_isPremium && _freeMessagesRemaining <= 0) {
      // Directly redirect to premium screen without showing dialog
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Premium(userId: widget.userId),
        ),
      );
      return;
    }

    final userMessage = ChatMessage(
      text: text.trim(),
      isUser: true,
      timestamp: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _messages.add(userMessage);
        _isTyping = true;

        // Decrease free messages count if not premium
        if (!_isPremium) {
          _freeMessagesRemaining--;
        }
      });
    }

    _messageController.clear();
    _scrollToBottom();
    _getLocalAPIResponse(text.trim());
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _getLocalAPIResponse(String userMessage) async {
    try {
      final url = Uri.parse(LOCAL_API_URL);

      // Get user profile data for personalized responses
      Map<String, dynamic>? profile;
      try {
        final profileUrl =
            'https://login-10-r5e6.onrender.com/profile/${widget.userId}';
        final profileResponse = await http.get(
          Uri.parse(profileUrl),
          headers: {'Content-Type': 'application/json'},
        );

        if (profileResponse.statusCode == 200) {
          final data = json.decode(profileResponse.body);
          profile = data['user'];
        }
      } catch (e) {
        print('Error fetching profile: $e');
      }

      final requestBody = jsonEncode({
        "message": userMessage,
        "profile": {
          "age": profile?['age'] ?? 25,
          "weight": profile?['weight'] ?? 70,
          "goal": profile?['goal'] ?? 'maintain weight',
          "gender": profile?['gender'] ?? 'not specified',
          "name": profile?['name'] ?? 'User',
        }
      });

      print("🚀 Chatbot API Request:");
      print("URL: $url");
      print("Body: $requestBody");

      // Use direct HTTP request instead of NetworkService
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: requestBody,
          )
          .timeout(const Duration(seconds: 30));

      print("📡 Chatbot API Response:");
      print("Status: ${response.statusCode}");
      print("Body: ${response.body}");

      if (mounted) {
        setState(() {
          _isTyping = false;
        });
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiResponse = data['reply'] ??
            data['response'] ??
            "I'm sorry, I couldn't process your request. Please try again.";

        final aiMessage = ChatMessage(
          text: aiResponse,
          isUser: false,
          timestamp: DateTime.now(),
        );

        if (mounted) {
          setState(() {
            _messages.add(aiMessage);
          });
        }
      } else {
        // Handle API error with detailed response
        String errorDetails = "";
        try {
          final errorData = jsonDecode(response.body);
          errorDetails =
              errorData['error'] ?? errorData['message'] ?? response.body;
        } catch (e) {
          errorDetails =
              response.body.isNotEmpty ? response.body : 'Unknown error';
        }

        String helpMessage = _getHelpMessage(response.statusCode);

        final errorMessage = ChatMessage(
          text:
              "⚠️ Connection Error (${response.statusCode})\n\n$errorDetails\n\n$helpMessage",
          isUser: false,
          timestamp: DateTime.now(),
        );

        if (mounted) {
          setState(() {
            _messages.add(errorMessage);
          });
        }
      }

      _scrollToBottom();
    } on TimeoutException catch (e) {
      if (mounted) {
        setState(() {
          _isTyping = false;
        });
      }

      String errorType = "Timeout Error";
      String errorMessage =
          "The server is taking too long to respond. Please try again. Error: ${e.toString()}";

      final chatMessage = ChatMessage(
        text: """🔌 $errorType

$errorMessage

🛠️ **Troubleshooting Steps:**
1. Check if server is running on chatbot-2-386m.onrender.com
2. Verify the /chat endpoint exists
3. Check network connectivity
4. Try restarting the server

💡 **Server Status Check:**
Visit: https://chatbot-2-386m.onrender.com/health

For now, here's some general nutrition advice: Focus on eating a balanced diet with plenty of fruits, vegetables, lean proteins, and whole grains! 🥗""",
        isUser: false,
        timestamp: DateTime.now(),
      );

      if (mounted) {
        setState(() {
          _messages.add(chatMessage);
        });
      }

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTyping = false;
        });
      }

      String errorType = "Network Error";
      String errorMessage = "An unexpected error occurred: ${e.toString()}";

      if (e.toString().contains('connection failed')) {
        errorType = "Server Offline";
        errorMessage =
            "Cannot connect to the AI server. Please check if the server is running.";
      }

      final chatMessage = ChatMessage(
        text: """🔌 $errorType

$errorMessage

🛠️ **Troubleshooting Steps:**
1. Check if server is running on chatbot-2-386m.onrender.com
2. Verify the /chat endpoint exists
3. Check network connectivity
4. Try restarting the server

💡 **Server Status Check:**
Visit: https://chatbot-2-386m.onrender.com/health

For now, here's some general nutrition advice: Focus on eating a balanced diet with plenty of fruits, vegetables, lean proteins, and whole grains! 🥗""",
        isUser: false,
        timestamp: DateTime.now(),
      );

      if (mounted) {
        setState(() {
          _messages.add(chatMessage);
        });
      }

      _scrollToBottom();
    }
  }

  String _getHelpMessage(int statusCode) {
    switch (statusCode) {
      case 404:
        return """🔧 **Endpoint Not Found**

The server is running but the /chat endpoint is missing.

**Check your server has:**
```javascript
app.post('/chat', (req, res) => {
  const { message, profile } = req.body;
  // Your AI logic here
  res.json({ reply: 'Your response here' });
});
```

**Current request:** POST https://chatbot-2-386m.onrender.com/chat""";

      case 500:
        return """⚙️ **Server Error**

The server encountered an internal error. Check server logs for details.

**Common fixes:**
- Restart the server
- Check server console for error messages
- Verify all dependencies are installed""";

      case 400:
        return """📝 **Bad Request**

The server couldn't understand the request format.

**Check that your server expects:**
- Content-Type: application/json
- Body: {"message": "...", "profile": {...}}""";

      default:
        return """❓ **Unexpected Error**

Please check your server is running on chatbot-2-386m.onrender.com and try again.""";
    }
  }

  void _clearChat() {
    if (mounted) {
      setState(() {
        _messages.clear();
      });
    }
    if (mounted) {
      _addWelcomeMessage();
    }
  }

  Future<void> _checkPremiumStatus() async {
    try {
      // Use the new PremiumHelper to check premium status
      bool isPremium =
          await PremiumHelper.checkUserPremiumStatus(widget.userId);

      if (mounted) {
        setState(() {
          _isPremium = isPremium;
          _isLoadingPremiumStatus = false;
        });
      }
    } catch (e) {
      print('Error checking premium status: $e');
      if (mounted) {
        setState(() {
          _isPremium = false;
          _isLoadingPremiumStatus = false;
        });
      }
    }
  }
}
