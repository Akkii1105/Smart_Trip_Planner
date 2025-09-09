import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ItineraryService {
  static const String _itinerariesKey = 'saved_itineraries';
  static const String _queriesKey = 'saved_queries';

  static Future<void> saveItinerary(Map<String, dynamic> itinerary, String originalQuery) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> savedItineraries = prefs.getStringList(_itinerariesKey) ?? [];
    final List<String> savedQueries = prefs.getStringList(_queriesKey) ?? [];
    
    savedItineraries.add(jsonEncode(itinerary));
    savedQueries.add(originalQuery);

    await prefs.setStringList(_itinerariesKey, savedItineraries);
    await prefs.setStringList(_queriesKey, savedQueries);
  }

  static Future<List<Map<String, dynamic>>> loadItineraries() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> savedItinerariesJson = prefs.getStringList(_itinerariesKey) ?? [];
    return savedItinerariesJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  static Future<List<String>> loadOriginalQueries() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_queriesKey) ?? [];
  }

  static Future<void> deleteItinerary(int index) async {
    final prefs = await SharedPreferences.getInstance();
    
    final List<String> savedItineraries = prefs.getStringList(_itinerariesKey) ?? [];
    final List<String> savedQueries = prefs.getStringList(_queriesKey) ?? [];

    if (index >= 0 && index < savedItineraries.length) {
      savedItineraries.removeAt(index);
      savedQueries.removeAt(index);
      await prefs.setStringList(_itinerariesKey, savedItineraries);
      await prefs.setStringList(_queriesKey, savedQueries);
    }
  }

  static Future<void> clearAllItineraries() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_itinerariesKey);
    await prefs.remove(_queriesKey);
  }
}
