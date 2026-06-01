package ru.bmstu.highlightremover.processing

import android.graphics.PointF
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import kotlin.math.hypot
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.Point
import org.opencv.core.Scalar
import org.opencv.imgproc.Imgproc

object HeadRegionBuilder {
    private val faceOvalIndices = intArrayOf(
        10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288,
        397, 365, 379, 378, 400, 377,
        152, 148, 176, 149, 150, 136,
        172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109
    )

    private val leftBrowIndices = intArrayOf(70, 63, 105, 66, 107)
    private val rightBrowIndices = intArrayOf(336, 296, 334, 293, 300)
    private val leftEyeIndices = intArrayOf(33, 133, 157, 158, 159, 160, 161, 246, 173)
    private val rightEyeIndices = intArrayOf(362, 398, 384, 385, 386, 387, 388, 466, 263, 249)

    /** Только овал лица, без расширения в волосы. */
    fun facePolygon(landmarks: List<NormalizedLandmark>): List<PointF> {
        if (landmarks.size < 50) return emptyList()

        val points = mutableListOf<PointF>()
        for (index in faceOvalIndices) {
            if (index < landmarks.size) {
                val lm = landmarks[index]
                points.add(PointF(lm.x(), lm.y()))
            }
        }
        if (points.size < 3) return emptyList()
        return convexHull(points)
    }

    fun headPolygon(landmarks: List<NormalizedLandmark>): List<PointF> = facePolygon(landmarks)

    fun pixelPolygon(landmarks: List<NormalizedLandmark>, width: Int, height: Int): List<PointF> {
        return facePolygon(landmarks).map { PointF(it.x * width, it.y * height) }
    }

    /** Всё выше линии бровей не обрабатываем (волосы/лоб выше бровей). */
    fun buildHairExcludeMask(
        landmarks: List<NormalizedLandmark>,
        width: Int,
        height: Int
    ): Mat {
        val mask = Mat.zeros(height, width, CvType.CV_8UC1)
        val browY = averageLandmarkY(landmarks, leftBrowIndices + rightBrowIndices)
        if (browY < 0) return mask

        val yLine = (browY * height).toInt().coerceIn(0, height - 1)
        val margin = (height * 0.02f).toInt().coerceAtLeast(2)
        val cutY = (yLine - margin).coerceAtLeast(0)
        if (cutY > 0) {
            Imgproc.rectangle(
                mask,
                Point(0.0, 0.0),
                Point(width.toDouble(), cutY.toDouble()),
                Scalar(255.0),
                -1
            )
        }
        return mask
    }

    fun buildEyesExcludeMask(
        landmarks: List<NormalizedLandmark>,
        width: Int,
        height: Int
    ): Mat {
        val mask = Mat.zeros(height, width, CvType.CV_8UC1)
        fillEyeCircle(mask, landmarks, leftEyeIndices, width, height)
        fillEyeCircle(mask, landmarks, rightEyeIndices, width, height)
        return mask
    }

    private fun averageLandmarkY(landmarks: List<NormalizedLandmark>, indices: IntArray): Float {
        val ys = indices.filter { it < landmarks.size }.map { landmarks[it].y() }
        return if (ys.isEmpty()) -1f else ys.average().toFloat()
    }

    private fun fillEyeCircle(
        mask: Mat,
        landmarks: List<NormalizedLandmark>,
        indices: IntArray,
        width: Int,
        height: Int
    ) {
        val pts = indices
            .filter { it < landmarks.size }
            .map {
                Point(
                    landmarks[it].x().toDouble() * width,
                    landmarks[it].y().toDouble() * height
                )
            }
        if (pts.size < 2) return

        val cx = pts.map { it.x }.average()
        val cy = pts.map { it.y }.average()
        val radius = pts.maxOf { hypot(it.x - cx, it.y - cy) } * 1.15
        Imgproc.circle(mask, Point(cx, cy), radius.toInt().coerceAtLeast(8), Scalar(255.0), -1)
    }

    private fun convexHull(points: List<PointF>): List<PointF> {
        if (points.size < 3) return points
        val sorted = points.sortedWith(compareBy({ it.x }, { it.y }))
        val lower = mutableListOf<PointF>()
        for (p in sorted) {
            while (lower.size >= 2 && cross(lower[lower.size - 2], lower[lower.size - 1], p) <= 0) {
                lower.removeAt(lower.lastIndex)
            }
            lower.add(p)
        }
        val upper = mutableListOf<PointF>()
        for (p in sorted.asReversed()) {
            while (upper.size >= 2 && cross(upper[upper.size - 2], upper[upper.size - 1], p) <= 0) {
                upper.removeAt(upper.lastIndex)
            }
            upper.add(p)
        }
        lower.removeAt(lower.lastIndex)
        upper.removeAt(upper.lastIndex)
        return lower + upper
    }

    private fun cross(o: PointF, a: PointF, b: PointF): Float {
        return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }
}
