package ru.bmstu.highlightremover.processing

import android.graphics.Bitmap
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import org.opencv.android.Utils
import org.opencv.core.Core
import org.opencv.core.Mat
import org.opencv.imgproc.Imgproc

class FrameProcessor {
    data class Result(
        val bitmap: Bitmap,
        val highlightPixels: Int,
        val highlightPercent: Int,
        val headDetected: Boolean
    )

    fun process(bitmap: Bitmap, landmarks: List<NormalizedLandmark>): Result {
        if (landmarks.size < 50) {
            return Result(bitmap, 0, 0, false)
        }

        val maxSide = 640
        val scale = minOf(1f, maxSide.toFloat() / maxOf(bitmap.width, bitmap.height))
        val procW = (bitmap.width * scale).toInt().coerceAtLeast(1)
        val procH = (bitmap.height * scale).toInt().coerceAtLeast(1)

        val small = Bitmap.createScaledBitmap(bitmap, procW, procH, true)
        val bgr = Mat()
        Utils.bitmapToMat(small, bgr)
        if (bgr.channels() == 4) {
            Imgproc.cvtColor(bgr, bgr, Imgproc.COLOR_RGBA2BGR)
        }

        val polygon = HeadRegionBuilder.pixelPolygon(landmarks, procW, procH)
        val faceMask = HighlightDetector.buildHeadMask(procW, procH, polygon)
        var highlightMask = HighlightDetector.buildMask(bgr, faceMask)

        val hairMask = HeadRegionBuilder.buildHairExcludeMask(landmarks, procW, procH)
        val hairInv = Mat()
        Core.bitwise_not(hairMask, hairInv)
        Core.bitwise_and(highlightMask, hairInv, highlightMask)
        hairInv.release()
        hairMask.release()

        val eyesMask = HeadRegionBuilder.buildEyesExcludeMask(landmarks, procW, procH)
        val eyesInv = Mat()
        Core.bitwise_not(eyesMask, eyesInv)
        Core.bitwise_and(highlightMask, eyesInv, highlightMask)
        eyesInv.release()
        eyesMask.release()

        val highlightPixels = Core.countNonZero(highlightMask)
        val faceArea = Core.countNonZero(faceMask).coerceAtLeast(1)
        val highlightPercent = highlightPixels * 100 / faceArea

        val processed = HighlightInpainter.inpaintForehead(bgr, highlightMask)

        val outputSmall = Bitmap.createBitmap(procW, procH, Bitmap.Config.ARGB_8888)
        val rgba = Mat()
        Imgproc.cvtColor(processed, rgba, Imgproc.COLOR_BGR2RGBA)
        Utils.matToBitmap(rgba, outputSmall)
        ensureOpaque(outputSmall)

        val output = if (scale < 1f) {
            Bitmap.createScaledBitmap(outputSmall, bitmap.width, bitmap.height, true).also {
                ensureOpaque(it)
            }
        } else {
            outputSmall
        }

        bgr.release()
        faceMask.release()
        highlightMask.release()
        processed.release()
        rgba.release()
        if (small !== bitmap) small.recycle()
        if (output !== outputSmall) outputSmall.recycle()

        return Result(output, highlightPixels, highlightPercent, true)
    }

    private fun ensureOpaque(bitmap: Bitmap) {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        for (i in pixels.indices) {
            pixels[i] = pixels[i] or 0xFF000000.toInt()
        }
        bitmap.setPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
    }
}
