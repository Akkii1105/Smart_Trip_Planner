import 'package:flutter/material.dart';
import 'package:travelapp/services/auth_service.dart';
import 'package:travelapp/services/token_tracking_service.dart';
import 'package:travelapp/models/token_usage.dart';
import 'dart:async'; // For Timer

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true; // Start with loading true
  TokenUsageSummary? _tokenSummary;
  bool _animate = false; // For entry animation

  // State for inline name editing
  bool _isEditingName = false;
  late final TextEditingController _nameController;
  final FocusNode _nameFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Initialize the controller with the current user's name
    _nameController = TextEditingController(
      text: _authService.userDisplayName ?? 'User',
    );
    _loadUserData();
  }

  @override
  void dispose() {
    // Dispose controllers and focus nodes to prevent memory leaks
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    // Simulate a small delay for a smoother loading experience
    await Future.delayed(const Duration(milliseconds: 300));
    final summary = await TokenTrackingService.getTokenSummary();
    if (mounted) {
      setState(() {
        _tokenSummary = summary;
        _isLoading = false;
        // Ensure controller is in sync if data is reloaded
        _nameController.text = _authService.userDisplayName ?? 'User';
      });
      // Start the animation after the data is loaded
      Timer(const Duration(milliseconds: 100), () {
        if (mounted) setState(() => _animate = true);
      });
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.redAccent : const Color(0xFF065F46),
        ),
      );
    }
  }

  Future<void> _updateUserName() async {
    // Unfocus the textfield to hide keyboard
    _nameFocusNode.unfocus();
    if (_nameController.text.trim().isEmpty) {
      _showSnackBar('Name cannot be empty', isError: true);
      // Revert to original name if input is invalid
      _nameController.text = _authService.userDisplayName ?? 'User';
      setState(() => _isEditingName = false);
      return;
    }

    final newName = _nameController.text.trim();
    final oldName = _authService.userDisplayName;

    setState(() => _isEditingName = false);

    // Don't do anything if name hasn't changed
    if (newName == oldName) return;

    try {
      // Use the updateDisplayName method from AuthService
      await _authService.updateDisplayName(newName);
      _showSnackBar('Name updated successfully!');
      // A simple setState will trigger a rebuild and _getUserInitials will get the new name.
      setState(() {});
    } catch (e) {
      _showSnackBar('Failed to update name: $e', isError: true);
      // Revert controller text if the update fails
      if (mounted) {
        setState(() {
          _nameController.text = oldName ?? 'User';
        });
      }
    }
  }

  String _getUserInitials() {
    final name = _authService.userDisplayName ?? 'User';
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  @override
  Widget build(BuildContext context) {
    // Define a cool color palette
    const Color accentGreen = Color(0xFF2DD4BF);
    const Color accentRed = Color(0xFFF43F5E);
    const Color cardColor = Colors.white;
    const Color primaryTextColor = Color(0xFF1F2937);
    const Color secondaryTextColor = Color(0xFF6B7280);
    const Color backgroundColor = Color(0xFFF9FAFB);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryTextColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(
            color: primaryTextColor,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: accentGreen))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 500),
                opacity: _animate ? 1.0 : 0.0,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // User Info Card
                    _buildUserInfoCard(
                      cardColor,
                      primaryTextColor,
                      secondaryTextColor,
                      accentGreen,
                    ),
                    const SizedBox(height: 24),
                    // Token Stats
                    _buildTokenStatCard(
                      'Request Tokens',
                      '${_tokenSummary?.requestTokensUsed ?? 0} / ${_tokenSummary?.requestTokensLimit ?? 1000}',
                      _tokenSummary?.requestTokensProgress ?? 0.0,
                      accentGreen,
                      cardColor,
                      primaryTextColor,
                      secondaryTextColor,
                    ),
                    const SizedBox(height: 16),
                    _buildTokenStatCard(
                      'Response Tokens',
                      '${_tokenSummary?.responseTokensUsed ?? 0} / ${_tokenSummary?.responseTokensLimit ?? 1000}',
                      _tokenSummary?.responseTokensProgress ?? 0.0,
                      accentRed,
                      cardColor,
                      primaryTextColor,
                      secondaryTextColor,
                    ),
                    const SizedBox(height: 16),
                    // Total Cost Card
                    _buildTotalCostCard(
                      '\$${(_tokenSummary?.totalCost ?? 0.0).toStringAsFixed(2)} USD',
                      cardColor,
                      primaryTextColor,
                      accentGreen,
                    ),
                    const SizedBox(height: 40),
                    // Log Out Button
                    _buildLogoutButton(accentRed),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  // A beautifully styled user info card with inline editing
  Widget _buildUserInfoCard(
    Color cardColor,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            spreadRadius: 5,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  accentColor,
                  Color.lerp(accentColor, Colors.black, 0.2)!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                _getUserInitials(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _isEditingName
                          ? TextField(
                              controller: _nameController,
                              focusNode: _nameFocusNode,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryTextColor,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                border: InputBorder.none,
                                focusedBorder: UnderlineInputBorder(
                                  borderSide: BorderSide(color: accentColor),
                                ),
                              ),
                              onSubmitted: (_) => _updateUserName(),
                            )
                          : Text(
                              _authService.userDisplayName ?? 'User',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryTextColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isEditingName
                            ? Icons.check_circle_outline
                            : Icons.edit_outlined,
                        color: secondaryTextColor,
                        size: 20,
                      ),
                      onPressed: () {
                        if (_isEditingName) {
                          _updateUserName();
                        } else {
                          setState(() {
                            _isEditingName = true;
                          });
                          // Request focus after the widget rebuilds
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => _nameFocusNode.requestFocus(),
                          );
                        }
                      },
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _authService.userEmail ?? 'user@example.com',
                  style: TextStyle(fontSize: 14, color: secondaryTextColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // A reusable card for token statistics
  Widget _buildTokenStatCard(
    String title,
    String usage,
    double progress,
    Color progressColor,
    Color cardColor,
    Color primaryTextColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  color: primaryTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                usage,
                style: TextStyle(
                  fontSize: 14,
                  color: secondaryTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: progressColor.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  // A simple and clean card for the total cost
  Widget _buildTotalCostCard(
    String cost,
    Color cardColor,
    Color primaryTextColor,
    Color costColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total Cost',
            style: TextStyle(
              fontSize: 16,
              color: primaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            cost,
            style: TextStyle(
              fontSize: 16,
              color: costColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // An elegant logout button
  Widget _buildLogoutButton(Color logoutColor) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () async {
          try {
            await _authService.signOut();
            if (mounted) {
              // This logic correctly navigates to the login screen and clears the navigation stack
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/login', (route) => false);
            }
          } catch (e) {
            _showSnackBar('Error signing out: $e', isError: true);
          }
        },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        icon: Icon(Icons.logout, color: logoutColor, size: 20),
        label: Text(
          'Log Out',
          style: TextStyle(
            color: logoutColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
