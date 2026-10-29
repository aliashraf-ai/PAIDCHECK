package com.paidcheck.app.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class DeviceKeyTest {
    @Test fun `device key is sha256 of the versioned prefix plus ANDROID_ID`() {
        // node: sha256("paidcheck-device-v1:abc123")
        assertEquals(
            "57c289c994de3b9d85423c300ff3b970c148fae16afa0dfb62a6cfd37cdeaefb",
            DeviceKey.hash("abc123"),
        )
        assertEquals(64, DeviceKey.hash("x").length)
        assertNotEquals(DeviceKey.hash("abc123"), DeviceKey.hash("abc124"))
    }
}
