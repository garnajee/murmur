package dev.cleanvoice.cleanvoice_ai.platform

import dev.cleanvoice.cleanvoice_ai.overlay.BubbleDismissPolicy
import org.junit.Assert.*
import org.junit.Test

class MurmurFeaturesTest {
    @Test fun releaseVersionOrderingRejectsDowngradesAndInvalidTags() {
        assertTrue(AppUpdates.newer("v0.4.0", "0.3.0"))
        assertTrue(AppUpdates.newer("v0.10.0", "0.9.9"))
        assertFalse(AppUpdates.newer("v0.4.0", "0.4.0"))
        assertFalse(AppUpdates.newer("v0.3.0", "0.4.0"))
        assertFalse(AppUpdates.newer("v0.5.0-beta", "0.4.0"))
        assertFalse(AppUpdates.newer("not-a-release", "0.4.0"))
    }
    @Test fun wordCounterExcludesPunctuationAndSupportsUnicode() {
        assertEquals(4L, DictationStats.countWords("Bonjour, voici quatre mots !", "fr"))
        assertEquals(0L, DictationStats.countWords("... — !", "fr"))
        assertEquals(3L, DictationStats.countWords("Hello world 2027", "en"))
    }
    @Test fun dismissalRequiresDraggingNearBottomCentreAtDeviceDensity() {
        assertTrue(BubbleDismissPolicy.inTarget(540f,2250f,1080,2340,3f))
        assertFalse(BubbleDismissPolicy.inTarget(10f,2250f,1080,2340,3f))
        assertFalse(BubbleDismissPolicy.inTarget(540f,1000f,1080,2340,3f))
    }
}
