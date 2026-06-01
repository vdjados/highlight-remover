package ru.bmstu.highlightremover.vision

import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult

class FaceLandmarkerHelper(
    context: Context,
    private val listener: Listener
) {
    interface Listener {
        fun onResults(landmarks: List<NormalizedLandmark>)
        fun onError(message: String)
    }

    private var faceLandmarker: FaceLandmarker? = null
    @Volatile
    var latestLandmarks: List<NormalizedLandmark> = emptyList()
        private set

    init {
        try {
            val baseOptions = BaseOptions.builder()
                .setModelAssetPath("face_landmarker.task")
                .setDelegate(Delegate.CPU)
                .build()

            val options = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setNumFaces(1)
                .setMinFaceDetectionConfidence(0.5f)
                .setMinFacePresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setResultListener { result: FaceLandmarkerResult, _: com.google.mediapipe.framework.image.MPImage ->
                    val landmarks = result.faceLandmarks().firstOrNull() ?: emptyList()
                    latestLandmarks = landmarks
                    listener.onResults(landmarks)
                }
                .setErrorListener { error: RuntimeException ->
                    listener.onError(error.message ?: "MediaPipe error")
                }
                .build()

            faceLandmarker = FaceLandmarker.createFromOptions(context, options)
        } catch (e: Exception) {
            listener.onError("Ошибка инициализации MediaPipe: ${e.message}")
        }
    }

    fun detectAsync(bitmap: Bitmap) {
        val landmarker = faceLandmarker ?: return
        val mpImage = BitmapImageBuilder(bitmap).build()
        val timestamp = SystemClock.uptimeMillis()
        try {
            landmarker.detectAsync(mpImage, timestamp)
        } catch (e: Exception) {
            listener.onError(e.message ?: "detectAsync error")
        }
    }

    fun close() {
        faceLandmarker?.close()
        faceLandmarker = null
    }
}
