package dev.cleanvoice.cleanvoice_ai.audio

import dev.cleanvoice.cleanvoice_ai.platform.TranscriptDelivery
import org.junit.Assert.*
import org.junit.Test

class TranscriptDeliveryTest {
    @Test
    fun automaticInsertionNeverCopiesOrNotifies() {
        var inserted = ""
        assertTrue(TranscriptDelivery.deliver("Bonjour à tous.", true, {
            inserted = it
            true
        }, { fail("Automatic insertion must not send a clipboard notification") }))
        assertEquals("Bonjour à tous.", inserted)
    }

    @Test
    fun manualModeCopiesTheActualTranscriptAndNotifiesOnce() {
        val copied = mutableListOf<String>()
        assertFalse(TranscriptDelivery.deliver("Bonjour à tous.", false, {
            fail("Manual mode must not insert text")
            false
        }, copied::add))
        assertEquals(listOf("Bonjour à tous."), copied)
    }

    @Test(expected = IllegalStateException::class)
    fun rejectedInsertionDoesNotPretendSuccessOrCopy() {
        TranscriptDelivery.deliver("Bonjour", true, { false }, { fail("Unexpected clipboard notification") })
    }

    @Test(expected = IllegalArgumentException::class)
    fun emptyTextIsNotDelivered() {
        TranscriptDelivery.deliver(" ", false, { false }, { fail("Empty text must not be copied") })
    }
}
