import 'package:dio/dio.dart';

import '../models/app_settings.dart';
import '../models/message.dart';

class AiException implements Exception {
  AiException(this.message, {this.cancelled = false});

  final String message;
  final bool cancelled;

  @override
  String toString() => message;
}

/// Talks to Anthropic, OpenAI-compatible and Google Gemini endpoints.
/// Keys are passed per call and never logged or stored here.
class AiService {
  AiService(this._dio);

  final Dio _dio;

  Future<String> complete({
    required AppSettings settings,
    required String apiKey,
    required String systemPrompt,
    required List<ChatMessage> history,
    CancelToken? cancelToken,
  }) async {
    final text = await _dispatch(
      settings: settings,
      apiKey: apiKey,
      systemPrompt: systemPrompt,
      history: history,
      maxTokens: settings.maxTokens,
      cancelToken: cancelToken,
    );
    if (text.trim().isEmpty) {
      throw AiException(
        'The model returned an empty reply. Try again, or raise the reply length in Settings.',
      );
    }
    return text.trim();
  }

  /// Sends a tiny request to verify the key, model and endpoint.
  Future<void> testConnection({
    required AppSettings settings,
    required String apiKey,
  }) async {
    await _dispatch(
      settings: settings,
      apiKey: apiKey,
      systemPrompt: 'Reply with the single word OK.',
      history: [
        ChatMessage(
          id: 'test',
          role: MessageRole.user,
          content: 'Ping',
          createdAt: DateTime.now(),
        ),
      ],
      maxTokens: 256,
    );
  }

  Future<String> _dispatch({
    required AppSettings settings,
    required String apiKey,
    required String systemPrompt,
    required List<ChatMessage> history,
    required int maxTokens,
    CancelToken? cancelToken,
  }) async {
    try {
      switch (settings.provider) {
        case AiProvider.anthropic:
          return await _anthropic(settings, apiKey, systemPrompt, history, maxTokens, cancelToken);
        case AiProvider.openai:
          return await _openAi(settings, apiKey, systemPrompt, history, maxTokens, cancelToken);
        case AiProvider.gemini:
          return await _gemini(settings, apiKey, systemPrompt, history, maxTokens, cancelToken);
      }
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  // ---- Anthropic ---------------------------------------------------------

  Future<String> _anthropic(
    AppSettings s,
    String apiKey,
    String system,
    List<ChatMessage> history,
    int maxTokens,
    CancelToken? cancel,
  ) async {
    final body = <String, dynamic>{
      'model': s.model,
      'max_tokens': maxTokens,
      'system': system,
      'messages': [
        for (final m in history)
          {'role': m.isUser ? 'user' : 'assistant', 'content': m.apiText},
      ],
      if (!s.useDefaultTemperature) 'temperature': s.temperature,
    };
    final res = await _dio.post<dynamic>(
      'https://api.anthropic.com/v1/messages',
      data: body,
      cancelToken: cancel,
      options: Options(headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      }),
    );
    final data = res.data;
    if (data is Map) {
      final content = data['content'];
      if (content is List) {
        final out = StringBuffer();
        for (final part in content) {
          if (part is Map && part['type'] == 'text' && part['text'] is String) {
            out.write(part['text'] as String);
          }
        }
        if (out.isEmpty && data['stop_reason'] == 'max_tokens') {
          throw AiException(
            'The reply hit the length limit before finishing. Increase "Max reply length" in Settings.',
          );
        }
        return out.toString();
      }
    }
    return '';
  }

  // ---- OpenAI-compatible -------------------------------------------------

  Future<String> _openAi(
    AppSettings s,
    String apiKey,
    String system,
    List<ChatMessage> history,
    int maxTokens,
    CancelToken? cancel,
  ) async {
    final custom = s.openAiBaseUrl.trim();
    final base = (custom.isEmpty ? AppSettings.defaultOpenAiBaseUrl : custom)
        .replaceAll(RegExp(r'/+$'), '');
    final isOfficial = Uri.tryParse(base)?.host == 'api.openai.com';
    final body = <String, dynamic>{
      'model': s.model,
      'messages': [
        {'role': 'system', 'content': system},
        for (final m in history)
          {'role': m.isUser ? 'user' : 'assistant', 'content': m.apiText},
      ],
      // Newer official OpenAI models require max_completion_tokens;
      // other compatible servers generally expect max_tokens.
      (isOfficial ? 'max_completion_tokens' : 'max_tokens'): maxTokens,
      if (!s.useDefaultTemperature) 'temperature': s.temperature,
    };
    final res = await _dio.post<dynamic>(
      '$base/chat/completions',
      data: body,
      cancelToken: cancel,
      options: Options(headers: {
        'Authorization': 'Bearer $apiKey',
        'content-type': 'application/json',
      }),
    );
    final data = res.data;
    if (data is Map) {
      final choices = data['choices'];
      if (choices is List && choices.isNotEmpty && choices.first is Map) {
        final message = (choices.first as Map)['message'];
        if (message is Map) {
          final content = message['content'];
          if (content is String) return content;
          if (content is List) {
            final out = StringBuffer();
            for (final part in content) {
              if (part is Map && part['text'] is String) out.write(part['text'] as String);
            }
            return out.toString();
          }
        }
      }
    }
    return '';
  }

  // ---- Google Gemini -----------------------------------------------------

  Future<String> _gemini(
    AppSettings s,
    String apiKey,
    String system,
    List<ChatMessage> history,
    int maxTokens,
    CancelToken? cancel,
  ) async {
    final model = s.model.replaceFirst(RegExp(r'^models/'), '');
    final body = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': [
        for (final m in history)
          {
            'role': m.isUser ? 'user' : 'model',
            'parts': [
              {'text': m.apiText},
            ],
          },
      ],
      'generationConfig': {
        'maxOutputTokens': maxTokens,
        if (!s.useDefaultTemperature) 'temperature': s.temperature,
      },
    };
    final res = await _dio.post<dynamic>(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      data: body,
      cancelToken: cancel,
      options: Options(headers: {
        'x-goog-api-key': apiKey,
        'content-type': 'application/json',
      }),
    );
    final data = res.data;
    if (data is Map) {
      final candidates = data['candidates'];
      if (candidates is List && candidates.isNotEmpty && candidates.first is Map) {
        final candidate = candidates.first as Map;
        final content = candidate['content'];
        final out = StringBuffer();
        if (content is Map && content['parts'] is List) {
          for (final part in content['parts'] as List) {
            if (part is Map && part['text'] is String) out.write(part['text'] as String);
          }
        }
        if (out.isEmpty && candidate['finishReason'] == 'MAX_TOKENS') {
          throw AiException(
            'The reply hit the length limit before finishing. Increase "Max reply length" in Settings.',
          );
        }
        return out.toString();
      }
      final feedback = data['promptFeedback'];
      if (feedback is Map && feedback['blockReason'] != null) {
        throw AiException("The provider's safety filters blocked this request. Try rephrasing it.");
      }
    }
    return '';
  }

  // ---- Errors ------------------------------------------------------------

  AiException _mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.cancel:
      return AiException('Cancelled', cancelled: true);

    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return AiException(
        'The request timed out. Check your connection and try again.',
      );

    case DioExceptionType.connectionError:
      return AiException(
        'Could not reach the server. Check your internet connection.',
      );

    case DioExceptionType.badCertificate:
      return AiException(
        'A secure connection could not be established.',
      );

    case DioExceptionType.badResponse:
      return _fromStatus(
        e.response?.statusCode,
        _providerMessage(e.response?.data),
      );

    case DioExceptionType.unknown:
      return AiException(
        'Something went wrong while contacting the AI service.',
      );
  }
}

  AiException _fromStatus(int? code, String? detail) {
    final extra = (detail == null || detail.isEmpty) ? '' : '\n$detail';
    switch (code) {
      case 400:
        return AiException('The request was rejected by the provider.$extra');
      case 401:
      case 403:
        return AiException('Your API key was rejected. Check it in Settings.$extra');
      case 404:
        return AiException('Model or endpoint not found. Check the model name and base URL in Settings.$extra');
      case 413:
        return AiException('That message or attachment is too large for the model.$extra');
      case 429:
        return AiException('Rate limit or quota reached. Please wait a moment and try again.$extra');
      default:
        if (code != null && code >= 500) {
          return AiException('The AI service is having trouble right now. Please try again shortly.');
        }
        return AiException('Unexpected response from the AI service ($code).$extra');
    }
  }

  String? _providerMessage(dynamic data) {
    if (data is Map) {
      final error = data['error'];
      if (error is Map && error['message'] is String) return error['message'] as String;
      if (error is String) return error;
      if (data['message'] is String) return data['message'] as String;
    }
    return null;
  }
}
