import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Voice input interface, so widget tests can use a fake recognizer.
abstract class SpeechInput {
  /// Starts listening. [onText] gets the recognized words live (partial results).
  /// [onDone] is called when listening stops. Returns false if speech is unavailable.
  Future<bool> start({
    required void Function(String text) onText,
    required void Function() onDone,
    required void Function(String message) onError,
  });

  Future<void> stop();
}

/// On-device speech-to-text with the speech_to_text plugin (Android speech recognizer).
class DeviceSpeechInput implements SpeechInput {
  final SpeechToText _speech = SpeechToText();
  bool _ready = false;
  void Function()? _onDone;
  void Function(String message)? _onError;

  @override
  Future<bool> start({
    required void Function(String text) onText,
    required void Function() onDone,
    required void Function(String message) onError,
  }) async {
    _onDone = onDone;
    _onError = onError;
    if (!_ready) {
      // Asks for the RECORD_AUDIO permission the first time.
      _ready = await _speech.initialize(
        onStatus: (status) {
          if (status == SpeechToText.notListeningStatus || status == SpeechToText.doneStatus) {
            _onDone?.call();
          }
        },
        onError: (SpeechRecognitionError e) {
          _onError?.call(
            e.errorMsg == 'error_no_match' ? 'I did not catch that, please try again.' : e.errorMsg,
          );
          _onDone?.call();
        },
      );
      if (!_ready) return false;
    }
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) => onText(r.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'en_US', // the app is in English, even on a Turkish phone
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
    return true;
  }

  @override
  Future<void> stop() => _speech.stop();
}
