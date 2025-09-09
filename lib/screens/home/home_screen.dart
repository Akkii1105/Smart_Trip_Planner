import 'dart:async';
import 'package:flutter/material.dart';
import 'package:travelapp/services/auth_service.dart';
import 'package:travelapp/services/gemini_service.dart';
import 'package:travelapp/screens/profile/profile_screen.dart';
import 'package:travelapp/screens/trip_planning/trip_vision_screen.dart';

// A reusable animation widget for staggered fade-in effects
class AnimatedFadeIn extends StatefulWidget {
  final int delay;
  final Widget child;

  const AnimatedFadeIn({required this.delay, required this.child, super.key});

  @override
  State<AnimatedFadeIn> createState() => _AnimatedFadeInState();
}

class _AnimatedFadeInState extends State<AnimatedFadeIn>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacityAnimation,
      child: SlideTransition(position: _slideAnimation, child: widget.child),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _destinations = [];
  bool _isLoading = false;
  String _errorMessage = '';
  Timer? _debounce;

  String _selectedFilter = 'All';

  // List of local images to cycle through for destination cards
  final List<String> _localImages = [
    'assets/images/paris.jpg',
    'assets/images/kyoto.jpg',
    'assets/images/swissalps.jpg',
    'assets/images/bali.jpg',
    'assets/images/costarica.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _searchWithGemini("popular travel destinations");
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 750), () {
      _searchWithGemini(_searchController.text);
    });
  }

  Future<void> _searchWithGemini(String query) async {
    String effectiveQuery = query.trim();
    if (effectiveQuery.isEmpty) {
      effectiveQuery = _selectedFilter == 'All'
          ? "popular travel destinations"
          : "popular ${_selectedFilter.toLowerCase()} destinations";
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _destinations = []; // Clear previous results
    });

    try {
      String finalQuery = effectiveQuery;
      if (_selectedFilter != 'All' &&
          !finalQuery.toLowerCase().contains(_selectedFilter.toLowerCase())) {
        finalQuery = '$finalQuery in the $_selectedFilter category';
      }

      final results = await GeminiService.searchDestinations(finalQuery);
      if (mounted) {
        setState(() {
          final List<Map<String, dynamic>> validDestinations = [];
          if (results is List) {
            for (final item in results) {
              if (item is Map<String, dynamic>) {
                validDestinations.add(item);
              }
            }
          }
          _destinations = validDestinations;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load destinations. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getUserInitials() {
    final name = authService.userDisplayName ?? 'User';
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  String _getUserFirstName() {
    return authService.userDisplayName?.split(' ').first ?? 'Traveller';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false, // Prevents default back button
        title: const Text(
          'Itinera AI',
          style: TextStyle(
            color: Color(0xFF1F2937),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );
              },
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF065F46),
                child: Text(
                  _getUserInitials(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              AnimatedFadeIn(
                delay: 100,
                child: Text(
                  'Hey ${_getUserFirstName()} 👋',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const AnimatedFadeIn(
                delay: 200,
                child: Text(
                  'Where do you want to go?',
                  style: TextStyle(fontSize: 18, color: Color(0xFF6B7280)),
                ),
              ),
              const SizedBox(height: 24),
              AnimatedFadeIn(
                delay: 300,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search destinations, activities...',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF6B7280),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF3F4F6),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const AnimatedFadeIn(
                delay: 400,
                child: Text(
                  'Quick Filters',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedFadeIn(
                delay: 500,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildFilterChip('All', Icons.public, 'All'),
                    _buildFilterChip('Beach', Icons.beach_access, 'Beach'),
                    _buildFilterChip('Mountains', Icons.terrain, 'Mountains'),
                    _buildFilterChip('City', Icons.location_city, 'City'),
                    _buildFilterChip('Adventure', Icons.hiking, 'Adventure'),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const AnimatedFadeIn(
                delay: 600,
                child: Text(
                  'AI Powered Destinations',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedFadeIn(
                delay: 700,
                child: SizedBox(
                  height: 220,
                  child: _isLoading && _destinations.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage.isNotEmpty
                      ? Center(
                          child: Text(
                            _errorMessage,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                      : _destinations.isNotEmpty
                      ? ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _destinations.length,
                          itemBuilder: (context, index) {
                            final destination = _destinations[index];
                            return _buildDestinationCard(destination, index);
                          },
                        )
                      : const Center(
                          child: Text(
                            'No destinations found. Try a different search!',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 80), // Space for FAB
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedFadeIn(
        delay: 800,
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TripVisionScreen()),
            );
          },
          backgroundColor: const Color(0xFF065F46),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text(
            'Create New Itinerary',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, IconData icon, String category) {
    final bool isSelected = _selectedFilter == category;
    return ActionChip(
      onPressed: () {
        setState(() {
          _selectedFilter = category;
        });
        _searchWithGemini(_searchController.text);
      },
      avatar: Icon(
        icon,
        color: isSelected ? Colors.white : const Color(0xFF065F46),
        size: 18,
      ),
      label: Text(label),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : const Color(0xFF065F46),
        fontWeight: FontWeight.w600,
      ),
      side: isSelected
          ? BorderSide.none
          : BorderSide(color: const Color(0xFF065F46).withOpacity(0.3)),
      backgroundColor: isSelected
          ? const Color(0xFF065F46)
          : const Color(0xFF065F46).withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  Widget _buildDestinationCard(Map<String, dynamic> destination, int index) {
    final String title = destination['title'] ?? 'No Title';
    final String subtitle = destination['subtitle'] ?? 'No Subtitle';
    // Cycle through the local images using the index
    final String imageUrl = _localImages[index % _localImages.length];

    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 16),
      child: Card(
        elevation: 4,
        shadowColor: Colors.black.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    // This will handle cases where the asset is not found
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.image_not_supported),
                      ),
                    );
                  },
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.center,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
