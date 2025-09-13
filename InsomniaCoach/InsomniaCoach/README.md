# InsomniaCoach - iOS + watchOS Sleep Companion

A private, on-device sleep companion that reads Apple Watch sleep data from HealthKit, generates friendly morning reports with non-medical insights, and prepares personalized music for calm wind-down, steady night ambience, and gentle sunrise cues.

 **Not a medical device.** This app provides general wellness content only.

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [File Structure & Implementation Guide](#file-structure--implementation-guide)
- [Setup & Prerequisites](#setup--prerequisites)
- [Data Models](#data-models)
- [Privacy & Security](#privacy--security)

## Architecture Overview

**On device only (no custom backend):**
- **iOS (SwiftUI)** - Main app with HealthKit integration, audio playback, and AI analysis
- **watchOS** - Simple "Still awake" button for Watch connectivity
- **External services (HTTPS)** - LLM endpoint for reports/plans and Suno-compatible music generation

**Key Features:**
1. **Evening Prep** - AI agent proposes music plan and generates audio loops
2. **Night Session** - Local audio playback with gapless crossfades and Watch interaction
3. **Morning Analysis** - HealthKit data ingestion and personalized sleep report generation

---

## File Structure & Implementation Guide

###  App Layer

#### [InsomniaCoachApp.swift](./InsomniaCoachApp.swift)
**Purpose:** Main app entry point with dependency injection and background task registration

**Implementation:**
- @main app struct with AppEnvironment dependency injection
- Background task registration for morning sleep data fetch
- BGTaskScheduler setup with identifier "com.insomniacoach.morning-fetch"
- Background task handler that calls BackgroundHandlers.handleMorningFetch()
- Automatic background task rescheduling

**Key Components:**
`swift
@main
struct InsomniaCoachApp: App {
    @StateObject private var appEnvironment = AppEnvironment()
    // Background task registration and handling
}
`

#### [AppEnvironment.swift](./App/AppEnvironment.swift)
**Purpose:** Single place to construct and manage all app services

**Implementation:**
- Centralized service container for dependency injection
- Lazy initialization of all services (HealthKit, Audio, Agent, Storage, etc.)
- Service lifecycle management
- Environment object for SwiftUI views

**Key Services:**
- HealthKitManager - Sleep data access
- AudioEngine - Music playback
- ReportAgent & PlanAgent - AI analysis
- PersistenceController - Core Data stack
- WatchSession - Watch connectivity

###  Features Layer

#### Onboarding Feature

##### [OnboardingView.swift](./Features/Onboarding/OnboardingView.swift)
**Purpose:** User onboarding with Apple Sign-In and Health permissions

**Implementation:**
- Apple Sign-In integration with AuthenticationServices
- HealthKit permission request UI
- Permission status indicators
- Navigation to main app after successful setup
- Modern, clean UI following user preferences [[memory:4691342]]

**Key UI Elements:**
- Sign in with Apple button
- Health permission cards (Sleep, Heart Rate, HRV, etc.)
- Progress indicators
- Privacy disclaimers

##### [PermissionsViewModel.swift](./Features/Onboarding/PermissionsViewModel.swift)
**Purpose:** Handle permission requests and authentication state

**Implementation:**
- HealthKit authorization status checking
- Apple Sign-In credential state monitoring
- Permission request coordination
- User state persistence

#### Night Feature

##### [NightView.swift](./Features/Night/NightView.swift)
**Purpose:** Main night session interface with audio controls

**Implementation:**
- Start/Stop session controls
- Volume slider with haptic feedback
- "Prep Tonight" button for music generation
- Real-time session status display
- Watch connectivity status indicator

**Key UI Elements:**
- Large start/stop button with visual feedback
- Volume control with smooth animations
- Session timer and progress
- Music plan preview

##### [NightViewModel.swift](./Features/Night/NightViewModel.swift)
**Purpose:** Manage night session state and audio playback

**Implementation:**
- Session state management (idle, preparing, active, completed)
- Audio playback control integration
- Watch signal handling ("still awake" taps)
- Session data persistence
- Plan execution and timeline management

#### Report Feature

##### [ReportView.swift](./Features/Report/ReportView.swift)
**Purpose:** Display morning sleep reports with markdown rendering

**Implementation:**
- Markdown content rendering with custom styles
- Category chips for sleep insights
- Suggestion cards (nutrition, habits, etc.)
- Share functionality
- Smooth animations for report loading

**Key UI Elements:**
- Markdown renderer with custom CSS
- Category tags (frequentAwakenings, goodSleep, etc.)
- Suggestion cards with actionable items
- Export/share options

##### [ReportViewModel.swift](./Features/Report/ReportViewModel.swift)
**Purpose:** Handle report generation and data management

**Implementation:**
- Report generation coordination
- Night data processing
- Report caching and persistence
- LLM integration for report text generation

#### Trends Feature

##### [TrendsView.swift](./Features/Trends/TrendsView.swift)
**Purpose:** Display sleep trends and analytics over 7/14 nights

**Implementation:**
- Interactive charts (sleep duration, efficiency, stages)
- Trend analysis visualization
- Period selection (7/14/30 days)
- Export functionality
- Smooth chart animations

**Key UI Elements:**
- Line charts for sleep metrics
- Bar charts for stage distribution
- Trend indicators (improving/declining)
- Period selector

##### [TrendsViewModel.swift](./Features/Trends/TrendsViewModel.swift)
**Purpose:** Process trend data and chart calculations

**Implementation:**
- Historical data aggregation
- Chart data preparation
- Trend calculation algorithms
- Performance optimization for large datasets

###  Services Layer

#### Authentication Services

##### [AppleSignInService.swift](./Services/Auth/AppleSignInService.swift)
**Purpose:** Handle Apple Sign-In authentication and user identity

**Implementation:**
- AuthenticationServices integration
- User credential management
- Stable user ID storage in Keychain
- Sign-in state monitoring
- Error handling and retry logic

**Key Methods:**
`swift
func signIn() async throws -> UserIdentity
func signOut() async
func getCurrentUser() -> UserIdentity?
`

##### [CredentialStateMonitor.swift](./Services/Auth/CredentialStateMonitor.swift)
**Purpose:** Monitor Apple ID credential state changes

**Implementation:**
- ASAuthorizationAppleIDProvider credential state monitoring
- Automatic sign-out on credential revocation
- State change notifications
- Background monitoring setup

#### HealthKit Services

##### [HealthKitManager.swift](./Services/HealthKit/HealthKitManager.swift)
**Purpose:** Manage HealthKit permissions and type registry

**Implementation:**
- HealthKit availability checking
- Permission request coordination
- Data type registration (Sleep Analysis, Heart Rate, HRV, etc.)
- Authorization status monitoring
- Error handling and user guidance

**Key Data Types:**
- Sleep Analysis (stages: Core, Deep, REM, Awake)
- Heart Rate (BPM)
- Heart Rate Variability (SDNN)
- Respiratory Rate (BRPM)
- Blood Oxygen (SpO2)

##### [SleepObserver.swift](./Services/HealthKit/SleepObserver.swift)
**Purpose:** Monitor HealthKit for new sleep data using observer queries

**Implementation:**
- HKObserverQuery setup for sleep data changes
- Background delivery enablement
- Automatic data fetch triggering
- Observer query lifecycle management

**Key Methods:**
`swift
func startObserving() async throws
func stopObserving()
func enableBackgroundDelivery() async throws
`

##### [SleepAnchoredQuery.swift](./Services/HealthKit/SleepAnchoredQuery.swift)
**Purpose:** Fetch incremental sleep data using anchored queries

**Implementation:**
- HKAnchoredObjectQuery for efficient data fetching
- Anchor persistence for incremental updates
- Data conversion to app models
- Error handling and retry logic

**Key Methods:**
`swift
func fetchNewSleepData() async throws -> [Night]
func updateAnchor(_ anchor: HKQueryAnchor)
`

#### Background Services

##### [BackgroundTasks.swift](./Services/Background/BackgroundTasks.swift)
**Purpose:** Register and manage background tasks

**Implementation:**
- BGTaskScheduler registration
- Task identifier management
- Background task configuration
- System resource management

##### [BackgroundHandlers.swift](./Services/Background/BackgroundHandlers.swift)
**Purpose:** Handle background task execution

**Implementation:**
- Morning sleep data fetch fallback
- Background processing coordination
- Task completion handling
- Error recovery and logging

**Key Methods:**
`swift
func handleMorningFetch() async
func processBackgroundData() async throws
`

#### Connectivity Services

##### [WatchSession.swift](./Services/Connectivity/WatchSession.swift)
**Purpose:** Manage Watch connectivity and message passing

**Implementation:**
- WCSession setup and management
- Message passing between iPhone and Watch
- "Still awake" signal handling
- Connection state monitoring
- Data synchronization

**Key Messages:**
- stillAwakeTap - User tapped "Still awake" on Watch
- sessionStatus - Connection state updates

#### Audio Services

##### [AudioEngine.swift](./Services/Audio/AudioEngine.swift)
**Purpose:** Core audio engine setup and management

**Implementation:**
- AVAudioEngine configuration
- Audio node graph setup (players, mixer, output)
- Audio session management
- Interruption handling
- Performance optimization

**Key Components:**
- Two AVAudioPlayerNode instances for crossfading
- AVAudioMixerNode for volume control
- AVAudioOutputNode for playback

##### [LoopPlayer.swift](./Services/Audio/LoopPlayer.swift)
**Purpose:** Handle gapless loop playback with crossfades

**Implementation:**
- Seamless loop scheduling
- Crossfade management (250-750ms overlap)
- Volume ramping for smooth transitions
- Audio file preloading
- Playback state management

**Key Methods:**
`swift
func playLoop(_ loop: AudioLoop) async throws
func crossfadeTo(_ nextLoop: AudioLoop) async
func stopPlayback() async
`

##### [PlanApplier.swift](./Services/Audio/PlanApplier.swift)
**Purpose:** Apply music plan timeline to audio playback

**Implementation:**
- Plan block execution
- Timeline scheduling
- Volume transitions
- Loop switching based on time
- Sunrise cue timing

**Key Methods:**
`swift
func executePlan(_ plan: Plan) async throws
func scheduleBlock(_ block: PlanBlock) async
func handleWatchSignal() async
`

#### AI Agent Services

##### [NightFeaturizer.swift](./Services/Agent/NightFeaturizer.swift)
**Purpose:** Extract compact features from raw sleep data

**Implementation:**
- Sleep stage duration calculations
- Sleep efficiency metrics
- Awakening frequency analysis
- Vitals trend analysis
- Feature vector generation

**Key Features:**
- Total sleep duration
- Sleep latency
- Awakening count and duration
- Deep/REM stage percentages
- Heart rate variability trends

##### [ReportAgent.swift](./Services/Agent/ReportAgent.swift)
**Purpose:** Generate morning sleep reports using LLM

**Implementation:**
- Feature vector preparation
- LLM API integration
- Markdown report generation
- Category classification
- Suggestion generation

**Key Methods:**
`swift
func generateReport(for night: Night) async throws -> Report
func classifySleepPattern(_ features: SleepFeatures) -> [SleepCategory]
`

##### [PlanAgent.swift](./Services/Agent/PlanAgent.swift)
**Purpose:** Generate music plans and prompts using LLM

**Implementation:**
- Sleep pattern analysis
- Music plan generation
- Prompt creation for music generation
- Adaptive plan adjustment
- Historical pattern consideration

**Key Methods:**
`swift
func generatePlan(for features: SleepFeatures) async throws -> Plan
func createMusicPrompts(_ plan: Plan) async throws -> [String]
`

#### Music Services

##### [MusicProvider.swift](./Services/Music/MusicProvider.swift)
**Purpose:** Protocol for music generation providers

**Implementation:**
- Provider abstraction
- Batch generation interface
- Error handling
- Provider switching capability

**Key Methods:**
`swift
func generateBatch(prompts: [String], durationSec: Int) async throws -> [AudioTrack]
func validateProvider() async throws -> Bool
`

##### [SunoProvider.swift](./Services/Music/SunoProvider.swift)
**Purpose:** Suno-compatible API client for music generation

**Implementation:**
- Suno API integration
- Batch music generation
- Audio file download
- Rate limiting and retry logic
- API key management

**Key Methods:**
`swift
func generateMusic(prompts: [String]) async throws -> [AudioTrack]
func downloadAudio(url: URL) async throws -> Data
`

##### [AudioCache.swift](./Services/Music/AudioCache.swift)
**Purpose:** Local audio file caching and management

**Implementation:**
- File system management
- Cache size limits
- File integrity checking
- Background cleanup
- Storage optimization

**Key Methods:**
`swift
func cacheAudio(_ data: Data, for track: AudioTrack) async throws -> URL
func getCachedAudio(for track: AudioTrack) -> URL?
func cleanupOldFiles() async
`

#### Storage Services

##### [PersistenceController.swift](./Services/Storage/PersistenceController.swift)
**Purpose:** Core Data stack management

**Implementation:**
- Core Data stack setup
- App Group container configuration
- Migration handling
- Background context management
- Error handling and recovery

**Key Components:**
- NSPersistentContainer setup
- Background context for data processing
- Migration policy configuration

##### [NightStore.swift](./Services/Storage/NightStore.swift)
**Purpose:** CRUD operations for Night entities

**Implementation:**
- Night data persistence
- Query operations
- Data validation
- Performance optimization
- Batch operations

**Key Methods:**
`swift
func saveNight(_ night: Night) async throws
func fetchNights(limit: Int) async throws -> [Night]
func deleteNight(_ night: Night) async throws
`

##### [PlanStore.swift](./Services/Storage/PlanStore.swift)
**Purpose:** CRUD operations for Plan entities

**Implementation:**
- Plan data persistence
- Plan retrieval and caching
- Plan versioning
- Cleanup of old plans

##### [ReportStore.swift](./Services/Storage/ReportStore.swift)
**Purpose:** CRUD operations for Report entities

**Implementation:**
- Report data persistence
- Report retrieval and caching
- Report archiving
- Export functionality

###  Models Layer

#### [Night.swift](./Models/Night.swift)
**Purpose:** Codable model for sleep night data

**Implementation:**
`swift
struct Night: Codable, Identifiable {
    let id: String
    let date: Date
    let stages: [SleepStage]
    let heartRate: [HeartRateSample]
    let hrvSdnn: [HRVSample]
    let respiratory: [RespiratorySample]
    let spo2: [SpO2Sample]
    let watchSignals: [WatchSignal]
    let audioPlanUsed: String?
}
`

#### [Plan.swift](./Models/Plan.swift)
**Purpose:** Codable model for music plans

**Implementation:**
`swift
struct Plan: Codable, Identifiable {
    let id: String
    let provider: String
    let blocks: [PlanBlock]
    let createdAt: Date
    let expiresAt: Date?
}
`

#### [Report.swift](./Models/Report.swift)
**Purpose:** Codable model for sleep reports

**Implementation:**
`swift
struct Report: Codable, Identifiable {
    let id: String
    let date: Date
    let categories: [SleepCategory]
    let markdown: String
    let suggestions: [Suggestion]
}
`

###  Data Model

#### [InsomniaCoach.xcdatamodeld](./DataModel/InsomniaCoach.xcdatamodeld)
**Purpose:** Core Data entity definitions

**Entities:**
- **User** - User identity and preferences
- **Night** - Sleep session data
- **Stage** - Individual sleep stages
- **Vitals** - Heart rate, HRV, respiratory data
- **Plan** - Music plans
- **Report** - Generated reports
- **Loop** - Audio loop metadata

###  Watch App

#### [WatchInsomniaApp.swift](./WatchApp/WatchInsomniaApp.swift)
**Purpose:** watchOS app entry point

**Implementation:**
- @main watch app struct
- Simple interface with single button
- Watch connectivity setup
- Background refresh handling

#### [AwakeTapView.swift](./WatchApp/AwakeTapView.swift)
**Purpose:** "Still awake" button interface

**Implementation:**
- Large, accessible button
- Haptic feedback
- Visual feedback
- Message sending to iPhone

###  Resources

#### [Assets.xcassets](./Resources/Assets.xcassets)
**Purpose:** App icons, images, and color assets

#### [MarkdownStyles.css](./Resources/MarkdownStyles.css)
**Purpose:** Custom CSS for report rendering

#### [AudioLoops/](./Resources/AudioLoops/)
**Purpose:** Bundled fallback audio loops

---

## Setup & Prerequisites

### Development Environment
- macOS with latest Xcode
- Apple Developer account
- Apple Watch paired with iPhone

### Capabilities Required
- **HealthKit** (read: Sleep Analysis, Heart Rate, HRV, Respiratory Rate, SpO)
- **Background Modes** (Background fetch/processing)
- **App Groups** (for Watch data sharing)
- **Sign in with Apple**
- **WatchConnectivity**

### Provider Credentials
Add to Config.xcconfig:
`
SUNO_API_BASE = your_suno_api_base
SUNO_API_KEY = your_suno_api_key
LLM_API_BASE = your_llm_api_base
LLM_API_KEY = your_llm_api_key
`

### Privacy Strings
Add to Info.plist:
- NSHealthShareUsageDescription
- Network permissions disclosure

---

## Data Models

### Night Data Structure
`json
{
  "date": "2025-09-12",
  "stages": [
    { "start": "23:18Z", "end": "23:42Z", "type": "asleepCore" },
    { "start": "23:42Z", "end": "00:10Z", "type": "asleepDeep" }
  ],
  "hr": [{ "t": "01:00Z", "bpm": 58 }],
  "hrvSdnn": [{ "t": "01:00Z", "ms": 55 }],
  "watchSignals": [{ "t": "23:30Z", "kind": "stillAwakeTap" }]
}
`

### Plan Structure
`json
{
  "id": "plan_2025-09-12",
  "provider": "suno",
  "blocks": [
    { "fromMin": 0, "toMin": 25, "loopId": "wind_down_02", "targetVol": 0.6 },
    { "fromMin": 25, "toMin": 320, "loopId": "steady_05", "targetVol": 0.4 }
  ]
}
`

---

## Privacy & Security

### Data Storage
- All sleep history stored locally in Core Data
- Audio loops cached in Application Support
- No raw health samples sent to external services

### External Services
- Only compact features sent to LLM (not raw samples)
- Music generation uses prompts only
- API keys stored securely in Keychain

### User Control
- Clear non-medical disclaimers
- Export/delete data functionality
- Optional iCloud sync (future)

---

## Implementation Priority

1. **Core Infrastructure** - App setup, dependency injection, basic navigation
2. **HealthKit Integration** - Data reading and background delivery
3. **Audio Engine** - Basic playback and crossfading
4. **Data Models** - Core Data setup and basic CRUD
5. **AI Integration** - Report and plan generation
6. **Music Generation** - Suno provider integration
7. **Watch App** - Basic connectivity and "still awake" functionality
8. **UI Polish** - Modern, clean interface following user preferences

---

## License

MIT License - Replace with your preferred license for production use.
