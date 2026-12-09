package com.rvn.licham.core.score

import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/** Toán la bàn không phụ thuộc Android: ranh giới hướng, giữ hướng (trễ), khóa hướng, độ nhiễu từ trường. */
object CompassMath {
    private fun rad(d: Float) = d * (kotlin.math.PI.toFloat() / 180f)
    private fun deg(r: Float) = r * (180f / kotlin.math.PI.toFloat())

    /** Khoảng cách góc nhỏ nhất (0–180). */
    fun diff(a: Float, b: Float): Float {
        val d = abs(BatTrach.normalize(a) - BatTrach.normalize(b)) % 360f
        return if (d > 180f) 360f - d else d
    }

    /** Cách ranh giới gần nhất giữa 2 trong 8 hướng (22.5° + k·45°) bao nhiêu độ. */
    fun distanceToBoundary(heading: Float): Float {
        val x = (BatTrach.normalize(heading) - 22.5f + 360f) % 45f
        return minOf(x, 45f - x)
    }

    /** Gần ranh giới 2 hướng → chưa nên kết luận tốt / xấu. */
    fun nearBoundary(heading: Float, tolerance: Float = 4f): Boolean = distanceToBoundary(heading) < tolerance

    /** Hướng bên kia ranh giới gần nhất (để nói "Gần ranh giới Đông Nam / Nam"). */
    fun neighbourAcross(heading: Float): Int {
        val i = BatTrach.directionIndex(heading)
        val centre = i * 45f
        val signed = ((BatTrach.normalize(heading) - centre + 540f) % 360f) - 180f
        return (i + if (signed >= 0) 1 else 7) % 8
    }

    /**
     * Giữ hướng có trễ: chỉ đổi sang hướng mới khi đã qua ranh giới [margin] độ, để tay rung ở ranh không làm
     * thẻ nháy xanh / đỏ. [current] = hướng đang hiện (null = chưa có).
     */
    fun stickyDirection(heading: Float, current: Int?, margin: Float = 2f): Int {
        val raw = BatTrach.directionIndex(heading)
        if (current == null || raw == current) return raw
        val intoNew = diff(heading, current * 45f) - 22.5f
        return if (intoNew >= margin) raw else current
    }

    /** Lật chữ nửa dưới màn hình có trễ ±[margin]°: [flipped] là trạng thái trước. [screenAngle] = góc của chữ trên màn hình. */
    fun keepUpright(screenAngle: Float, flipped: Boolean, margin: Float = 10f): Boolean {
        val a = BatTrach.normalize(screenAngle)
        return if (flipped) a > 90f - margin && a < 270f + margin else a > 90f + margin && a < 270f - margin
    }

    data class Lock(val heading: Float, val spread: Float)

    /** Khóa hướng: trung bình vòng tròn của các số đo gần nhất và độ tản (độ lệch lớn nhất so với trung bình). */
    fun lockFrom(samples: List<Float>): Lock? {
        if (samples.isEmpty()) return null
        val s = samples.sumOf { sin(rad(it)).toDouble() }.toFloat()
        val c = samples.sumOf { cos(rad(it)).toDouble() }.toFloat()
        val mean = BatTrach.normalize(deg(atan2(s, c)))
        return Lock(mean, samples.maxOf { diff(it, mean) })
    }

    enum class FieldQuality { GOOD, MEDIUM, POOR }

    /**
     * Độ mạnh từ trường (µT): Việt Nam khoảng 40–45 µT. Lệch nhiều (gần sắt thép, nam châm) → nhiễu.
     * [jump] = thay đổi trong ~1 giây.
     */
    fun fieldQuality(x: Float, y: Float, z: Float, jump: Float = 0f): FieldQuality {
        val m = sqrt(x * x + y * y + z * z)
        return when {
            m < 25f || m > 70f || jump > 8f -> FieldQuality.POOR
            m < 30f || m > 60f || jump > 5f -> FieldQuality.MEDIUM
            else -> FieldQuality.GOOD
        }
    }
}
