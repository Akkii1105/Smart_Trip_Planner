import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Added for Clipboard
import 'package:speech_to_text/speech_to_text.dart';
import 'package:travelapp/services/auth_service.dart';
import 'package:travelapp/services/gemini_service.dart';
import 'package:travelapp/services/itinerary_service.dart'; // Added for saving itineraries

class RefinementChatScreen extends StatefulWidget {
  final String originalQuery;
  final Map<String, dynamic> currentItinerary;

  const RefinementChatScreen({
    super.key,
    required this.originalQuery,
    required this.currentItinerary,
  });

  @override
  State<RefinementChatScreen> createState() => _RefinementChatScreenState();
}

class _RefinementChatScreenState extends State<RefinementChatScreen> {
  final TextEditingController _followUpController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _chatMessages = [];
  bool _isLoadingRefinement = false;

  late SpeechToText _speechToText;
  bool _isListening = false;

  String? _userDisplayName;
  String? _userPhotoUrl;

  @override
  void initState() {
    super.initState();
    _speechToText = SpeechToText();
    _initSpeechToText();
    _fetchUserProfile();
    _populateInitialChatMessages();
  }

  Future<void> _initSpeechToText() async {
    await _speechToText.initialize(onStatus: (status) {
      print('SpeechToText status: $status');
      if (status == 'done' || status == 'notListening') {
        setState(() {
          _isListening = false;
        });
      }
    }, onError: (errorNotification) {
      print('SpeechToText error: ${errorNotification.errorMsg}');
      setState(() {
        _isListening = false;
      });
    });
  }

  void _fetchUserProfile() {
    final currentUser = AuthService().currentUser;
    if (currentUser != null) {
      setState(() {
        _userDisplayName = currentUser.displayName;
        _userPhotoUrl = currentUser.photoURL;
      });
    }
  }

  void _populateInitialChatMessages() {
    _chatMessages.add({'sender': 'user', 'message': widget.originalQuery});
    _chatMessages.add({
      'sender': 'ai',
      'message': _formatItineraryForChat(widget.currentItinerary),
      'isItinerary': true, // Mark as itinerary for special rendering if needed
      'rawItinerary': widget.currentItinerary, // Store the raw itinerary
    }); // Formatted itinerary
    _chatMessages.add({'sender': 'ai', 'message': 'How can I help refine your itinerary?'}); // AI greeting

    // Scroll to the bottom of the chat after messages are added
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  String _formatItineraryForChat(Map<String, dynamic> itinerary) {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln(itinerary['title'] ?? 'Trip Title');
    buffer.writeln('Dates: ${itinerary['startDate'] ?? 'YYYY-MM-DD'} to ${itinerary['endDate'] ?? 'YYYY-MM-DD'}');
    buffer.writeln('\n');

    final days = itinerary['days'] as List<dynamic>? ?? [];
    for (var day in days) {
      final dayData = day as Map<String, dynamic>;
      buffer.writeln('Day: ${dayData['date'] ?? 'YYYY-MM-DD'} - ${dayData['summary'] ?? 'Day Summary'}');
      final items = dayData['items'] as List<dynamic>? ?? [];
      for (var item in items) {
        final itemData = item as Map<String, dynamic>;
        buffer.writeln('- ${itemData['time'] ?? ''}: ${itemData['activity'] ?? ''} ${itemData['location'] != null && itemData['location'].isNotEmpty ? '(${itemData['location']})' : ''}');
      }
      buffer.writeln('\n');
    }
    return buffer.toString();
  }

  @override
  void dispose() {
    _followUpController.dispose();
    _scrollController.dispose();
    _speechToText.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.currentItinerary['title'] ?? 'Refine Itinerary',
          style: const TextStyle(
            color: Color(0xFF1F2937),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF065F46),
              child: _userPhotoUrl == null && _userDisplayName != null
                  ? Text(_userDisplayName![0], style: const TextStyle(color: Colors.white)) // Initials
                  : null,
              backgroundImage: _userPhotoUrl != null ? NetworkImage(_userPhotoUrl!) : null,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
              itemCount: _chatMessages.length,
              itemBuilder: (context, index) {
                final message = _chatMessages[index];
                return _buildChatMessage(message);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _followUpController,
                    decoration: InputDecoration(
                      hintText: 'Follow up to refine',
                      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: const BorderSide(color: Color(0xFF065F46)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      suffixIcon: IconButton(
                        icon: Icon(_isListening ? Icons.mic_off : Icons.mic_none, color: Color(0xFF065F46)),
                        onPressed: () async {
                          if (_speechToText.isAvailable && !_isLoadingRefinement) {
                            if (_isListening) {
                              await _speechToText.stop();
                              setState(() {
                                _isListening = false;
                              });
                            } else {
                              setState(() {
                                _isListening = true;
                              });
                              await _speechToText.listen(
                                onResult: (result) {
                                  setState(() {
                                    _followUpController.text = result.recognizedWords;
                                  });
                                },
                                listenFor: const Duration(seconds: 5),
                                pauseFor: const Duration(seconds: 3),
                                partialResults: false,
                                localeId: 'en_US',
                              );
                            }
                          } else if (!_speechToText.isAvailable) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Speech recognition not available'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF065F46),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: _isLoadingRefinement
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white),
                    onPressed: _isLoadingRefinement || _followUpController.text.trim().isEmpty
                        ? null
                        : () async {
                            final userMessage = _followUpController.text.trim();
                            setState(() {
                              _chatMessages.add({'sender': 'user', 'message': userMessage});
                              _chatMessages.add({'sender': 'ai_typing'}); // AI typing indicator
                              _followUpController.clear();
                              _isLoadingRefinement = true;
                              _scrollToBottom();
                            });
                            
                            try {
                              final newItinerary = await GeminiService.refineItinerary(
                                refinementQuery: userMessage,
                                originalItinerary: widget.currentItinerary,
                              );
                              setState(() {
                                _isLoadingRefinement = false;
                                _chatMessages.removeLast(); // Remove typing indicator
                                _chatMessages.add({
                                  'sender': 'ai',
                                  'message': _formatItineraryForChat(newItinerary),
                                  'isItinerary': true, // Mark as itinerary for special rendering if needed
                                  'rawItinerary': newItinerary, // Store the raw itinerary
                                }); // AI response
                                _scrollToBottom();
                              });
                              // You might want to update the original itinerary in ItineraryResultScreen
                              // This would require Navigator.pop with a result or a shared state mechanism.
                            } catch (e) {
                              setState(() {
                                _isLoadingRefinement = false;
                                _chatMessages.removeLast(); // Remove typing indicator
                                _chatMessages.add({'sender': 'ai', 'message': 'Error: $e'}); // Error message
                                _scrollToBottom();
                              });
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatMessage(Map<String, dynamic> message) {
    final sender = message['sender'] as String;
    final text = message['message'] as String?;
    final isUser = sender == 'user';

    // Determine avatar
    Widget? avatarWidget;
    if (isUser) {
      avatarWidget = CircleAvatar(
        radius: 16,
        backgroundImage: _userPhotoUrl != null ? NetworkImage(_userPhotoUrl!) : null,
        child: _userPhotoUrl == null && _userDisplayName != null
            ? Text(_userDisplayName![0], style: const TextStyle(color: Colors.white)) // Initials
            : null,
        backgroundColor: const Color(0xFF065F46), // User avatar background
      );
    } else if (sender == 'ai' || sender == 'ai_typing') {
      avatarWidget = CircleAvatar(
        radius: 16,
        backgroundColor: const Color(0xFFFFA000), // AI avatar background
        child: sender == 'ai_typing'
            ? const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text('AI', style: TextStyle(color: Colors.white, fontSize: 12)),
      );
    }

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser && avatarWidget != null) ...[avatarWidget, const SizedBox(width: 8)],
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isUser ? const Color(0xFF065F46) : const Color(0xFFF0F0F0),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(12),
                    topRight: const Radius.circular(12),
                    bottomLeft: isUser ? const Radius.circular(12) : const Radius.circular(0),
                    bottomRight: isUser ? const Radius.circular(0) : const Radius.circular(12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text ?? (sender == 'ai_typing' ? 'Itinera AI is typing...' : ''),
                      style: TextStyle(
                        color: isUser ? Colors.white : const Color(0xFF1F2937),
                        fontSize: 14,
                      ),
                    ),
                    if (message['isItinerary'] == true && !isUser) ...[
                      const SizedBox(height: 12),
                      _buildMapsSection(),
                      const SizedBox(height: 12),
                      _buildCopySaveRegenerateButtons(message['rawItinerary']),
                    ],
                  ],
                ),
              ),
            ),
            if (isUser && avatarWidget != null) ...[const SizedBox(width: 8), avatarWidget],
          ],
        ),
      ),
    );
  }

  Widget _buildMapsSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: Colors.redAccent, size: 20),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  // Implement navigation to maps here (e.g., using url_launcher)
                  print('Open in maps tapped!');
                },
                child: const Text(
                  'Open in maps',
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Icon(Icons.open_in_new, color: Colors.blue, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Mumbai to Bali, Indonesia | 11hrs 5mins', // Placeholder, ideally dynamic
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopySaveRegenerateButtons(Map<String, dynamic>? itinerary) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Expanded(
          child: SizedBox(
            height: 24, // Set explicit height
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero, // Remove default padding
                alignment: Alignment.center, // Center content
              ),
              onPressed: () {
                if (itinerary == null) return;
                final itineraryText = _formatItineraryForChat(itinerary); // Use the existing formatter
                Clipboard.setData(ClipboardData(text: itineraryText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Itinerary copied to clipboard!')),
                );
              },
              icon: const Icon(Icons.copy_outlined, size: 16, color: Color(0xFF6B7280)), // Adjusted icon size
              label: const Text(
                'Copy',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 12), // Adjusted font size
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 24, // Set explicit height
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero, // Remove default padding
                alignment: Alignment.center, // Center content
              ),
              onPressed: () async {
                if (itinerary == null) return;
                try {
                  await ItineraryService.saveItinerary(itinerary, widget.originalQuery);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Itinerary saved offline!'),
                      backgroundColor: Color(0xFF065F46),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error saving itinerary offline: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.save_outlined, size: 16, color: Color(0xFF6B7280)), // Adjusted icon size
              label: const Text(
                'Save Offline',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 12), // Adjusted font size
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 24, // Set explicit height
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero, // Remove default padding
                alignment: Alignment.center, // Center content
              ),
              onPressed: () async {
                // Implement regeneration logic here
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Regenerating itinerary...'),
                    backgroundColor: Color(0xFF065F46),
                  ),
                );
              },
              icon: const Icon(Icons.refresh_outlined, size: 16, color: Color(0xFF6B7280)), // Adjusted icon size
              label: const Text(
                'Regenerate',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 12), // Adjusted font size
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }
}
