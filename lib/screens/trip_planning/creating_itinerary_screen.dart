import 'package:flutter/material.dart';
import '../../services/gemini_service.dart';

class CreatingItineraryScreen extends StatefulWidget {
  final String tripVision;
  final VoidCallback? onCancel;
  final Function(Map<String, dynamic>)? onSuccess;
  final Function(String)? onError;

  const CreatingItineraryScreen({
    super.key,
    required this.tripVision,
    this.onCancel,
    this.onSuccess,
    this.onError,
  });

  @override
  State<CreatingItineraryScreen> createState() => _CreatingItineraryScreenState();
}

class _CreatingItineraryScreenState extends State<CreatingItineraryScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  // double _progress = 0.0; // Defined _progress variable - removed

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _animationController.repeat(reverse: true);
    
    // Start the API call
    _generateItinerary();
  }

  Future<void> _generateItinerary() async {
    try {
      print('CreatingItineraryScreen: Starting Gemini API call for: ${widget.tripVision}');
      final itineraryData = await GeminiService.generateItinerary(
        tripVision: widget.tripVision,
      );
      print('CreatingItineraryScreen: Gemini API call successful');
      
      if (mounted && widget.onSuccess != null) {
        widget.onSuccess!(itineraryData);
      }
    } catch (e) {
      print('CreatingItineraryScreen: Gemini API error: $e');
      if (mounted && widget.onError != null) {
        widget.onError!(e.toString());
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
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
          onPressed: () => widget.onCancel?.call(),
        ),
        title: const Text(
          'Creating Itinerary...', // Corrected title to match screenshot
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        // Removed actions section with avatar
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Container(
                margin: const EdgeInsets.all(24.0),
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated loading spinner
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Opacity(
                            opacity: _fadeAnimation.value,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFF065F46).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF065F46)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // Main title
                    const Text(
                      'Creating Itinerary...',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Subtitle
                    const Text(
                      'Curating a perfect plan for you...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF6B7280),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    
                    const SizedBox(height: 48),
                    
                    // Loading dots animation
                    _buildLoadingDots(),
                  ],
                ),
              ),
            ),
          ),
          // Bottom buttons
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Implement follow up logic
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Follow up to refine'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC8E6C9), // Light green background
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: null, // Disabled
                    icon: const Icon(Icons.save_outlined, size: 18, color: Colors.grey), // Grey icon
                    label: const Text('Save Offline', style: TextStyle(color: Colors.grey)), // Grey text
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.grey), // Grey border
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            final delay = index * 0.2;
            final animationValue = (_animationController.value + delay) % 1.0;
            final opacity = (1.0 - (animationValue - 0.5).abs() * 2).clamp(0.0, 1.0);
            
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF065F46), // Changed to #065F46
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
