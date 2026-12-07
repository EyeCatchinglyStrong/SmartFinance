package ir.smartfinance.smartfinance.capture

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.security.KeyStore
import java.security.MessageDigest
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import org.json.JSONArray

internal class NativeInbox(context: Context) :
    SQLiteOpenHelper(context.applicationContext, "capture_inbox.db", null, 1) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("""
            CREATE TABLE inbox (
                content_hash TEXT PRIMARY KEY,
                channel TEXT NOT NULL,
                sender TEXT NOT NULL,
                body_enc BLOB NOT NULL,
                iv BLOB NOT NULL,
                received_at INTEGER NOT NULL
            )
        """.trimIndent())
        db.execSQL("CREATE INDEX inbox_received ON inbox(received_at, content_hash)")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) =
        error("Unsupported capture database upgrade")

    fun append(channel: String, sender: String, body: String, receivedAt: Long, eventKey: String? = null): Boolean {
        require(channel == "sms" || channel == "notification")
        require(body.isNotEmpty() && body.length <= 4096)
        val identity = JSONArray(listOf(channel, sender, eventKey ?: body, receivedAt)).toString()
        val hash = MessageDigest.getInstance("SHA-256")
            .digest(identity.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it.toInt() and 255) }
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, key(create = true))
        cipher.updateAAD(metadata(hash, channel, sender, receivedAt))
        val encrypted = cipher.doFinal(body.toByteArray(Charsets.UTF_8))
        val values = ContentValues().apply {
            put("content_hash", hash)
            put("channel", channel)
            put("sender", sender)
            put("body_enc", encrypted)
            put("iv", cipher.iv)
            put("received_at", receivedAt)
        }
        return writableDatabase.insertWithOnConflict(
            "inbox", null, values, SQLiteDatabase.CONFLICT_IGNORE
        ) != -1L
    }

    fun drain(limit: Int): List<Map<String, Any>> {
        return readableDatabase.query(
            "inbox",
            arrayOf("content_hash", "channel", "sender", "body_enc", "iv", "received_at"),
            null, null, null, null,
            "received_at ASC, content_hash ASC",
            limit.coerceIn(1, 100).toString()
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    val hash = cursor.getString(0)
                    val channel = cursor.getString(1)
                    val sender = cursor.getString(2)
                    val receivedAt = cursor.getLong(5)
                    val cipher = Cipher.getInstance(TRANSFORMATION)
                    cipher.init(Cipher.DECRYPT_MODE, key(create = false), GCMParameterSpec(128, cursor.getBlob(4)))
                    cipher.updateAAD(metadata(hash, channel, sender, receivedAt))
                    add(mapOf(
                        "contentHash" to hash,
                        "channel" to channel,
                        "sender" to sender,
                        "body" to String(cipher.doFinal(cursor.getBlob(3)), Charsets.UTF_8),
                        "receivedAt" to receivedAt,
                    ))
                }
            }
        }
    }

    fun ack(hashes: List<String>) {
        val database = writableDatabase
        database.beginTransaction()
        try {
            for (hash in hashes) {
                database.delete("inbox", "content_hash = ?", arrayOf(hash))
            }
            database.setTransactionSuccessful()
        } finally {
            database.endTransaction()
        }
    }

    fun stats(): Map<String, Long?> =
        readableDatabase.rawQuery("SELECT COUNT(*), MAX(received_at) FROM inbox", null).use {
            it.moveToFirst()
            mapOf("pending" to it.getLong(0), "lastCapturedAt" to if (it.isNull(1)) null else it.getLong(1))
        }

    private fun metadata(hash: String, channel: String, sender: String, time: Long) =
        JSONArray(listOf(hash, channel, sender, time)).toString().toByteArray(Charsets.UTF_8)

    private fun key(create: Boolean): SecretKey = synchronized(keyLock) {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return@synchronized existing
        check(create) { "Capture database key unavailable" }
        KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder(
                KEY_ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build())
        }.generateKey()
    }

    private companion object {
        const val TRANSFORMATION = "AES/GCM/NoPadding"
        const val KEY_ALIAS = "smartfinance.capture.v1"
        val keyLock = Any()
    }
}
