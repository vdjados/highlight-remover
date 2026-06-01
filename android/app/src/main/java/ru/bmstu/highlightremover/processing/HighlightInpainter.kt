package ru.bmstu.highlightremover.processing

import org.opencv.core.Core
import org.opencv.core.Mat
import org.opencv.core.Rect
import org.opencv.core.Size
import org.opencv.imgproc.Imgproc
import org.opencv.photo.Photo

object HighlightInpainter {
    private const val INPAINT_BLEND = 0.52
    private const val INPAINT_RADIUS = 4.5

    fun inpaintForehead(bgr: Mat, highlightMask: Mat): Mat {
        val result = bgr.clone()
        if (Core.countNonZero(highlightMask) == 0) return result

        val roiRect = HighlightDetector.boundingRect(highlightMask) ?: return result
        val pad = 10
        val x0 = (roiRect.x - pad).coerceAtLeast(0)
        val y0 = (roiRect.y - pad).coerceAtLeast(0)
        val x1 = (roiRect.x + roiRect.width + pad).coerceAtMost(bgr.cols())
        val y1 = (roiRect.y + roiRect.height + pad).coerceAtMost(bgr.rows())
        val rect = Rect(x0, y0, x1 - x0, y1 - y0)

        val roiBgr = bgr.submat(rect)
        val roiMask = highlightMask.submat(rect)

        val inpaintMask = Mat()
        Imgproc.threshold(roiMask, inpaintMask, 127.0, 255.0, Imgproc.THRESH_BINARY)
        if (Core.countNonZero(inpaintMask) == 0) {
            inpaintMask.release()
            return result
        }

        val inpaintedRoi = Mat()
        Photo.inpaint(roiBgr, inpaintMask, inpaintedRoi, INPAINT_RADIUS, Photo.INPAINT_TELEA)

        val blended = Mat()
        Core.addWeighted(roiBgr, 1.0 - INPAINT_BLEND, inpaintedRoi, INPAINT_BLEND, 0.0, blended)

        val applyMask = Mat()
        Imgproc.GaussianBlur(inpaintMask, applyMask, Size(5.0, 5.0), 0.0)
        val applyBinary = Mat()
        Imgproc.threshold(applyMask, applyBinary, 48.0, 255.0, Imgproc.THRESH_BINARY)
        blended.copyTo(result.submat(rect), applyBinary)

        inpaintedRoi.release()
        blended.release()
        inpaintMask.release()
        applyMask.release()
        applyBinary.release()
        return result
    }
}
