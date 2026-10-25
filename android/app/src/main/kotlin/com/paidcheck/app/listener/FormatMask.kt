package com.paidcheck.app.listener

/**
 * Describes the *shape* of a notification without any of its content, so a
 * parse miss can be diagnosed from a log line (PRD 12.3).
 *
 * Capitals become `A`, lowercase `a`, digits `9`, whitespace is kept, and
 * other punctuation is kept as-is. "Rs 1,500 received" → "Aa 9,999 aaaaaaaa".
 * Cut off at [MAX] characters.
 */
object FormatMask {
    const val MAX = 80

    fun of(text: String): String {
        val out = StringBuilder()
        for (ch in text) {
            if (out.length >= MAX) break
            out.append(
                when {
                    ch.isUpperCase() -> 'A'
                    ch.isLetter() -> 'a'
                    ch.isDigit() -> '9'
                    ch.isWhitespace() -> ' '
                    else -> ch
                },
            )
        }
        return out.toString()
    }
}

/**
 * Receives parse misses. By contract it gets only the package name, the
 * length and the [FormatMask]: never the text, never any captured value.
 */
fun interface ParseErrorSink {
    fun onParseMiss(packageName: String, length: Int, mask: String)

    companion object {
        val None = ParseErrorSink { _, _, _ -> }
    }
}

/** Counts misses; handy for tests and for the health indicator. */
class CountingParseErrorSink : ParseErrorSink {
    var count = 0
        private set

    override fun onParseMiss(packageName: String, length: Int, mask: String) {
        count++
    }
}
