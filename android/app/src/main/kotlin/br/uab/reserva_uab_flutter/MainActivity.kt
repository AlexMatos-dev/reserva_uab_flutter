package br.uab.reserva_uab_flutter

import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val nomeCanal = "br.uab.reserva/compartilhar"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, nomeCanal)
            .setMethodCallHandler { chamada, resultado ->
                if (chamada.method == "compartilharArquivo") {
                    val caminho = chamada.argument<String>("caminho")
                    val assunto = chamada.argument<String>("assunto") ?: "Backup Reserva UAB"
                    val texto = chamada.argument<String>("texto") ?: ""

                    if (caminho.isNullOrBlank()) {
                        resultado.error("CAMINHO_INVALIDO", "Caminho do arquivo não informado.", null)
                        return@setMethodCallHandler
                    }

                    try {
                        compartilharArquivo(caminho, assunto, texto)
                        resultado.success(true)
                    } catch (erro: Exception) {
                        resultado.error("ERRO_COMPARTILHAR", erro.message, null)
                    }
                } else {
                    resultado.notImplemented()
                }
            }
    }

    private fun compartilharArquivo(caminho: String, assunto: String, texto: String) {
        val arquivo = File(caminho)
        val uri = FileProvider.getUriForFile(
            this,
            "$packageName.provedor_backup",
            arquivo
        )

        val intentEnvio = Intent(Intent.ACTION_SEND).apply {
            type = "application/json"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, assunto)
            putExtra(Intent.EXTRA_TEXT, texto)
            clipData = ClipData.newRawUri("", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }

        val seletor = Intent.createChooser(intentEnvio, "Compartilhar backup")
        startActivity(seletor)
    }
}
