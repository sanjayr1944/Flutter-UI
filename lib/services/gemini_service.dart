import 'package:dio/dio.dart';

class GeminiService {
  // Reads the API key passed at compile/run time via --dart-define=GEMINI_API_KEY=...
  // Avoid hardcoding keys directly in source code so they don't leak into Git.
  static const String apiKey = String.fromEnvironment('GEMINI_API_KEY');

  // Reads the model ID from --dart-define, falling back to an active default model.
  // Making this configurable lets you switch models without editing Dart files.
  static const String model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  // Defines the AI's persona, tone, and rules across the entire conversation.
  static const String systemPrompt = '''
You are a friendly Flutter programming mentor. Explain concepts in simple English.
Provide short, accurate Dart examples when useful. Do not invent API methods.
''';

  // Configure a reusable Dio HTTP client with base URL, timeouts, and auth headers.
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      // Prevent the app from hanging forever on slow networks or large replies.
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 90),
      headers: {
        'Content-Type': 'application/json',
        // Passing the key in the header keeps it out of URLs and server access logs.
        'x-goog-api-key': apiKey,
      },
    ),
  );

  /// Sends the conversation [history] to Gemini and returns the assistant's text reply.
  Future<String> sendPrompt(List<Map<String, dynamic>> history) async {
    // Fail fast locally before making a network call if the API key wasn't provided.
    if (apiKey.isEmpty) {
      throw Exception(
        'Missing Gemini API key. Run with --dart-define=GEMINI_API_KEY=YOUR_KEY.',
      );
    }

    try {
      // POST to the Gemini generateContent REST endpoint for the selected model.
      final response = await _dio.post<Map<String, dynamic>>(
        '/models/$model:generateContent',
        data: {
          // Tells Gemini how to behave before reading the user's messages.
          'systemInstruction': {
            'parts': [
              {'text': systemPrompt}
            ],
          },
          // Full list of alternating 'user' and 'model' messages for multi-turn context.
          'contents': history,
        },
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Empty response received from Gemini.');
      }

      // Gemini wraps generated replies inside a 'candidates' list.
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('No candidates returned. Try rephrasing your prompt.');
      }

      // Safely drill down: firstCandidate -> content -> parts list.
      final firstCandidate = candidates.first as Map<String, dynamic>?;
      final content = firstCandidate?['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List? ?? [];

      // Models with reasoning enabled may include internal 'thought' parts.
      // We filter those out so only the final user-facing answer is displayed.
      final text = parts
          .whereType<Map<String, dynamic>>()
          .where((part) => part['thought'] != true)
          .map((part) => part['text'])
          .whereType<String>()
          .join('\n')
          .trim();

      if (text.isEmpty) {
        throw Exception('Gemini returned no readable text. Try another prompt.');
      }

      return text;
    } on DioException catch (e) {
      // Translate low-level HTTP/network errors into clear, actionable messages.
      final status = e.response?.statusCode;
      final apiMessage = e.response?.data is Map<String, dynamic>
          ? (e.response?.data['error']?['message'] as String?)
          : null;

      if (status == 400) {
        // Usually caused by an invalid JSON structure or unsupported model parameter.
        throw Exception(apiMessage ?? 'Invalid request. Check request payload and model.');
      }
      if (status == 401 || status == 403) {
        // API key is missing, revoked, or restricted from calling this API.
        throw Exception('Access denied ($status). Verify your API key and permissions.');
      }
      if (status == 404) {
        // The model string in GEMINI_MODEL doesn't exist or was retired.
        throw Exception('Model "$model" not found (404). Update GEMINI_MODEL.');
      }
      if (status == 429) {
        // Free-tier requests per minute/day exceeded.
        throw Exception('Rate limit or quota exceeded (429). Please wait and retry.');
      }
      if (status != null && status >= 500) {
        // Temporary issue on Google's servers.
        throw Exception('Gemini server error ($status). Try again shortly.');
      }

      // Handle timeouts and offline states when no HTTP status code was returned.
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw Exception('Request timed out. Check your connection and retry.');
        case DioExceptionType.connectionError:
          throw Exception('Network error. Verify your internet connection.');
        default:
          throw Exception('Request failed (${status ?? 'network error'}).');
      }
    }
  }

  // Clean up underlying HTTP connections when the service is no longer needed.
  void dispose() => _dio.close(force: true);
}