# VibeVoice

A Flutter voice-reading app that records microphone audio and reports basic
acoustic measurements. Emotion classification is not yet integrated.

## Run

1. Install Flutter and Android Studio.
2. From this folder run:

   ```bash
   flutter pub get
   flutter run
   ```

3. Open `lib/main.dart` as the app entry point.

## Included

- Dark navy theme and VibeVoice header
- Four-color emotion gauge with Happy, Angry, Sad, Calm
- Reading challenge paragraph card
- Start/Stop Reading microphone recording
- Temporary mono 16 kHz PCM WAV capture on Android
- RMS loudness, dBFS, duration, and a basic pitch estimate after recording
- Silence and short-recording feedback
- Bottom navigation bar

## Emotion model status

The app deliberately does not infer emotion from loudness or pitch. The gauge
remains unselected until a real model is integrated; confidence is not fabricated.
No audio is uploaded, and the temporary WAV is deleted after feature extraction.

A candidate for future on-device inference is
[SpeechBrain's wav2vec2/IEMOCAP emotion classifier](https://huggingface.co/speechbrain/emotion-recognition-wav2vec2-IEMOCAP).
Its documented input is single-channel 16 kHz audio and its labels are neutral,
angry, happy, and sad (neutral can be mapped to Calm in this UI). It is a
SpeechBrain/PyTorch checkpoint, not a mobile-ready model; the published repository
contains a 378 MB wav2vec2 checkpoint and Python inference code. Before inference
can be added, the model must be converted and validated as an Android-compatible
ONNX artifact, including wav2vec2 feature processing, pooling, classifier, and
label ordering. Flutter would then need an ONNX Runtime plugin (for example the
`onnxruntime` package), plus the packaged model files and preprocessing code.
This export has not been produced or tested here, so the app makes no emotion
prediction. The model is trained on IEMOCAP, and its results are not a guarantee
of accuracy on other speakers, devices, or reading styles.

`android/app/src/main/AndroidManifest.xml` already declares
`android.permission.RECORD_AUDIO`; the app also requests microphone permission
at runtime.


## Related Repository

The Python backend for this project is available here:

[ VibeVoice Backend ](https://github.com/thanveer0007/vibevoice-backend)
