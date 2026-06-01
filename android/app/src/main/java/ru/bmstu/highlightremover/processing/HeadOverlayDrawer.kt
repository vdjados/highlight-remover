package ru.bmstu.highlightremover.processing

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark

object HeadOverlayDrawer {
    fun draw(bitmap: Bitmap, landmarks: List<NormalizedLandmark>): Bitmap {
        if (landmarks.size < 50) return bitmap

        val output = bitmap.copy(Bitmap.Config.ARGB_8888, true)
        val polygon = HeadRegionBuilder.headPolygon(landmarks)
        if (polygon.size < 3) return output

        val path = Path()
        val w = output.width.toFloat()
        val h = output.height.toFloat()
        path.moveTo(polygon[0].x * w, polygon[0].y * h)
        for (i in 1 until polygon.size) {
            path.lineTo(polygon[i].x * w, polygon[i].y * h)
        }
        path.close()

        val canvas = Canvas(output)
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0x40FFFF00.toInt()
            style = Paint.Style.FILL
        }
        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFFFD600.toInt()
            style = Paint.Style.STROKE
            strokeWidth = 4f
        }
        canvas.drawPath(path, fill)
        canvas.drawPath(path, stroke)
        return output
    }
}
