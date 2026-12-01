# R8 keep rules for libraries that look classes up by name from native code.
#
# Release builds are minified. R8 cannot see JNI strings such as
# FindClass("ai/onnxruntime/TensorInfo"), so without these rules it deletes
# or renames the classes and the app aborts on the first OCR inference:
#
#   JNI DETECTED ERROR IN APPLICATION: java_class == null
#     in call to GetMethodID
#     from boolean[] ai.onnxruntime.OrtSession.run(...)
#
# Debug and profile builds are not minified, which is why the same import
# worked there.

# ONNX Runtime's Java API is called from libonnxruntime4j_jni.so by name.
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**

# OpenCV exports JNI symbols derived from these Java class names.
-keep class org.opencv.** { *; }
-dontwarn org.opencv.**

# PaddleOCR SDK and the Flutter MethodChannel bridge.
-keep class com.paddle.ocr.** { *; }
-keep class com.flespark.paddle_ocr_native.** { *; }
-dontwarn com.paddle.ocr.**
