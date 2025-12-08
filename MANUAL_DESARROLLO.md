# 📘 Manual de Desarrollo y Colaboración - Proyecto Planificación de servicios

Bienvenido al manual técnico del proyecto **Planificación de servicios**. Este documento está diseñado para guiar al equipo de desarrollo en la configuración, entendimiento y evolución del sistema.

---

## 🚀 1. Configuración del Entorno (Onboarding)

Para empezar a programar en este proyecto, necesitas:

### 🛠️ Requisitos Previos
1.  **Flutter SDK**: [Instalar Flutter](https://flutter.dev/docs/get-started/install) (Versión 3.x recomendada).
2.  **Git**: Para control de versiones.
3.  **VS Code**: Editor recomendado con las extensiones:
    - Flutter & Dart
    - Supabase (Opcional)

### 📥 Instalación
1.  **Clonar el repositorio**:
    ```bash
    git clone <url-del-repo>
    cd crew_management
    ```
2.  **Instalar dependencias**:
    ```bash
    flutter pub get
    ```
3.  **Configurar Variables de Entorno**:
    - El proyecto usa `Supabase` para backend.
    - Asegúrate de tener las credenciales (URL y Key) configuradas en `lib/services/supabase_service.dart` (o en un archivo `.env` si se implementa a futuro).

### ▶️ Ejecución
```bash
flutter run -d chrome  # Para web (Plataforma principal)
```

---

## 🏗️ 2. Arquitectura del Proyecto

El proyecto sigue una estructura limpia basada en **Features y Servicios**:

```
lib/
├── models/         # Clases de datos (UrgentRequest, WorkerAvailability, etc.)
├── services/       # Lógica de Negocio y Comunicación con Backend
│   ├── supabase_service.dart  # <--- CORE: Toda la interacción con la BD
│   └── replacement_logic.dart # Algoritmos de puntaje (Motor de Reemplazos)
├── ui/
│   ├── screens/    # Pantallas principales (Calendar, Dashboard, ReplacementEngine)
│   ├── widgets/    # Componentes reutilizables
│   └── theme/      # Estilos (BarcaColors, AppTheme)
└── utils/          # Utilidades (Date formatters, helpers)
```

### 🧠 Puntos Clave de la Lógica
*   **Gestión Centralizada**: `SupabaseService` es el cerebro. Contiene métodos para obtener turnos, validar trabajadores y crear registros complejos.
*   **Validaciones (HU001, HU002, HU011)**: Existe un método crítico llamado `validateWorkerEligibility(workerId, date)`. **SIEMPRE úsalo** antes de asignar un trabajador para respetar las reglas de negocio (Turnos máx, certificaciones, etc.).

---

## 🔍 3. Módulos Principales y Cómo Funcionan

### 📅 A. Planificación (Calendario y Drag & Drop)
*   **Pantalla**: `ShiftCalendarScreen`.
*   **Lógica**: Permite arrastrar cuadrillas para duplicarlas.
*   **Validación**: Al soltar (`onDragEnd`), se llama a `duplicateCrew` en el backend, el cual verifica **automáticamente** si los trabajadores pueden repetir turno el día destino.

### 🤖 B. Creador Inteligente
*   **Pantalla**: `SmartCrewCreatorScreen`.
*   **Lógica**: Algoritmo que sugiere trabajadores basándose en Cercanía (Geolocalización) y Rol.
*   **Desarrollo Futuro**: Mejorar la precisión de rutas usando OSRM (ya integrado).

### ⚡ C. Motor de Reemplazos (Replacement Engine)
*   **Pantalla**: `ReplacementEngineScreen`.
*   **Misión**: Resolver ausencias críticas en minutos.
*   **Flujo**:
    1.  Carga solicitudes urgentes (`tb_servicios` / `tb_turnos`).
    2.  Calcula matches usando `_calculateMatches` (Async & Validado).
    3.  Envía notificación por WhatsApp (Simulado/Integrado vía Edge Function).
    4.  Espera confirmación.

---

## 🛡️ 4. Reglas de Negocio Críticas (¡NO TOCAR SIN CUIDADO!)

El sistema protege la operación mediante estas reglas inquebrantables:

1.  **HU-001 (Fatiga)**: Máximo **4 turnos por semana** por trabajador.
2.  **HU-002 (Doble Turno)**: Un trabajador no puede estar en dos cuadrillas el mismo día.
3.  **HU-011 (Certificaciones)**:
    - No basta con que la licencia esté vigente HOY.
    - El sistema proyecta la fecha del turno futuro.
    - **Si la licencia vence antes de ese día, el trabajador es INELIGIBLE.**

> **Nota para Devs**: Si creas una nueva forma de asignar turnos, DEBES invocar `SupabaseService().validateWorkerEligibility()`.

---

## 🔮 5. Siguientes Pasos (Roadmap)

Para continuar el desarrollo, sugerimos enfocarse en:

- [ ] **Optimización de Consultas**: Reducir el número de llamadas a Supabase en el calendario (Cacheo).
- [ ] **Feedback UI**: Mejorar los mensajes de error cuando un trabajador es rechazado por validación.
- [ ] **Tests Unitarios**: Crear tests para `validateWorkerEligibility` cubriendo casos borde (vencimiento exacto, cambio de año).
- [ ] **Deploy**: Configurar pipeline de CI/CD para deploy automático a web.

---

**¡Éxito con el desarrollo! 🚀**
*Documento generado el 07/12/2025*
