typedef SpeechResultCallback = void Function(String transcript, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);
typedef SpeechVoidCallback = void Function();

class PlatformSpeechBridge {
  static bool get isSpeechRecognitionSupported => false;
  static bool get isSpeechSynthesisSupported => false;

  static bool startListening({
    required String languageCode,
    required SpeechResultCallback onResult,
    required SpeechErrorCallback onError,
    required SpeechVoidCallback onEnd,
  }) {
    onError('Browser microphone speech recognition is available on Chrome/Edge Web.');
    return false;
  }

  static void stopListening() {}

  static bool speak({
    required String text,
    required String languageCode,
    SpeechVoidCallback? onDone,
  }) {
    onDone?.call();
    return false;
  }

  static void stopSpeaking() {}
}
