package com.paidcheck.app.listener

import org.json.JSONArray
import org.json.JSONObject

/**
 * The shared vocabulary of the generic extractor, parsed from
 * `assets/rules/generic_rules.json`. The same file feeds the Dart twin
 * (`generic_extractor.dart`), and both run the same fixtures.
 */
class GenericRules(
    val incomingWords: List<String>,
    val incomingPhrases: List<String>,
    val nameBeforePhrases: List<String>,
    val rejectWords: List<String>,
    val rejectPhrases: List<String>,
    val tidLabels: List<String>,
    val nameLabels: List<String>,
    val nameStopWords: List<String>,
    val networks: List<String>,
) {
    companion object {
        fun parse(json: String): GenericRules {
            val root = JSONObject(json)
            fun list(key: String): List<String> {
                val a: JSONArray = root.optJSONArray(key) ?: return emptyList()
                return (0 until a.length()).map { a.optString(it) }.filter { it.isNotEmpty() }
            }
            return GenericRules(
                incomingWords = list("incoming_words"),
                incomingPhrases = list("incoming_phrases"),
                nameBeforePhrases = list("name_before_phrases"),
                rejectWords = list("reject_words"),
                rejectPhrases = list("reject_phrases"),
                tidLabels = list("tid_labels"),
                nameLabels = list("name_labels"),
                nameStopWords = list("name_stop_words"),
                networks = list("networks"),
            )
        }
    }
}

/** What was read. Every field is null when absent or ambiguous. `toString` is redacted. */
class GenericFields(
    val amountRaw: String?,
    val transactionId: String?,
    val senderName: String?,
    /** The digits after a masked account (`AC ***1234`), never the owner's own account. */
    val senderDigits: String?,
    /** `raast` or `ibft` when the text names the rail; null means "the app's own network". */
    val network: String?,
) {
    override fun toString(): String = "GenericFields(redacted)"
}

/**
 * Generic fallback for notifications no verified rule matches: amount, TID,
 * sender name, masked account digits and network from free text. Specific
 * verified rules always win; the parser only asks this last.
 *
 * Never guess: a field with no match, or with two different matches, is null.
 * The text is only a local variable; nothing here stores or logs it. Pure Kotlin.
 */
class GenericExtractor(rules: GenericRules) {
    private val ci = RegexOption.IGNORE_CASE
    private val incoming = words(rules.incomingWords)
    private val incomingPhrase = phrases(rules.incomingPhrases)
    private val nameBefore = phrases(rules.nameBeforePhrases)
    private val reject = words(rules.rejectWords)
    private val rejectPhrase = phrases(rules.rejectPhrases)
    private val tid = labelled(rules.tidLabels, """\s*[:#\-]?\s*([A-Za-z0-9]{6,40})(?![A-Za-z0-9])""")
    private val nameLabel = labelled(rules.nameLabels, """\s*[:\-]?\s*""")
    private val stops = rules.nameStopWords.map { it.lowercase() }.toSet()
    private val networks = rules.networks

    /**
     * Phrase-based: incoming only if there is an incoming phrase (received, credited, got, deposited,
     * "X sent you") and no outgoing phrase ("sent to", "you sent", "paid to", debited, "transferred to"),
     * no OTP or bill and no balance statement ("balance is", "available balance"). A message that only
     * mentions "balance" is not a balance statement. The name and the amount may come in either order.
     */
    fun isIncoming(text: String): Boolean =
        (incoming.containsMatchIn(text) || incomingPhrase.containsMatchIn(text)) &&
            !reject.containsMatchIn(text) &&
            !rejectPhrase.containsMatchIn(text)

    /**
     * A notification credit: incoming, with an amount and at least a name or a
     * TID (an amount alone, like a cashback promo, is not a payment to record).
     */
    fun credit(text: String): GenericFields? {
        if (!isIncoming(text)) return null
        val f = fields(text)
        if (f.amountRaw == null || (f.senderName == null && f.transactionId == null)) return null
        return f
    }

    /** Each field on its own, with no direction check. */
    fun fields(text: String): GenericFields = GenericFields(
        amountRaw = amountOf(text),
        transactionId = tidOf(text),
        senderName = nameOf(text),
        senderDigits = digitsOf(text),
        network = networkOf(text),
    )

    // ───────── amount ─────────

    private fun amountOf(text: String): String? {
        val seen = LinkedHashMap<String, String>()
        for (m in AMOUNT.findAll(text)) {
            val raw = m.groupValues[1].trimEnd(',')
            seen.putIfAbsent(canonical(raw), raw)
        }
        return if (seen.size == 1) seen.values.single() else null
    }

    /** `5`, `5.0` and `5.00` are one amount. */
    private fun canonical(raw: String): String {
        var s = raw.replace(",", "")
        if (s.contains('.')) s = s.trimEnd('0').trimEnd('.')
        return s
    }

    // ───────── TID ─────────

    /** Only after a label, 6-40 letters/digits with at least one digit. */
    private fun tidOf(text: String): String? {
        val seen = LinkedHashMap<String, String>()
        for (m in tid.findAll(text)) {
            val t = m.groupValues[1]
            if (t.any { it.isDigit() }) seen.putIfAbsent(t.uppercase(), t)
        }
        return if (seen.size == 1) seen.values.single() else null
    }

    // ───────── name ─────────

    private fun nameOf(text: String): String? {
        val seen = LinkedHashMap<String, String>()
        // "X sent you Rs 2": the name is the capitalised words just before the phrase. Read first, so a
        // label word inside such a name ("Test Sender Name") is part of the name, not a label.
        val spans = mutableListOf<IntRange>()
        for (m in nameBefore.findAll(text)) {
            val before = nameEndingAt(text.substring(0, m.range.first)) ?: continue
            seen.putIfAbsent(before.first.lowercase(), before.first)
            spans += before.second until m.range.first
        }
        var consumed = 0 // a label word inside a name already read is part of the name
        for (m in nameLabel.findAll(text)) {
            val start = m.range.first
            if (start < consumed || spans.any { start in it }) continue
            val end = m.range.last + 1
            val read = nameAfter(text.substring(end)) ?: continue
            seen.putIfAbsent(read.first.lowercase(), read.first)
            consumed = end + read.second
        }
        return if (seen.size == 1) seen.values.single() else null
    }

    /**
     * The capitalised words that end [head], read backwards, and where they start. Stops at punctuation,
     * a digit, a stop word, the start of the line, or any word that is not capitalised.
     */
    private fun nameEndingAt(head: String): Pair<String, Int>? {
        val tokens = TOKEN.findAll(head).toList()
        val words = ArrayDeque<String>()
        var next = head.length
        var i = tokens.size - 1
        while (i >= 0 && words.size < 6) {
            val token = tokens[i].value
            if (head.substring(tokens[i].range.last + 1, next).contains('\n')) break
            if (!NAME_WORD.matches(token) || token.lowercase() in stops) break
            words.addFirst(token)
            next = tokens[i].range.first
            i--
        }
        return if (words.isEmpty()) null else words.joinToString(" ") to next
    }
    /**
     * Capitalised words only. Stops at a digit, AC, Rs, other stop words,
     * punctuation (the word before it still counts) or "in your", and at the
     * end of the line. Returns the name and how many characters of [rest] it used.
     */
    private fun nameAfter(rest: String): Pair<String, Int>? {
        val lineEnd = rest.indexOf('\n')
        val line = if (lineEnd < 0) rest else rest.substring(0, lineEnd)
        val tokens = TOKEN.findAll(line).toList()
        val words = mutableListOf<String>()
        var end = 0
        var i = 0
        while (i < tokens.size && words.size < 6) {
            val token = tokens[i].value
            val core = token.replace(TRAILING_PUNCT, "")
            if (!NAME_WORD.matches(core) || core.lowercase() in stops) break
            if (core.lowercase() == "in" && i + 1 < tokens.size && tokens[i + 1].value.lowercase().startsWith("your")) break
            words += core
            end = tokens[i].range.first + core.length
            if (core != token) break // punctuation ended the name
            i++
        }
        return if (words.isEmpty()) null else words.joinToString(" ") to end
    }

    // ───────── masked account digits ─────────

    /**
     * `AC ***1234` or `••••1234`. A mask in the owner's own part of the text
     * ("in your ... Account ***4321") is skipped unless "from" or "sender"
     * follows the "your".
     */
    private fun digitsOf(text: String): String? {
        val seen = LinkedHashSet<String>()
        for (m in MASK.findAll(text)) {
            val from = m.range.first
            val before = text.substring(if (from < 40) 0 else from - 40, from)
            val your = YOUR.findAll(before).lastOrNull()?.range?.first
            val own = your != null && !FROM_OR_SENDER.containsMatchIn(before.substring(your))
            if (!own) seen += m.groupValues[1]
        }
        return if (seen.size == 1) seen.single() else null
    }

    // ───────── network ─────────

    private fun networkOf(text: String): String? =
        networks.firstOrNull { Regex("""\b${Regex.escape(it)}\b""", ci).containsMatchIn(text) }?.lowercase()

    // ───────── regexes built from the vocabulary ─────────

    private fun words(list: List<String>): Regex =
        if (list.isEmpty()) NEVER else Regex("""\b(?:${list.joinToString("|") { Regex.escape(it) }})\b""", ci)

    private fun phrases(list: List<String>): Regex =
        if (list.isEmpty()) NEVER
        else Regex(
            """\b(?:${list.joinToString("|") { p -> p.trim().split(Regex("""\s+""")).joinToString("""\s+""") { Regex.escape(it) } }})\b""",
            ci,
        )

    /** `Trx. ID` becomes `Trx\.?\s*ID`: spaces are optional, dots are optional. */
    private fun labelPattern(label: String): String = buildString {
        for (ch in label) {
            when {
                ch == ' ' -> append("""\s*""")
                ch == '.' -> append("""\.?""")
                ch.isLetterOrDigit() -> append(ch)
                else -> append('\\').append(ch)
            }
        }
    }

    private fun labelled(labels: List<String>, tail: String): Regex =
        if (labels.isEmpty()) NEVER
        else Regex(
            """\b(?:${labels.sortedByDescending { it.length }.joinToString("|") { labelPattern(it) }})\b$tail""",
            ci,
        )

    private companion object {
        val AMOUNT = Regex("""(?:\bRs\.?|\bPKR\b|₨)\s*(\d[\d,]*(?:\.\d{1,2})?)""", RegexOption.IGNORE_CASE)
        val MASK = Regex("""[*•]{2,}\s*(\d{3,})(?!\d)""")
        val NAME_WORD = Regex("""^[A-Z][A-Za-z]*(?:['\-][A-Za-z]+)*$""")
        val TRAILING_PUNCT = Regex("""[.,;:!?)]+$""")
        val TOKEN = Regex("""\S+""")
        val YOUR = Regex("""\byour\b""", RegexOption.IGNORE_CASE)
        val FROM_OR_SENDER = Regex("""\b(?:from|sender)\b""", RegexOption.IGNORE_CASE)
        val NEVER = Regex("(?!)")
    }
}
