import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/token_usage.dart';

class TokenTrackingService {
  static const String _tokenUsageKey = 'token_usage_history';
  static const String _tokenSummaryKey = 'token_usage_summary';

  // Gemini 2.0 Flash pricing (as of 2024)
  static const double _requestTokenCost = 0.000075; // $0.075 per 1M tokens
  static const double _responseTokenCost = 0.0003; // $0.30 per 1M tokens

  static Future<void> trackTokenUsage({
    required int requestTokens,
    required int responseTokens,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Calculate cost
      final requestCost = (requestTokens / 1000000) * _requestTokenCost;
      final responseCost = (responseTokens / 1000000) * _responseTokenCost;
      final totalCost = requestCost + responseCost;

      // Create new token usage record
      final tokenUsage = TokenUsage(
        requestTokens: requestTokens,
        responseTokens: responseTokens,
        totalCost: totalCost,
        timestamp: DateTime.now(),
      );

      // Get existing history
      final existingHistoryJson = prefs.getString(_tokenUsageKey) ?? '[]';
      final List<dynamic> historyList = jsonDecode(existingHistoryJson);
      
      // Add new usage
      historyList.add(tokenUsage.toJson());
      
      // Keep only last 100 records to prevent storage bloat
      if (historyList.length > 100) {
        historyList.removeRange(0, historyList.length - 100);
      }
      
      // Save updated history
      await prefs.setString(_tokenUsageKey, jsonEncode(historyList));
      
      // Update summary
      await _updateTokenSummary(requestTokens, responseTokens, totalCost);
      
    } catch (e) {
      print('Error tracking token usage: $e');
    }
  }

  static Future<void> _updateTokenSummary(int requestTokens, int responseTokens, double cost) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Get existing summary
      final existingSummaryJson = prefs.getString(_tokenSummaryKey);
      TokenUsageSummary summary;
      
      if (existingSummaryJson != null) {
        final summaryData = jsonDecode(existingSummaryJson);
        summary = TokenUsageSummary.fromJson(summaryData);
      } else {
        summary = TokenUsageSummary(
          totalRequestTokens: 0,
          totalResponseTokens: 0,
          totalCost: 0.0,
        );
      }
      
      // Update summary
      final updatedSummary = TokenUsageSummary(
        totalRequestTokens: summary.totalRequestTokens + requestTokens,
        totalResponseTokens: summary.totalResponseTokens + responseTokens,
        totalCost: summary.totalCost + cost,
        requestTokensUsed: summary.totalRequestTokens + requestTokens,
        responseTokensUsed: summary.totalResponseTokens + responseTokens,
        requestTokensLimit: summary.requestTokensLimit,
        responseTokensLimit: summary.responseTokensLimit,
      );
      
      // Save updated summary
      await prefs.setString(_tokenSummaryKey, jsonEncode(updatedSummary.toJson()));
      
    } catch (e) {
      print('Error updating token summary: $e');
    }
  }

  static Future<TokenUsageSummary> getTokenSummary() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final summaryJson = prefs.getString(_tokenSummaryKey);
      
      if (summaryJson != null) {
        final summaryData = jsonDecode(summaryJson);
        return TokenUsageSummary.fromJson(summaryData);
      }
      
      return TokenUsageSummary(
        totalRequestTokens: 0,
        totalResponseTokens: 0,
        totalCost: 0.0,
      );
    } catch (e) {
      print('Error getting token summary: $e');
      return TokenUsageSummary(
        totalRequestTokens: 0,
        totalResponseTokens: 0,
        totalCost: 0.0,
      );
    }
  }

  static Future<List<TokenUsage>> getTokenUsageHistory({int limit = 50}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_tokenUsageKey) ?? '[]';
      final List<dynamic> historyList = jsonDecode(historyJson);
      
      // Convert to TokenUsage objects and sort by timestamp (newest first)
      final history = historyList
          .map((json) => TokenUsage.fromJson(json))
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      // Return limited results
      return history.take(limit).toList();
    } catch (e) {
      print('Error getting token usage history: $e');
      return [];
    }
  }

  static Future<void> resetTokenUsage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenUsageKey);
      await prefs.remove(_tokenSummaryKey);
    } catch (e) {
      print('Error resetting token usage: $e');
    }
  }

  static Future<void> setTokenLimits({
    int? requestTokensLimit,
    int? responseTokensLimit,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final summary = await getTokenSummary();
      
      final updatedSummary = TokenUsageSummary(
        totalRequestTokens: summary.totalRequestTokens,
        totalResponseTokens: summary.totalResponseTokens,
        totalCost: summary.totalCost,
        requestTokensUsed: summary.requestTokensUsed,
        responseTokensUsed: summary.responseTokensUsed,
        requestTokensLimit: requestTokensLimit ?? summary.requestTokensLimit,
        responseTokensLimit: responseTokensLimit ?? summary.responseTokensLimit,
      );
      
      await prefs.setString(_tokenSummaryKey, jsonEncode(updatedSummary.toJson()));
    } catch (e) {
      print('Error setting token limits: $e');
    }
  }
}
