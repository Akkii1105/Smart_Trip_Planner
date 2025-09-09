import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'token_tracking_service.dart';

class GeminiService {
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
  static String? _apiKey;

  static Future<void> initialize() async {
    _apiKey = dotenv.env['GEMINI_API_KEY'];
    print(
      'GeminiService: API key loaded: ${_apiKey != null ? "Yes (${_apiKey!.length} characters)" : "No"}',
    );
    if (_apiKey == null || _apiKey!.isEmpty) {
      throw Exception('GEMINI_API_KEY not found in .env file');
    }
  }

  static String get apiKey {
    if (_apiKey == null) {
      throw Exception(
        'GeminiService not initialized. Call initialize() first.',
      );
    }
    return _apiKey!;
  }

  // NEW: Generate a destination image using Imagen 3
  static Future<String?> generateDestinationImage(
    String destinationName,
  ) async {
    try {
      final prompt =
          "A beautiful, scenic photograph of $destinationName, travel photography style, high quality.";

      final response = await http.post(
        Uri.parse(
          '$_baseUrl/models/imagen-3.0-generate-002:predict?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "instances": [
            {"prompt": prompt},
          ],
          "parameters": {"sampleCount": 1},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['predictions'] != null && data['predictions'].isNotEmpty) {
          final base64Image = data['predictions'][0]['bytesBase64Encoded'];
          // Return the full data URI for the image
          return 'data:image/png;base64,$base64Image';
        }
        return null; // No image was generated
      } else {
        throw Exception(
          'Failed to generate image: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      print('GeminiService: Exception during image generation: $e');
      return null;
    }
  }

  // Search for destinations using Gemini
  static Future<List<dynamic>> searchDestinations(String query) async {
    try {
      final prompt =
          '''
      You are a travel expert. Based on the user's query, suggest a list of 5 travel destinations.
      User's query: "$query"
      Provide the response strictly as a JSON array where each object has "title" and "subtitle" keys.
      For example: [{"title": "Paris, France", "subtitle": "The City of Lights"}]
      ''';

      final response = await http.post(
        Uri.parse(
          '$_baseUrl/models/gemini-1.5-flash-latest:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {"responseMimeType": "application/json"},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _trackTokenUsage(data, prompt);
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        // The response should be a JSON array string, so we decode it.
        return jsonDecode(text);
      } else {
        throw Exception(
          'Failed to search destinations: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      print('GeminiService: Exception during destination search: $e');
      throw Exception('Error searching for destinations: $e');
    }
  }

  // Generate itinerary using Gemini
  static Future<Map<String, dynamic>> generateItinerary({
    required String tripVision,
    String? followUpQuery,
  }) async {
    try {
      print('GeminiService: Starting API request for: $tripVision');
      final prompt = _buildPrompt(tripVision, followUpQuery);
      print('GeminiService: Prompt built, length: ${prompt.length}');

      final response = await http.post(
        Uri.parse(
          '$_baseUrl/models/gemini-1.5-flash-latest:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.7,
            'topK': 40,
            'topP': 0.95,
            'maxOutputTokens': 8192,
            "responseMimeType": "application/json",
          },
        }),
      );

      print('GeminiService: Response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('GeminiService: Response parsed successfully');

        // Track token usage
        _trackTokenUsage(data, prompt);

        return _parseItineraryResponse(data);
      } else {
        print(
          'GeminiService: API error - ${response.statusCode}: ${response.body}',
        );
        throw Exception(
          'Failed to generate itinerary: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      print('GeminiService: Exception occurred: $e');
      throw Exception('Error generating itinerary: $e');
    }
  }

  static String _buildPrompt(String tripVision, String? followUpQuery) {
    String basePrompt =
        '''
You are an expert travel planner. Create a detailed, day-by-day itinerary based on the user's trip vision.

Trip Vision: $tripVision

Please provide a comprehensive itinerary in the following JSON format:
{
  "title": "Trip Title",
  "startDate": "YYYY-MM-DD",
  "endDate": "YYYY-MM-DD",
  "days": [
    {
      "date": "YYYY-MM-DD",
      "summary": "Day Summary",
      "items": [
        {
          "time": "HH:MM",
          "activity": "Activity title",
          "location": "Location name"
        }
      ]
    }
  ]
}

Make the itinerary practical, detailed, and personalized to their preferences. Focus on the core activities and locations. Do not include "travelInfo" or "tips" sections in the JSON output. Ensure location field is always present.
''';

    if (followUpQuery != null && followUpQuery.isNotEmpty) {
      basePrompt +=
          '\n\nFollow-up Request: $followUpQuery\n\nPlease refine the itinerary based on this additional request.';
    }

    return basePrompt;
  }

  static Map<String, dynamic> _parseItineraryResponse(
    Map<String, dynamic> data,
  ) {
    try {
      final text = data['candidates'][0]['content']['parts'][0]['text'];
      return jsonDecode(text);
    } catch (e) {
      throw Exception('Failed to parse itinerary response: $e');
    }
  }

  // Generate follow-up response
  static Future<Map<String, dynamic>> refineItinerary({
    required Map<String, dynamic> originalItinerary,
    required String refinementQuery,
  }) async {
    try {
      final prompt =
          '''
Please refine the following itinerary based on the user's request.

Original Itinerary: ${jsonEncode(originalItinerary)}

Refinement Request: $refinementQuery

Please provide the updated itinerary in the following JSON format, incorporating the requested changes:
{
  "title": "Trip Title",
  "startDate": "YYYY-MM-DD",
  "endDate": "YYYY-MM-DD",
  "days": [
    {
      "date": "YYYY-MM-DD",
      "summary": "Day Summary",
      "items": [
        {
          "time": "HH:MM",
          "activity": "Activity title",
          "location": "Location name"
        }
      ]
    }
  ]
}

Make the itinerary practical, detailed, and personalized to their preferences. Focus on the core activities and locations. Do not include "travelInfo" or "tips" sections in the JSON output. Ensure location field is always present.
''';

      final response = await http.post(
        Uri.parse(
          '$_baseUrl/models/gemini-1.5-flash-latest:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.7,
            'topK': 40,
            'topP': 0.95,
            'maxOutputTokens': 8192,
            "responseMimeType": "application/json",
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Track token usage
        _trackTokenUsage(data, prompt);

        return _parseItineraryResponse(data);
      } else {
        throw Exception('Failed to refine itinerary: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error refining itinerary: $e');
    }
  }

  // Track token usage from Gemini API response
  static void _trackTokenUsage(
    Map<String, dynamic> responseData,
    String prompt,
  ) {
    try {
      // Extract token usage from response metadata
      final usageMetadata = responseData['usageMetadata'];
      if (usageMetadata != null) {
        final promptTokenCount = usageMetadata['promptTokenCount'] ?? 0;
        final candidatesTokenCount = usageMetadata['candidatesTokenCount'] ?? 0;

        // Track the token usage
        TokenTrackingService.trackTokenUsage(
          requestTokens: promptTokenCount,
          responseTokens: candidatesTokenCount,
        );

        print(
          'GeminiService: Tracked tokens - Request: $promptTokenCount, Response: $candidatesTokenCount',
        );
      } else {
        // Fallback: estimate tokens based on text length
        final estimatedRequestTokens = _estimateTokens(prompt);
        final estimatedResponseTokens = _estimateTokens(
          responseData.toString(),
        );

        TokenTrackingService.trackTokenUsage(
          requestTokens: estimatedRequestTokens,
          responseTokens: estimatedResponseTokens,
        );

        print(
          'GeminiService: Estimated tokens - Request: $estimatedRequestTokens, Response: $estimatedResponseTokens',
        );
      }
    } catch (e) {
      print('GeminiService: Error tracking token usage: $e');
    }
  }

  // Simple token estimation (rough approximation)
  static int _estimateTokens(String text) {
    // Rough estimation: 1 token ≈ 4 characters for English text
    return (text.length / 4).ceil();
  }
}
