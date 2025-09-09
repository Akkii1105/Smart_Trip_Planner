import 'package:flutter/material.dart';
import 'package:travelapp/services/auth_service.dart';
import 'package:travelapp/services/itinerary_service.dart';
import 'package:travelapp/screens/trip_planning/creating_itinerary_screen.dart';
import 'package:travelapp/screens/trip_planning/itinerary_result_screen.dart';
import 'package:travelapp/screens/profile/profile_screen.dart';

class TripVisionScreen extends StatefulWidget {
  const TripVisionScreen({super.key});

  @override
  State<TripVisionScreen> createState() => _TripVisionScreenState();
}

class _TripVisionScreenState extends State<TripVisionScreen> {
  final TextEditingController _tripVisionController = TextEditingController();
  // final ItineraryService _itineraryService = ItineraryService(); // Removed unused field
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _savedItineraries = [];

  @override
  void initState() {
    super.initState();
    _loadSavedItineraries();
  }

  @override
  void dispose() {
    _tripVisionController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedItineraries() async {
    try {
      final itineraries = await ItineraryService.loadItineraries();
      final queries = await ItineraryService.loadOriginalQueries();

      if (itineraries.length != queries.length) {
        // Data inconsistency detected, clear all saved data
        await ItineraryService.clearAllItineraries();
        _showSnackBar('Inconsistent saved data cleared. Please create new itineraries.', isError: true);
        setState(() {
          _savedItineraries = [];
        });
        return;
      }

      List<Map<String, dynamic>> combined = [];
      for (int i = 0; i < itineraries.length; i++) {
        combined.add({
          'itinerary': itineraries[i],
          'query': i < queries.length ? queries[i] : 'N/A',
        });
      }

      setState(() {
        _savedItineraries = combined;
      });
    } catch (e) {
      print('Error loading itineraries: $e');
    }
  }

  Future<void> _createItinerary() async {
    if (_tripVisionController.text.trim().isEmpty) {
      _showSnackBar('Please describe your trip vision', isError: true);
      return;
    }

    final tripVision = _tripVisionController.text.trim();
    
    // Navigate to creating screen and handle the API call there
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CreatingItineraryScreen(
          tripVision: tripVision,
          onCancel: () => Navigator.of(context).pop(),
          onSuccess: (itineraryData) {
            // Navigate to result screen
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => ItineraryResultScreen(
                  itinerary: itineraryData,
                  originalQuery: tripVision,
                ),
              ),
            );
          },
          onError: (error) {
            // Go back to trip vision screen and show error
            Navigator.of(context).pop();
            _showSnackBar('Error generating itinerary: $error', isError: true);
          },
        ),
      ),
    );
  }

  Future<void> _deleteItinerary(int index) async {
    try {
      await ItineraryService.deleteItinerary(index);
      _loadSavedItineraries(); // Reload itineraries to update UI
      _showSnackBar('Itinerary deleted successfully!');
    } catch (e) {
      print('Error deleting itinerary: $e');
      _showSnackBar('Error deleting itinerary', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : const Color(0xFF065F46),
        ),
      );
    }
  }

  String _getUserDisplayName() {
    final displayName = _authService.userDisplayName;
    if (displayName != null && displayName.isNotEmpty) {
      return displayName.split(' ').first;
    }
    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              
              // Header with greeting and avatar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey ${_getUserDisplayName()} 👋',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF065F46), // Changed to #065F46
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF065F46), // Changed to #065F46
                      child: Text(
                        _getUserDisplayName().substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 40),
              
              // Trip vision section
              const Text(
                "What's your vision for this trip?",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Trip vision input field
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _tripVisionController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: 'Describe your dream trip...',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Create itinerary button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _createItinerary,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF065F46), // Changed to #065F46
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Create My Itinerary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Saved itineraries section
              const Text(
                'Offline Saved Itineraries',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Itineraries list
              if (_savedItineraries.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Text(
                      'No saved itineraries yet.\nCreate your first trip!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 16,
                      ),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _savedItineraries.length,
                  itemBuilder: (context, index) {
                    final itinerary = _savedItineraries[index];
                    return _buildItineraryCard(itinerary, index);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItineraryCard(Map<String, dynamic> combinedData, int index) {
    final itinerary = combinedData['itinerary'] as Map<String, dynamic>;
    final originalQuery = combinedData['query'] as String? ?? 'Untitled Itinerary';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => ItineraryResultScreen(itinerary: itinerary, originalQuery: originalQuery)));
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF065F46), // Changed to #065F46
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      originalQuery,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () {
                      _deleteItinerary(index);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
