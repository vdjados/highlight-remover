package ru.bmstu.highlightremover

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.Bundle
import android.util.Size
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import org.opencv.android.OpenCVLoader
import ru.bmstu.highlightremover.databinding.ActivityMainBinding
import ru.bmstu.highlightremover.processing.FrameProcessor
import ru.bmstu.highlightremover.processing.HeadOverlayDrawer
import ru.bmstu.highlightremover.vision.FaceLandmarkerHelper
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : AppCompatActivity(), FaceLandmarkerHelper.Listener {

    private lateinit var binding: ActivityMainBinding
    private val cameraExecutor = Executors.newSingleThreadExecutor()
    private val isProcessing = AtomicBoolean(false)

    private var faceLandmarkerHelper: FaceLandmarkerHelper? = null
    private val frameProcessor = FrameProcessor()

    private var removalEnabled = true
    private var showHeadRegion = false
    private var latestLandmarks: List<NormalizedLandmark> = emptyList()

    private var frameCounter = 0

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) startCamera() else {
            Toast.makeText(this, "Нужно разрешение камеры", Toast.LENGTH_LONG).show()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)

        binding.previewView.visibility = android.view.View.GONE

        if (!OpenCVLoader.initLocal() && !OpenCVLoader.initDebug()) {
            Toast.makeText(this, "OpenCV не загрузился", Toast.LENGTH_LONG).show()
        }

        faceLandmarkerHelper = FaceLandmarkerHelper(this, this)

        binding.toggleRemovalButton.setOnClickListener {
            removalEnabled = !removalEnabled
            val msg = if (removalEnabled) {
                getString(R.string.toggle_removal_on)
            } else {
                getString(R.string.toggle_removal_off)
            }
            updateStatus(msg)
            Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
        }

        binding.toggleRegionButton.setOnClickListener {
            showHeadRegion = !showHeadRegion
            val msg = if (showHeadRegion) {
                getString(R.string.toggle_region_on)
            } else {
                getString(R.string.toggle_region_off)
            }
            updateStatus(msg)
            Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
        }

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
            == PackageManager.PERMISSION_GRANTED
        ) {
            startCamera()
        } else {
            permissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    private fun startCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(this)
        cameraProviderFuture.addListener({
            val cameraProvider = cameraProviderFuture.get()

            val analysis = ImageAnalysis.Builder()
                .setTargetResolution(Size(480, 640))
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                .build()

            analysis.setAnalyzer(cameraExecutor) { imageProxy ->
                processFrame(imageProxy)
            }

            try {
                cameraProvider.unbindAll()
                cameraProvider.bindToLifecycle(
                    this,
                    CameraSelector.DEFAULT_FRONT_CAMERA,
                    analysis
                )
            } catch (e: Exception) {
                runOnUiThread {
                    updateStatus("Ошибка камеры: ${e.message}")
                }
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun processFrame(imageProxy: ImageProxy) {
        if (!isProcessing.compareAndSet(false, true)) {
            imageProxy.close()
            return
        }

        try {
            val bitmap = imageProxy.toBitmap()
            val rotated = rotateBitmap(bitmap, imageProxy.imageInfo.rotationDegrees.toFloat())
            val frame = mirrorBitmap(rotated)

            frameCounter++
            if (frameCounter % 2 == 0) {
                faceLandmarkerHelper?.detectAsync(frame)
            }

            val landmarks = faceLandmarkerHelper?.latestLandmarks ?: latestLandmarks

            val displayBitmap = when {
                !removalEnabled || landmarks.size < 50 -> {
                    if (landmarks.size < 50) {
                        updateStatusLater("Лицо не найдено — смотрите в камеру")
                    }
                    frame
                }
                else -> {
                    val result = frameProcessor.process(frame, landmarks)
                    if (result.highlightPixels > 0) {
                        updateStatusLater(
                            "Засветы: ${result.highlightPixels} px (~${result.highlightPercent}% лица)"
                        )
                    } else {
                        updateStatusLater("Нет бликов — направьте яркий свет на лоб/щеку")
                    }
                    result.bitmap
                }
            }

            val finalBitmap = if (showHeadRegion && landmarks.size >= 50) {
                HeadOverlayDrawer.draw(displayBitmap, landmarks)
            } else {
                displayBitmap
            }

            runOnUiThread {
                binding.processedView.setImageBitmap(finalBitmap)
            }
        } catch (e: Exception) {
            runOnUiThread { updateStatus("Ошибка: ${e.message}") }
        } finally {
            isProcessing.set(false)
            imageProxy.close()
        }
    }

    private fun updateStatusLater(text: String) {
        runOnUiThread { binding.statusText.text = text }
    }

    private fun rotateBitmap(bitmap: Bitmap, degrees: Float): Bitmap {
        if (degrees == 0f) return bitmap
        val matrix = Matrix().apply { postRotate(degrees) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun mirrorBitmap(bitmap: Bitmap): Bitmap {
        val matrix = Matrix().apply { preScale(-1f, 1f) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun updateStatus(text: String) {
        binding.statusText.text = text
    }

    override fun onResults(landmarks: List<NormalizedLandmark>) {
        latestLandmarks = landmarks
    }

    override fun onError(message: String) {
        runOnUiThread { updateStatus(message) }
    }

    override fun onDestroy() {
        super.onDestroy()
        faceLandmarkerHelper?.close()
        cameraExecutor.shutdown()
    }
}

private fun ImageProxy.toBitmap(): Bitmap {
    val plane = planes[0]
    val buffer = plane.buffer
    buffer.rewind()
    val pixelStride = plane.pixelStride
    val rowStride = plane.rowStride
    val rowPadding = rowStride - pixelStride * width

    val bitmap = Bitmap.createBitmap(
        width + rowPadding / pixelStride,
        height,
        Bitmap.Config.ARGB_8888
    )
    bitmap.copyPixelsFromBuffer(buffer)

    return if (bitmap.width == width) {
        bitmap
    } else {
        Bitmap.createBitmap(bitmap, 0, 0, width, height)
    }
}
