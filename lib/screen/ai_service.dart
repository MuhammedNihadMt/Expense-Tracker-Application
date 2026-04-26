import 'package:dio/dio.dart';

class AIService {
  static const String apiKey =
      "";

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: "https://api.openai.com/v1",
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      },
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  static Future<String> sendMessage(String message) async {
    try {
      final response = await _dio.post(
        "/responses",
        data: {"model": "gpt-4.1-mini", "input": message},
      );

      final output = response.data["output"];

      if (output != null && output.isNotEmpty && output[0]["content"] != null) {
        return output[0]["content"][0]["text"] ?? "";
      }

      return "No response from AI";
    } on DioException catch (e) {
      print("ERROR: ${e.response?.data}");

      return e.response != null
          ? "API Error ${e.response?.statusCode}"
          : "Network Error";
    }
  }
}
