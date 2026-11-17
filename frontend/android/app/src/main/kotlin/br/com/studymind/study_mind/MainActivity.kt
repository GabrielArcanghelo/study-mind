package br.com.studymind.study_mind

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        criarCanalNotificacoes()
    }

    private fun criarCanalNotificacoes() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val canal = NotificationChannel(
            CANAL_LEMBRETES_ID,
            "Lembretes de estudo",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Avisos de sessões agendadas, sequência e metas de estudo."
        }
        val gerenciador = getSystemService(NotificationManager::class.java)
        gerenciador?.createNotificationChannel(canal)
    }

    companion object {
        const val CANAL_LEMBRETES_ID = "lembretes"
    }
}
