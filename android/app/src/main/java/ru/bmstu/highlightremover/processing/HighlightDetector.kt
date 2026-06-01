package ru.bmstu.highlightremover.processing

import android.graphics.PointF
import org.opencv.core.Core
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.MatOfPoint
import org.opencv.core.Point
import org.opencv.core.Rect
import org.opencv.core.Scalar
import org.opencv.core.Size
import org.opencv.imgproc.Imgproc

object HighlightDetector {
    fun buildHeadMask(width: Int, height: Int, headPolygon: List<PointF>): Mat {
        val mask = Mat.zeros(height, width, CvType.CV_8UC1)
        if (headPolygon.size < 3) return mask
        fillPolygon(mask, headPolygon)
        return mask
    }

    fun buildMask(bgr: Mat, faceMask: Mat): Mat {
        val gray = Mat()
        Imgproc.cvtColor(bgr, gray, Imgproc.COLOR_BGR2GRAY)

        val bright = Mat()
        Imgproc.threshold(gray, bright, 208.0, 255.0, Imgproc.THRESH_BINARY)

        val hsv = Mat()
        Imgproc.cvtColor(bgr, hsv, Imgproc.COLOR_BGR2HSV)
        val channels = mutableListOf<Mat>()
        Core.split(hsv, channels)
        val saturation = channels[1]
        val value = channels[2]

        val lowSat = Mat()
        Core.inRange(saturation, Scalar(0.0), Scalar(82.0), lowSat)
        val highVal = Mat()
        Core.inRange(value, Scalar(208.0), Scalar(255.0), highVal)

        val specular = Mat()
        Core.bitwise_and(lowSat, highVal, specular)
        Core.bitwise_and(specular, bright, specular)
        Core.bitwise_and(specular, faceMask, specular)

        val kernel = Imgproc.getStructuringElement(Imgproc.MORPH_ELLIPSE, Size(3.0, 3.0))
        Imgproc.morphologyEx(specular, specular, Imgproc.MORPH_CLOSE, kernel)

        gray.release()
        bright.release()
        hsv.release()
        channels.forEach { it.release() }
        lowSat.release()
        highVal.release()
        kernel.release()

        return specular
    }

    fun boundingRect(mask: Mat): Rect? {
        val contours = mutableListOf<MatOfPoint>()
        val hierarchy = Mat()
        Imgproc.findContours(mask, contours, hierarchy, Imgproc.RETR_EXTERNAL, Imgproc.CHAIN_APPROX_SIMPLE)
        hierarchy.release()
        if (contours.isEmpty()) return null
        var best: Rect? = null
        var maxArea = 0.0
        for (contour in contours) {
            val rect = Imgproc.boundingRect(contour)
            val area = rect.width * rect.height.toDouble()
            if (area > maxArea) {
                maxArea = area
                best = rect
            }
            contour.release()
        }
        return best
    }

    private fun fillPolygon(mask: Mat, polygon: List<PointF>) {
        val contour = MatOfPoint()
        val points = polygon.map { Point(it.x.toDouble(), it.y.toDouble()) }.toTypedArray()
        contour.fromArray(*points)
        Imgproc.fillPoly(mask, listOf(contour), Scalar(255.0))
        contour.release()
    }
}
