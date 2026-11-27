# AFD BOSS ORGANIZATION — Design Specification

> UI/UX design blueprint derived from reverse-engineered assets and binary strings.

---

## 1. Design Philosophy

**"Futuristic AI Prediction"** — dark, high-tech, glassmorphic, gamified.
Theme strings indicate: quantum/server metaphors, matrix calibration, optimization animations.

---

## 2. Design System

### 2.1 Color Palette

| Token | Value | Usage |
|-------|-------|-------|
| Background | `#0A0A0F` | Primary scaffold background |
| Surface | `#14141C` | Cards, panels |
| Primary Accent | `#6C63FF` | Primary buttons, active states (quantum purple) |
| Secondary Accent | `#00D4FF` | Highlights, charts, animations |
| Success | `#00E676` | Bet success, confirmations |
| Error | `#FF5252` | Error states, maintenance warnings |
| Warning | `#FFB300` | Maintenance / caution |
| Text Primary | `#FFFFFF` | Headings, primary values |
| Text Secondary | `#9E9E9E` | Labels, captions, secondary text |

### 2.2 Typography

| Style | Font | Weight | Size | Usage |
|-------|------|--------|------|-------|
| Display | Roboto | Bold 700 | 32 | App title, prediction headline |
| Headline | Roboto | SemiBold 600 | 24 | Screen titles |
| Title | Roboto | Medium 500 | 20 | Section headers |
| Body | Roboto | Regular 400 | 14 | Body text |
| Caption | Roboto | Regular 400 | 12 | Labels, hints, secondary info |
| Numeric | Roboto | Bold 700 | 28 | Prediction numbers display |

- Font source: `google_fonts` (Roboto)
- Font family: Roboto throughout

### 2.3 Spacing & Sizing

| Token | Value |
|-------|-------|
| Corner radius (cards) | 16 |
| Corner radius (buttons) | 12 |
| Corner radius (FAB) | 50 (pill) |
| Card padding | 16 |
| Screen horizontal padding | 16-24 |
| List item height | 56 |
| FAB size | 56 |

### 2.4 Elevation & Effects

| Effect | Value |
|--------|-------|
| Card elevation | 4 (Material 3) |
| FAB elevation | 6 |
| Glassmorphism (inferred) | Backdrop blur + translucent surface |
| Glow (accent) | Shadow with primary accent color for key actions |
| Animations | Smooth 200-300ms transitions |

---

## 3. Screen Designs

### 3.1 Splash Screen (`screens/splash_screen.dart`)

```
┌─────────────────────────────────────┐
│                                     │
│         [AFD App Logo / Mark]       │
│                                     │
│         AFD BOSS ORGANIZATION           │
│         AI PREDICTION ENGINE         │
│                                     │
│         [Loading spinner / Orbit]   │
│                                     │
│      CHECKING SERVER ACCESS...      │
│      (fetched from settings.json)   │
└─────────────────────────────────────┘
```

**States**:
- Loading: Orbit animation / spinner
- Maintenance: Switch → full-screen `MaintenanceScreen`
- Normal: → `MainScreen`

**Design notes**:
- Minimum 2.5s branded splash
- Background: dark gradient + accent glow

---

### 3.2 Main Screen (`screens/main_screen.dart`)

Bottom navigation with 2-3 tabs:

```
┌─────────────────────────────────────┐
│  AppBar: [Logo] AFD BOSS ORGANIZATION    │
│         [Settings Icon] [Profile]     │
├─────────────────────────────────────┤
│                                     │
│         [Active Tab Content]        │
│                                     │
├─────────────────────────────────────┤
│  [Home]  [Explore/Web]  [Profile]  │
└─────────────────────────────────────┘
```

**Tabs** (inferred):
1. **Home** (`home_tab.dart`) — Dashboard, prediction entry point
2. **WebView / Explore** (`webview_screen.dart`) — Remote content (game/confirmation UI)
3. **Profile** — possibly part of MainScreen or HomeTab

---

### 3.3 Home Tab (`screens/home_tab.dart`)

```
┌─────────────────────────────────────┐
│  Home                               │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  AI PREDICTION ENGINE        │   │
│  │  [Big status indicator]     │   │
│  └─────────────────────────────┘   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  CALIBRATING PREDICTION      │   │
│  │  MATRIX...          [Start] │   │
│  └─────────────────────────────┘   │
│                                     │
│  ┌─────────────────────────────┐   │
│  │  QUANTUM SERVER STATUS       │   │
│  │  CONNECTED / OFFLINE         │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

---

### 3.4 Prediction Panel (`widgets/prediction_panel.dart`) — Core

Full-screen or modal prediction panel with **state machine**:

```
┌─────────────────────────────────────┐
│  AI PREDICTION ENGINE                │
│  v2.3.0                             │
├─────────────────────────────────────┤
│                                     │
│   [STATE: CALIBRATING]              │
│   "CALIBRATING PREDICTION MATRIX..."│
│   ┌─────────────────────────────┐  │
│   │  [Circular progress / Orbit] │  │
│   └─────────────────────────────┘  │
│                                     │
│   STATUS: Calibrating...            │
│   ETA: 12s                          │
├─────────────────────────────────────┤
│              [CANCEL]              │
└─────────────────────────────────────┘
```

**States & Designs**:

| State | Title | Message | Design |
|-------|-------|---------|--------|
| INIT | — | — | Onboarding splash animation |
| CALIBRATING | — | `CALIBRATING PREDICTION MATRIX...` | Circular progress, orbiting particles, skeleton shimmer |
| CONNECTING | — | `CONNECTING TO QUANTUM SERVER...` | Pulsing dots / orbiting ring, status text |
| OPTIMIZING | — | `Optimizing prediction algorithms...` | Progress steps / bars, shimmer |
| SUCCESS | — | Prediction result card | Numbers displayed large, confidence %, expires time |
| ERROR | — | Error message | Retry button, error icon |

**Success Result Design**:
```
┌─────────────────────────────┐
│  PREDICTION GENERATED        │
│  ─────────────────────────   │
│   [28]  [35]  [42]            │  ← Large numeric display
│  ─────────────────────────   │
│  Confidence: 94.2%           │
│  Expires: 24h 00:00         │
│  [Place Bet]  [Refresh]      │
└─────────────────────────────┘
```

---

### 3.5 WebView Screen (`screens/webview_screen.dart`)

```
┌─────────────────────────────────────┐
│  ←  AFD MEME/GAME [SHARE]         │
├─────────────────────────────────────┤
│                                     │
│         WebView (webview_flutter)   │
│         Loads: AFD.AFD   │
│         .online (game page)        │
│                                     │
├─────────────────────────────────────┤
│  [Bet button] [Confirm button]    │
│  "AFD_BET_EXECUTED" success toast  │
└─────────────────────────────────────┘
```

**Notes**:
- In-app WebView loads game/betting UI from remote server
- Bet placement may involve UI scraping via console logs (`AFD: Bet placed:`)
- Success confirmed via `AFD_BET_EXECUTED` marker

---

### 3.6 Maintenance Screen (`screens/maintenance_screen.dart`)

```
┌─────────────────────────────────────┐
│  ⚠️ SYSTEM MAINTENANCE            │
│                                     │
│  Our quantum servers are being    │
│  upgraded.                       │
│                                     │
│  Maintenance in progress...        │
│  Maintenance complete!             │
└─────────────────────────────────────┘
```

**Behavior**:
- Triggered when settings.json `maintenanceMode == true`
- Blocks all prediction actions
- Auto-resolves on completion (`Maintenance complete!`)

---

## 4. Key Screens & Wireframes

### 4.1 Prediction Panel Flow

```
[Launch] → [Maintenance Check] → [Fetch Settings]
                                    │
                                    ├─[maintenance]→ [MaintenanceScreen]
                                    │
                                    └─[normal]→ [Initialize Prediction]
                                                    │
                                                    ├─ CALIBRATING (matrix)
                                                    │
                                                    ├─ CONNECTING (quantum server)
                                                    │
                                                    ├─ OPTIMIZING (algorithms)
                                                    │
                                                    └─ SUCCESS → [Result + Bet UI]
```

### 4.2 Loading/Connecting Overlay

Design for `CHECKING SERVER ACCESS...`:
- Full-screen overlay
- Circular progress + status text
- Background: blurred + accent glow

### 4.3 Connecting Overlay (`CONNECTING TO QUANTUM SERVER...`):
- Pulsing "quantum" ring animation
- Orbit dots
- Status text centered
- Cancel button

### 4.4 Optimizing Overlay (`Optimizing prediction algorithms...`):
- Step indicator: Calibrating → Connecting → Optimizing
- Progress bar with shimmer
- Percentage updates

---

## 5. Components

| Component | Type | States | Notes |
|-----------|------|--------|-------|
| `Button` (Primary) | Material Elevated | enabled/disabled/loading | Accent `#6C63FF`, pill radius |
| `Button` (Secondary) | Outlined | enabled/disabled | Transparent + accent border |
| `Button` (Ghost) | Text | enabled/disabled | Minimal chrome |
| `Card` | Material Elevated | default/elevated | 16 radius, surface bg |
| `ProgressIndicator` | Circular | determinate/indeterminate | For calibrating/connecting |
| `LinearProgressIndicator` | Linear | determinate | For optimizing |
| `Badge` | Material | success/warning/error/info | Status display |
| `SnackBar` | Material | info/success/error | Bet placed confirmation |
| `Dialog` | Material | confirm/cancel | Bet confirmation |
| `Toast` | — | success/info/error | `AFD_BET_EXECUTED` feedback |

---

## 6. Typography Usage Map

```
APP LAUNCH → Display/Headline: "AFD BOSS ORGANIZATION"
PREDICTION → Display/Bold numeric: large numbers
STATUS → Title/Medium: state titles
INSTRUCTIONS → Body/Caption: helper text
LABELS → Caption: form labels, timestamps
```

---

## 7. Animation & Micro-interactions

| Interaction | Animation | Duration |
|-------------|-----------|----------|
| State transitions | Fade/slide | 200ms |
| Loading (calibrating) | Orbit pulse | 1.5s loop |
| Loading (connecting) | Pulsing dots | 1.2s loop |
| Optimizing | Linear progress | N/A |
| Success | Scale-in numbers | 300ms |
| Bet placed | Success check + toast | 400ms |
| Maintenance | Fade-in overlay | 300ms |

---

## 8. Responsive / Platform Adaptations

| Platform | WebView | Wake Lock | Theme |
|----------|---------|-----------|-------|
| Android | `webview_flutter_android` | `wakelock_plus` | Dark MD3 |
| iOS | `webview_flutter_wkwebview` | `wakelock_plus` | Dark MD3 |
| Desktop | WebView | `wakelock_plus` | Dark MD3 |

---

## 9. Design Token Summary

```yaml
colors:
  primary: "#6C63FF"
  secondary: "#00D4FF"
  background: "#0A0A0F"
  surface: "#14141C"
  success: "#00E676"
  error: "#FF5252"
  warning: "#FFB300"
  text_primary: "#FFFFFF"
  text_secondary: "#9E9E9E"

typography:
  font_family: Roboto
  display: 700 32
  headline: 600 24
  title: 500 20
  body: 400 14
  caption: 400 12
  numeric: 700 28

shape:
  card_radius: 16
  button_radius: 12
  fab_radius: 28

motion:
  duration: 200-300ms
  easing: easeOut
```

---

## 10. Accessibility Considerations

- [ ] Contrast ratio ≥ 4.5:1 for text
- [ ] Touch targets ≥ 48×48dp
- [ ] Reduced motion support (disable orbit animations)
- [ ] Screen reader labels for prediction numbers

---

## 11. Design Handoff Checklist

- [ ] Dark theme tokens defined
- [ ] All prediction states designed
- [ ] Loading overlays with exact copy:
  - `CHECKING SERVER ACCESS...`
  - `CONNECTING TO QUANTUM SERVER...`
  - `CALIBRATING PREDICTION MATRIX...`
  - `Optimizing prediction algorithms...`
- [ ] Maintenance screen copy:
  - `SYSTEM MAINTENANCE`
  - `Our quantum servers are being upgraded`
  - `Maintenance complete!`
- [ ] Bet confirmation flow with success copy
- [ ] Success toast: `AFD_BET_EXECUTED`
- [ ] Error states with retry
