class TokenUsage {
  final int requestTokens;
  final int responseTokens;
  final double totalCost;
  final DateTime timestamp;

  TokenUsage({
    required this.requestTokens,
    required this.responseTokens,
    required this.totalCost,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'requestTokens': requestTokens,
      'responseTokens': responseTokens,
      'totalCost': totalCost,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory TokenUsage.fromJson(Map<String, dynamic> json) {
    return TokenUsage(
      requestTokens: json['requestTokens'] ?? 0,
      responseTokens: json['responseTokens'] ?? 0,
      totalCost: (json['totalCost'] ?? 0.0).toDouble(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] ?? 0),
    );
  }

  TokenUsage copyWith({
    int? requestTokens,
    int? responseTokens,
    double? totalCost,
    DateTime? timestamp,
  }) {
    return TokenUsage(
      requestTokens: requestTokens ?? this.requestTokens,
      responseTokens: responseTokens ?? this.responseTokens,
      totalCost: totalCost ?? this.totalCost,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

class TokenUsageSummary {
  final int totalRequestTokens;
  final int totalResponseTokens;
  final double totalCost;
  final int requestTokensUsed;
  final int responseTokensUsed;
  final int requestTokensLimit;
  final int responseTokensLimit;

  TokenUsageSummary({
    required this.totalRequestTokens,
    required this.totalResponseTokens,
    required this.totalCost,
    this.requestTokensUsed = 0,
    this.responseTokensUsed = 0,
    this.requestTokensLimit = 1000,
    this.responseTokensLimit = 1000,
  });

  double get requestTokensProgress => requestTokensLimit > 0 ? requestTokensUsed / requestTokensLimit : 0.0;
  double get responseTokensProgress => responseTokensLimit > 0 ? responseTokensUsed / responseTokensLimit : 0.0;

  Map<String, dynamic> toJson() {
    return {
      'totalRequestTokens': totalRequestTokens,
      'totalResponseTokens': totalResponseTokens,
      'totalCost': totalCost,
      'requestTokensUsed': requestTokensUsed,
      'responseTokensUsed': responseTokensUsed,
      'requestTokensLimit': requestTokensLimit,
      'responseTokensLimit': responseTokensLimit,
    };
  }

  factory TokenUsageSummary.fromJson(Map<String, dynamic> json) {
    return TokenUsageSummary(
      totalRequestTokens: json['totalRequestTokens'] ?? 0,
      totalResponseTokens: json['totalResponseTokens'] ?? 0,
      totalCost: (json['totalCost'] ?? 0.0).toDouble(),
      requestTokensUsed: json['requestTokensUsed'] ?? 0,
      responseTokensUsed: json['responseTokensUsed'] ?? 0,
      requestTokensLimit: json['requestTokensLimit'] ?? 1000,
      responseTokensLimit: json['responseTokensLimit'] ?? 1000,
    );
  }
}
