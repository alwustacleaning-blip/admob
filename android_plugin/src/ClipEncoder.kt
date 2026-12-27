package com.godot.game

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.util.Log
import java.util.concurrent.ArrayBlockingQueue
import kotlin.concurrent.thread

/** Turns RGBA frames into an H.264 MP4 on a worker thread with the phone's own encoder. */
class ClipEncoder(val path: String, private val w: Int, private val h: Int, private val fps: Int) {
    private val codec: MediaCodec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
    private val muxer: MediaMuxer
    // Small queue: the renderer waits instead of filling the memory of a weak phone.
    private val queue = ArrayBlockingQueue<ByteArray>(3)
    private val end = ByteArray(0)
    private var done: (Boolean) -> Unit = {}
    @Volatile private var failed = false

    init {
        val f = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, w, h)
        f.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible)
        f.setInteger(MediaFormat.KEY_BIT_RATE, 4_000_000)
        f.setInteger(MediaFormat.KEY_FRAME_RATE, fps)
        f.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        codec.configure(f, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        codec.start()
        muxer = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        thread(name = "clip") { run() }
    }

    fun frame(rgba: ByteArray) {
        if (!failed) queue.put(rgba)
    }

    fun finish(cb: (Boolean) -> Unit) {
        done = cb
        queue.put(end)
    }

    private fun run() {
        var track = -1
        var n = 0
        val info = MediaCodec.BufferInfo()
        fun drain(last: Boolean) {
            while (true) {
                val o = codec.dequeueOutputBuffer(info, if (last) 10_000 else 0)
                if (o == MediaCodec.INFO_TRY_AGAIN_LATER) {
                    if (!last) return
                } else if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                } else if (o >= 0) {
                    val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    if (!config && info.size > 0 && track >= 0) {
                        muxer.writeSampleData(track, codec.getOutputBuffer(o)!!, info)
                    }
                    codec.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                }
            }
        }
        try {
            while (true) {
                val rgba = queue.take()
                var i = codec.dequeueInputBuffer(20_000)
                while (i < 0) {
                    drain(false)
                    i = codec.dequeueInputBuffer(20_000)
                }
                val pts = n * 1_000_000L / fps
                if (rgba === end) {
                    codec.queueInputBuffer(i, 0, 0, pts, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    drain(true)
                    break
                }
                fill(codec.getInputImage(i)!!, rgba)
                codec.queueInputBuffer(i, 0, w * h * 3 / 2, pts, 0)
                n++
                drain(false)
            }
            muxer.stop()
        } catch (e: Exception) {
            Log.w("SixtyBridge", "clip failed", e)
            failed = true
            // Unblock a renderer that is waiting on a full queue, and wait for its end mark.
            while (queue.take() !== end) Unit
        } finally {
            try { codec.release(); muxer.release() } catch (_: Exception) {}
            done(!failed)
        }
    }

    private fun fill(img: android.media.Image, p: ByteArray) {
        val (yp, up, vp) = img.planes
        val yb = yp.buffer; val ub = up.buffer; val vb = vp.buffer
        for (y in 0 until h) {
            var s = y * w * 4
            var o = y * yp.rowStride
            for (x in 0 until w) {
                val r = p[s].toInt() and 255
                val g = p[s + 1].toInt() and 255
                val b = p[s + 2].toInt() and 255
                yb.put(o, (((66 * r + 129 * g + 25 * b + 128) shr 8) + 16).toByte())
                if (y and 1 == 0 && x and 1 == 0) {
                    ub.put((y shr 1) * up.rowStride + (x shr 1) * up.pixelStride, (((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128).toByte())
                    vb.put((y shr 1) * vp.rowStride + (x shr 1) * vp.pixelStride, (((112 * r - 94 * g - 18 * b + 128) shr 8) + 128).toByte())
                }
                s += 4
                o += yp.pixelStride
            }
        }
    }
}
