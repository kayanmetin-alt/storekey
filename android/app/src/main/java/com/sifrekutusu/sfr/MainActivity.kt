package com.sifrekutusu.sfr

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.fragment.app.FragmentActivity
import com.sifrekutusu.sfr.ui.SfrApp

class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val container = (application as SfrApplication).container

        setContent {
            SfrApp(container = container)
        }
    }
}

