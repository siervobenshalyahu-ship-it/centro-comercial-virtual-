# Centro Comercial Chamos

Centro comercial virtual en 3D para Android, hecho en **Godot 4.3** (GDScript). Creas tu avatar, caminas por el pasillo con el joystick y entras a los locales: supermercado con carrito, tiendas con encargado, cine y arcade.

**Versión de prueba:** las compras son simuladas. No se cobra nada ni se pide ningún dato de tarjeta.

## Cómo se juega
- Joystick a la izquierda para caminar; arrastrar a la derecha para mirar.
- Cerca de algo aparece un botón abajo a la derecha («Tomar carrito», «Hablar con el encargado», «Jugar»…).
- Arriba a la derecha: **Carrito** y **Menú** (cambiar de avatar, ver pedidos).

## Locales alquilables
Los locales salen de `datos/locales.json`. Cada uno tiene `tipo` (`super`, `tienda`, `cine`, `arcade` o `libre`), `lado` (`izq`/`der`), `puesto` (0 a 3), `color`, `dueno` y sus `productos`. Para alquilar un local se cambia un `libre` por una tienda con sus datos. Más adelante estos datos pueden venir de un servidor.

## Compilar el APK
El flujo `.github/workflows/compilar-apk.yml` compila y firma con los mismos secretos que las demás apps de Chamos (`CHAMOS_KEYSTORE_B64`, `CHAMOS_KEY_ALIAS`, `CHAMOS_KEY_PASSWORD`, `CHAMOS_STORE_PASSWORD`). El APK queda en Releases (`apk-ultimo`). No se suben artefactos de Actions.

## Pendiente
Multijugador (ver y chatear con otros avatares), proyección real de películas con licencia, pagos reales con un procesador de pagos y entrega a domicilio, locales de más pisos.

## Créditos
Personajes, peinados y animaciones: Quaternius (CC0). Texturas de la ciudad: Downtown City MegaKit de Quaternius (CC0).
