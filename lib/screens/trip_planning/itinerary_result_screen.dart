import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
import 'package:travelapp/services/itinerary_service.dart';
import 'package:travelapp/screens/trip_planning/saved_itineraries_screen.dart';
import 'package:travelapp/screens/trip_planning/refinement_chat_screen.dart'; // Added import for RefinementChatScreen
// Removed all chat-related imports: speech_to_text, auth_service, gemini_service

class ItineraryResultScreen extends StatefulWidget {
  final Map<String, dynamic> itinerary;
  final String originalQuery;

  const ItineraryResultScreen({
    super.key,
    required this.itinerary,
    required this.originalQuery,
  });

  @override
  State<ItineraryResultScreen> createState() => _ItineraryResultScreenState();
}

class _ItineraryResultScreenState extends State<ItineraryResultScreen> {
  late Map<String, dynamic> _itinerary;


  @override
  void initState() {
    super.initState();
    _itinerary = widget.itinerary;
  }


  @override
  void dispose() {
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
          _itinerary['title'] ?? 'Itinerary', // Dynamic title
          style: const TextStyle(
            color: Color(0xFF1F2937),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_outline, color: Color(0xFF1F2937)),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SavedItinerariesScreen()));
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF065F46),
              child: const Text(
                'S',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Itinerary Created ',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const Text(
                          '🏝️',
                          style: TextStyle(fontSize: 24),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _buildItineraryContent(),


                  const SizedBox(height: 32),

                  _buildBottomActionButtons(),

                  const SizedBox(height: 8),
                  _buildSaveOfflineButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItineraryContent() {
    final title = _itinerary['title'] ?? 'Trip Title';
    final startDate = _itinerary['startDate'] ?? 'YYYY-MM-DD';
    final endDate = _itinerary['endDate'] ?? 'YYYY-MM-DD';
    final days = _itinerary['days'] as List<dynamic>? ?? [];

    if (days.isEmpty) {
      return const Text('No itinerary data available');
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$startDate to $endDate',
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 24),
          ...days.map<Widget>((day) {
            final dayData = day as Map<String, dynamic>;
            final date = dayData['date'] ?? 'YYYY-MM-DD';
            final summary = dayData['summary'] ?? 'Day Summary';
            final items = dayData['items'] as List<dynamic>? ?? [];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$date - $summary',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 16),
                ...items.map<Widget>((item) {
                  final itemData = item as Map<String, dynamic>;
                  return _buildActivityItem(itemData);
                }).toList(),
                if (day != days.last) const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
                ),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> item) {
    final time = item['time'] ?? '';
    final activity = item['activity'] ?? '';
    final location = item['location'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6, right: 8),
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: Color(0xFF1F2937),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$time: $activity',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1F2937),
                    height: 1.4,
                  ),
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    location,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatItineraryForCopy() {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln('Itinerary: ${_itinerary['title'] ?? 'Trip Title'}');
    buffer.writeln('Dates: ${_itinerary['startDate'] ?? 'YYYY-MM-DD'} to ${_itinerary['endDate'] ?? 'YYYY-MM-DD'}');
    buffer.writeln('\n');

    final days = _itinerary['days'] as List<dynamic>? ?? [];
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

  Widget _buildBottomActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            // Original navigation to RefinementChatScreen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RefinementChatScreen(
                  originalQuery: widget.originalQuery,
                  currentItinerary: _itinerary,
                ),
              ),
            );
          },
          icon: const Icon(Icons.chat_bubble_outline, size: 18),
          label: const Text('Follow up to refine'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF065F46),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveOfflineButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () async {
            try {
              await ItineraryService.saveItinerary(_itinerary, widget.originalQuery);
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
          icon: const Icon(Icons.save_outlined, size: 18, color: Color(0xFF1F2937)),
          label: const Text(
            'Save Offline',
            style: TextStyle(color: Color(0xFF1F2937), fontSize: 14, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFE5E7EB)),
            backgroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}

