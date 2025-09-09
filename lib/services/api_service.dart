import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:travelapp/services/auth_service.dart';

class ApiService {
  final AuthService _authService = AuthService();
  static const String _baseUrl = 'https://your-api-endpoint.com/api'; // Replace with your actual API URL

  // Get headers with Firebase Auth token
  Future<Map<String, String>> _getHeaders() async {
    final token = await _authService.getIdToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // Example API call using Firebase Auth token
  Future<Map<String, dynamic>> getUserData() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        final refreshedToken = await _authService.getIdToken(forceRefresh: true);
        if (refreshedToken != null) {
          final newHeaders = await _getHeaders();
          final retryResponse = await http.get(
            Uri.parse('$_baseUrl/user'),
            headers: newHeaders,
          );
          if (retryResponse.statusCode == 200) {
            return json.decode(retryResponse.body);
          }
        }
        throw Exception('Authentication failed');
      } else {
        throw Exception('Failed to load user data: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('API call failed: $e');
    }
  }

  // Example POST request with Firebase Auth token
  Future<Map<String, dynamic>> createTrip(Map<String, dynamic> tripData) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/trips'),
        headers: headers,
        body: json.encode(tripData),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        final refreshedToken = await _authService.getIdToken(forceRefresh: true);
        if (refreshedToken != null) {
          final newHeaders = await _getHeaders();
          final retryResponse = await http.post(
            Uri.parse('$_baseUrl/trips'),
            headers: newHeaders,
            body: json.encode(tripData),
          );
          if (retryResponse.statusCode == 201) {
            return json.decode(retryResponse.body);
          }
        }
        throw Exception('Authentication failed');
      } else {
        throw Exception('Failed to create trip: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('API call failed: $e');
    }
  }

  // Example PUT request with Firebase Auth token
  Future<Map<String, dynamic>> updateTrip(String tripId, Map<String, dynamic> tripData) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse('$_baseUrl/trips/$tripId'),
        headers: headers,
        body: json.encode(tripData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        final refreshedToken = await _authService.getIdToken(forceRefresh: true);
        if (refreshedToken != null) {
          final newHeaders = await _getHeaders();
          final retryResponse = await http.put(
            Uri.parse('$_baseUrl/trips/$tripId'),
            headers: newHeaders,
            body: json.encode(tripData),
          );
          if (retryResponse.statusCode == 200) {
            return json.decode(retryResponse.body);
          }
        }
        throw Exception('Authentication failed');
      } else {
        throw Exception('Failed to update trip: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('API call failed: $e');
    }
  }

  // Example DELETE request with Firebase Auth token
  Future<void> deleteTrip(String tripId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('$_baseUrl/trips/$tripId'),
        headers: headers,
      );

      if (response.statusCode == 204) {
        return;
      } else if (response.statusCode == 401) {
        // Token expired, try to refresh
        final refreshedToken = await _authService.getIdToken(forceRefresh: true);
        if (refreshedToken != null) {
          final newHeaders = await _getHeaders();
          final retryResponse = await http.delete(
            Uri.parse('$_baseUrl/trips/$tripId'),
            headers: newHeaders,
          );
          if (retryResponse.statusCode == 204) {
            return;
          }
        }
        throw Exception('Authentication failed');
      } else {
        throw Exception('Failed to delete trip: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('API call failed: $e');
    }
  }

  // Generic method for making authenticated requests
  Future<http.Response> makeAuthenticatedRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    try {
      final headers = await _getHeaders();
      if (additionalHeaders != null) {
        headers.addAll(additionalHeaders);
      }

      final uri = Uri.parse('$_baseUrl$endpoint');
      http.Response response;

      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: headers);
          break;
        case 'POST':
          response = await http.post(
            uri,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'PUT':
          response = await http.put(
            uri,
            headers: headers,
            body: body != null ? json.encode(body) : null,
          );
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers);
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }

      // Handle token expiration
      if (response.statusCode == 401) {
        final refreshedToken = await _authService.getIdToken(forceRefresh: true);
        if (refreshedToken != null) {
          final newHeaders = await _getHeaders();
          if (additionalHeaders != null) {
            newHeaders.addAll(additionalHeaders);
          }

          switch (method.toUpperCase()) {
            case 'GET':
              response = await http.get(uri, headers: newHeaders);
              break;
            case 'POST':
              response = await http.post(
                uri,
                headers: newHeaders,
                body: body != null ? json.encode(body) : null,
              );
              break;
            case 'PUT':
              response = await http.put(
                uri,
                headers: newHeaders,
                body: body != null ? json.encode(body) : null,
              );
              break;
            case 'DELETE':
              response = await http.delete(uri, headers: newHeaders);
              break;
          }
        } else {
          throw Exception('Authentication failed - unable to refresh token');
        }
      }

      return response;
    } catch (e) {
      throw Exception('API request failed: $e');
    }
  }
}
