import 'dart:js_interop';
import 'dart:js_interop_unsafe';

typedef SpeechResultCallback = void Function(String transcript, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);
typedef SpeechVoidCallback = void Function();

@JS('window')
external JSObject get _window;

String _toBcp47Locale(String code) {
  switch (code.toLowerCase()) {
    case 'te':
      return 'te-IN';
    case 'hi':
      return 'hi-IN';
    case 'ta':
      return 'ta-IN';
    case 'kn':
      return 'kn-IN';
    case 'mr':
      return 'mr-IN';
    case 'en':
    default:
      return 'en-IN';
  }
}

class PlatformSpeechBridge {
  static JSObject? _activeRecognition;

  static JSFunction? _getRecognitionCtor() {
    final std = _window.getProperty('SpeechRecognition'.toJS);
    if (std != null && !std.isUndefinedOrNull) {
      return std as JSFunction;
    }
    final webkit = _window.getProperty('webkitSpeechRecognition'.toJS);
    if (webkit != null && !webkit.isUndefinedOrNull) {
      return webkit as JSFunction;
    }
    return null;
  }

  static bool get isSpeechRecognitionSupported => _getRecognitionCtor() != null;

  static bool get isSpeechSynthesisSupported {
    final synth = _window.getProperty('speechSynthesis'.toJS);
    return synth != null && !synth.isUndefinedOrNull;
  }

  static bool startListening({
    required String languageCode,
    required SpeechResultCallback onResult,
    required SpeechErrorCallback onError,
    required SpeechVoidCallback onEnd,
  }) {
    final ctor = _getRecognitionCtor();
    if (ctor == null) {
      onError('Web Speech Recognition is not supported in this browser. Please type your question or use Chrome/Edge.');
      return false;
    }

    stopListening();

    try {
      final recognition = ctor.callAsConstructor<JSObject>();
      recognition.setProperty('lang'.toJS, _toBcp47Locale(languageCode).toJS);
      recognition.setProperty('interimResults'.toJS, true.toJS);
      recognition.setProperty('continuous'.toJS, false.toJS);
      recognition.setProperty('maxAlternatives'.toJS, 1.toJS);

      recognition.setProperty(
        'onresult'.toJS,
        ((JSObject event) {
          try {
            final results = event.getProperty('results'.toJS) as JSObject?;
            if (results == null) return;
            final lenVal = results.getProperty('length'.toJS);
            final len = (lenVal as JSNumber?)?.toDartInt ?? 0;
            final buffer = StringBuffer();
            var finalFound = false;
            for (var i = 0; i < len; i++) {
              final item = results.getProperty(i.toJS) as JSObject?;
              if (item == null) continue;
              final isFinalVal = item.getProperty('isFinal'.toJS);
              if (isFinalVal != null && (isFinalVal as JSBoolean).toDart) {
                finalFound = true;
              }
              final alt = item.getProperty(0.toJS) as JSObject?;
              final tr = alt?.getProperty('transcript'.toJS) as JSString?;
              if (tr != null && tr.toDart.isNotEmpty) {
                if (buffer.isNotEmpty) buffer.write(' ');
                buffer.write(tr.toDart.trim());
              }
            }
            final combined = buffer.toString().trim();
            if (combined.isNotEmpty) {
              onResult(combined, finalFound);
            }
          } catch (e) {
            onError('Could not read microphone transcript: $e');
          }
        }).toJS,
      );

      recognition.setProperty(
        'onerror'.toJS,
        ((JSObject event) {
          final errVal = event.getProperty('error'.toJS) as JSString?;
          final code = errVal?.toDart ?? 'unknown';
          if (code == 'not-allowed' || code == 'service-not-allowed') {
            onError('Microphone permission denied. Allow mic access in your browser bar or type below.');
          } else if (code == 'no-speech') {
            onError('No speech detected. Tap the microphone and speak clearly.');
          } else if (code != 'aborted') {
            onError('Voice recognition error: $code');
          }
        }).toJS,
      );

      recognition.setProperty(
        'onend'.toJS,
        ((JSAny? _) {
          _activeRecognition = null;
          onEnd();
        }).toJS,
      );

      _activeRecognition = recognition;
      recognition.callMethod('start'.toJS);
      return true;
    } catch (e) {
      _activeRecognition = null;
      onError('Could not start microphone: $e');
      return false;
    }
  }

  static void stopListening() {
    try {
      _activeRecognition?.callMethod('stop'.toJS);
    } catch (_) {}
    _activeRecognition = null;
  }

  static bool speak({
    required String text,
    required String languageCode,
    SpeechVoidCallback? onDone,
  }) {
    final synth = _window.getProperty('speechSynthesis'.toJS) as JSObject?;
    final utterCtor = _window.getProperty('SpeechSynthesisUtterance'.toJS) as JSFunction?;
    if (synth == null || utterCtor == null) {
      onDone?.call();
      return false;
    }

    try {
      synth.callMethod('cancel'.toJS);
      final cleanText = text.replaceAll(RegExp(r'[*_`#•]+'), ' ').trim();
      if (cleanText.isEmpty) {
        onDone?.call();
        return false;
      }
      final utter = utterCtor.callAsConstructor<JSObject>(cleanText.toJS);
      utter.setProperty('lang'.toJS, _toBcp47Locale(languageCode).toJS);
      utter.setProperty('rate'.toJS, 0.98.toJS);
      utter.setProperty('pitch'.toJS, 1.0.toJS);
      if (onDone != null) {
        utter.setProperty('onend'.toJS, ((JSAny? _) => onDone()).toJS);
        utter.setProperty('onerror'.toJS, ((JSAny? _) => onDone()).toJS);
      }
      synth.callMethod('speak'.toJS, utter);
      return true;
    } catch (_) {
      onDone?.call();
      return false;
    }
  }

  static void stopSpeaking() {
    try {
      final synth = _window.getProperty('speechSynthesis'.toJS) as JSObject?;
      synth?.callMethod('cancel'.toJS);
    } catch (_) {}
  }
}
