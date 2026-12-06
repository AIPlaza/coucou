# yAkI · prueba aislada de A2UI

Prueba pequeña y aparte: ¿puede la isla mostrar una pantalla que escribe la torre,
usando A2UI, sin riesgo? Nada de esto entra todavía en la app.

## Qué hace

- Lee `~/.yaki/torre/pantalla.json` (máximo 16384 bytes). Ese archivo se trata como texto no confiable.
- Solo acepta dos piezas, en una lista cerrada (`YakiPantalla.allowedComponents`): `Column` y `Text`.
  `List` queda fuera: en A2UI se desplaza y se carga por partes, sale en blanco en una foto y no hace falta para un aviso corto.
- No acepta enlaces (`http`, `://`, `www.`) ni acciones de ningún tipo.
- Si el archivo falta, está roto, vacío, es muy grande o trae algo fuera de la lista,
  la pantalla dice solo: «Hoy no tengo noticias».

## Cómo probarlo

```bash
bash scripts/test-yaki-a2ui.sh      # 7 casos, termina en ALL PASS
bash scripts/render-yaki-a2ui.sh    # fotos PNG y peso (necesita Xcode; corre en CI)
```

## Partes

- `YakiPantalla`: revisa el archivo y lo pasa a A2UI en modo estricto (sin SwiftUI).
- `YakiPantallaVista`: dibuja la pantalla con SwiftUI.
- `YakiPantallaRender`: herramienta que guarda la foto PNG.
- `YakiPesoSin`: la misma herramienta sin A2UI, solo para comparar el peso.

## Licencia de terceros

Usa A2UI (https://github.com/a2ui-project/a2ui), licencia Apache-2.0, fijado en el commit
`f30d0c1bf36cdb69e6ed3ed412c17737b7b8575f` (v0.13.0+swift). No se copió ningún archivo de A2UI.
