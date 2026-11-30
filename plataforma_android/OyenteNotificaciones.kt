package com.anderson.mi_radio

import android.service.notification.NotificationListenerService

/**
 * Android solo deja leer la canción que suena (título, artista y portada)
 * a las apps que tienen este servicio y el permiso de notificaciones activado.
 */
class OyenteNotificaciones : NotificationListenerService()
