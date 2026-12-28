# Pausa Activa

App nativa de macOS que te recuerda hacer pausas activas en la oficina y te guía ejercicio por ejercicio.

![Demostración](docs/demo.gif)

- **40 ejercicios** que caben en 1 metro, en 9 categorías: cardiovascular, calorías y glucosa, core, pecho y brazos, cuello y hombros, piernas, suelo pélvico, movilidad, y mente y ojos.
- **Tú eliges cuáles**: lo que desmarcas no se sugiere nunca.
- **Personaje animado al ritmo** de cada ejercicio, con sonidos suaves que marcan respiraciones, repeticiones y cadencia.
- **Se adapta a tus molestias**: marcas la zona y si es leve o fuerte, y la app evita lo que la carga. Incluye un registro exportable y las señales para consultar, tomadas del NHS.
- **Cada ejercicio a tu medida** con «Fácil, Bien o Difícil», y **rutinas propias**.
- **Vive en la barra de menú** y avisa en segundo plano, dentro de tu horario.
- **Avisa en buen momento**: espera si estás en una reunión y empieza la cuenta de nuevo si te levantas. Solo mira si la cámara o el micrófono están en uso; no graba nada.
- **Tus datos se guardan solo en tu Mac.** La app solo se conecta a GitHub para buscar actualizaciones, y puedes apagarlo.

## Instalar

1. Descarga **[PausaActiva.dmg](https://github.com/Sergionx/pausa-activa/releases/latest/download/PausaActiva.dmg)** (macOS 13 o posterior).
2. Ábrelo y arrastra **Pausa Activa** a Aplicaciones.
3. La primera vez, macOS avisará de que no puede verificar la app, porque no está firmada con una cuenta de desarrollador de Apple. Para abrirla, ve a **Ajustes del Sistema › Privacidad y seguridad** y pulsa **Abrir igualmente**.

Después se actualiza desde la propia app: **Ajustes › Buscar actualizaciones**.

### Compilar desde el código

Con las herramientas de desarrollo de Apple (`xcode-select --install`):

```bash
bash instalar.command
```

## Código

| Archivo | Qué hace |
|---|---|
| `Data.swift` | Categorías, ejercicios y referencias científicas |
| `Model.swift` | Horario, rotación, sesión y guardado |
| `Rhythm.swift` | Ritmo de cada ejercicio y sintetizador de sonidos |
| `Figure.swift`, `FigureData.swift` | Esqueleto articulado y posturas |
| `Ink.swift`, `Character.swift`, `Office.swift`, `Stage.swift` | Dibujo del personaje, la oficina y las transiciones |
| `Body.swift`, `AchesView.swift` | Molestias, señales de alarma y medida de cada ejercicio |
| `RoutinesView.swift` | Rutinas propias |
| `Presence.swift` | Detección de reuniones y ausencias |
| `UpdateCore.swift`, `Updater.swift` | Actualizaciones |
| `SceneView.swift`, `Views.swift`, `ExercisesView.swift`, `Panel.swift` | Interfaz en SwiftUI |

Sin dependencias externas. Cada versión nueva la compila, prueba y publica GitHub Actions.

## Aviso

No sustituye una consulta médica. Qué ejercicios se evitan en cada molestia es criterio propio basado en guías clínicas; ningún estudio probó esa lista. Si tienes presión alta sin controlar, problemas cardíacos, embarazo o una lesión, consulta antes de empezar.
