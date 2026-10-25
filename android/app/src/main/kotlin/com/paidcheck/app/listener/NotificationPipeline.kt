package com.paidcheck.app.listener

/**
 * Raw notification text as read from the extras. Held only inside
 * [NotificationPipeline.process]; never stored, logged or passed on.
 * `toString` is redacted.
 */
class NotificationText(
    val title: String?,
    val text: String?,
    val bigText: String?,
    val textLines: List<String>?,
) {
    override fun toString(): String = "NotificationText(redacted)"

    /** Body as the parser should see it: big text, else text, else the lines. */
    internal fun body(): String? = when {
        !bigText.isNullOrBlank() -> bigText
        !text.isNullOrBlank() -> text
        !textLines.isNullOrEmpty() -> textLines.joinToString(" ")
        else -> null
    }
}

/**
 * One posted notification as the Android adapter hands it over. The text is
 * behind [read] so the pipeline can refuse *before* anything is read: no
 * consent, or a package that is not allowed, means [read] is never called
 * (PRD 7.1: "nothing is read before consent").
 */
class PostedNotification(
    val packageName: String,
    val postTime: Long,
    val read: () -> NotificationText,
) {
    override fun toString(): String = "PostedNotification(redacted)"
}

/** Has the owner agreed to the disclosure (PRD 10.2)? */
interface ConsentStore {
    fun isGiven(): Boolean
    fun set(given: Boolean)
}

/** Where parsed payments go (the native inbox). */
fun interface InboxSink {
    fun insert(payment: ParsedNotification): Long
}

/** Told after a payment has been recorded (health timestamp, `inboxUpdated` event). */
fun interface PaymentRecordedListener {
    fun onRecorded(nowMillis: Long)
}

/**
 * The listener's whole decision pipeline, in the order the PRD requires
 * (7.1): consent → allowlisted package → deny list → read → parse → insert.
 *
 * Nothing is read before consent, in any build.
 */
class NotificationPipeline(
    private val consent: ConsentStore,
    private val policy: PackagePolicy,
    private val parser: NotificationParser,
    private val inbox: InboxSink,
    private val onRecorded: PaymentRecordedListener,
    private val clock: () -> Long = System::currentTimeMillis,
) {
    /** @return true if a payment was recorded. */
    fun process(notification: PostedNotification): Boolean {
        if (!consent.isGiven()) return false
        if (!policy.isAllowed(notification.packageName)) return false

        // Read into locals only; they go out of scope when this returns.
        val raw = notification.read()
        val parsed = parser.parse(
            packageName = notification.packageName,
            title = raw.title,
            text = raw.body(),
            postTime = notification.postTime,
        ) ?: return false

        inbox.insert(parsed)
        onRecorded.onRecorded(clock())
        return true
    }
}
